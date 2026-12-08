import secrets
from datetime import timedelta
from decimal import Decimal, ROUND_HALF_UP

from django.db import IntegrityError, transaction
from django.db.models import Sum
from django.utils import timezone

from apps.accounts import services as account_services
from apps.accounts.models import User
from apps.audit import service as audit
from apps.core.errors import ApiError
from apps.core.identifiers import normalize_identifier
from apps.core.models import get_param
from apps.notifications.models import Notification
from apps.notifications.service import notify

from .models import Transaction, Wallet

NETWORKS = {"orange_money": "Orange Money", "mtn_momo": "MTN Mobile Money", "card": "Carte bancaire"}
INTERNAL = "Portefeuille (interne)"
FEE_PARAM = {
    "transfer": "fee_transfer_per_thousand",
    "withdrawal": "fee_withdrawal_per_thousand",
    "recharge": "fee_recharge",
}
FEE_DISCOUNT = Decimal("0.02")
FEE_RATE_BASE = Decimal("1000")


def fmt(amount):
    return f"{int(amount):,}".replace(",", " ") + " FCFA"


def fee_for(tx_type, amount=None):
    rate = Decimal(get_param(FEE_PARAM[tx_type]))
    if tx_type == "recharge":
        return rate
    if amount is None:
        raise ValueError("An amount is required to calculate transaction fees.")
    if rate == 0:
        return Decimal(0)
    fee = (
        Decimal(amount)
        * rate
        * (Decimal(1) - FEE_DISCOUNT)
        / FEE_RATE_BASE
    ).quantize(Decimal("1"), rounding=ROUND_HALF_UP)
    return max(fee, Decimal(1))


def check_amount(amount):
    """RG5 : montant strictement positif, entier, sous le plafond par transaction."""
    amount = Decimal(amount)
    if amount <= 0 or amount != amount.to_integral_value():
        raise ApiError("invalid_amount", "Le montant doit être un entier strictement positif.")
    limit = get_param("max_per_transaction")
    if amount > limit:
        raise ApiError("limit_exceeded", f"Plafond par transaction : {fmt(limit)}.", limit=limit)
    return amount


def daily_used(user):
    start = timezone.localtime().replace(hour=0, minute=0, second=0, microsecond=0)
    qs = Transaction.objects.filter(initiator=user, created_at__gte=start).exclude(status=Transaction.FAILED).exclude(type=Transaction.REVERSAL)
    return qs.aggregate(s=Sum("amount"))["s"] or Decimal(0)


def _check_daily(user, amount):
    limit = get_param("max_per_day")
    if daily_used(user) + amount > limit:
        raise ApiError("limit_exceeded", f"Plafond journalier atteint : {fmt(limit)}.", limit=limit)


def quote(tx_type, amount):
    amount = check_amount(amount)
    fee = fee_for(tx_type, amount)
    total = amount if tx_type == "recharge" else amount + fee
    return {"amount": amount, "fee": fee, "total": total}


def new_reference():
    for _ in range(10):
        ref = f"PE-{timezone.localdate():%y%m%d}-{secrets.randbelow(10**6):06d}"
        if not Transaction.objects.filter(reference=ref).exists():
            return ref
    raise RuntimeError("Impossible de générer une référence unique.")


def _existing(user, key):
    return Transaction.objects.filter(initiator=user, idempotency_key=key).first()


def _lock_wallets(*wallets):
    """Verrouille les lignes dans un ordre fixe (évite interblocages et double débit, RG9)."""
    ids = sorted({w.pk for w in wallets})
    return {w.pk: w for w in Wallet.objects.select_for_update().filter(pk__in=ids).order_by("pk")}


def _execute(user, key, pin, amount, build, request=None):
    """Enveloppe commune : idempotence, PIN, validation, transaction atomique (RG8, RG9)."""
    existing = _existing(user, key)
    if existing:
        return existing, False
    account_services.check_pin(user, pin, request)
    amount = check_amount(amount)
    try:
        with transaction.atomic():
            tx = build(amount)
    except IntegrityError:
        existing = _existing(user, key)  # requête identique concurrente
        if existing:
            return existing, False
        raise
    return tx, True


def _check_max_balance(wallet, credit):
    limit = get_param("max_balance")
    if wallet.balance + credit > limit:
        raise ApiError("limit_exceeded", f"Le solde maximum du portefeuille est {fmt(limit)}.", limit=limit)


def recharge(user, amount, method, pin, key, request=None):
    def build(amount):
        fee = fee_for("recharge", amount)
        if amount <= fee:
            raise ApiError("invalid_amount", "Le montant doit dépasser les frais.")
        w = _lock_wallets(Wallet.objects.get(user=user))
        w = next(iter(w.values()))
        _check_daily(user, amount)
        _check_max_balance(w, amount - fee)
        w.balance += amount - fee
        w.save(update_fields=["balance", "updated_at"])
        tx = Transaction.objects.create(
            reference=new_reference(), type=Transaction.RECHARGE, amount=amount, fee=fee, recipient_wallet=w,
            initiator=user, status=Transaction.SUCCESS, method=method, external_name=NETWORKS[method],
            idempotency_key=key)
        notify(user, f"Recharge de {fmt(amount)} réussie.", transaction=tx)
        audit.log("recharge", actor=user, object_type="Transaction", object_id=tx.reference, details={"amount": str(amount), "method": method}, request=request)
        return tx

    return _execute(user, key, pin, amount, build, request)


def transfer(user, recipient_identifier, amount, pin, key, request=None):
    ident = normalize_identifier(recipient_identifier)
    if ident == user.identifier:
        raise ApiError("self_transfer", "Vous ne pouvez pas vous envoyer de l'argent.")  # RG6
    recipient = User.objects.filter(identifier=ident, status=User.ACTIVE).first()
    if not recipient:
        raise ApiError("recipient_not_found", "Aucun compte actif ne correspond à ce destinataire.", 404)  # RG6

    def build(amount):
        locked = _lock_wallets(Wallet.objects.get(user=user), Wallet.objects.get(user=recipient))
        s = next(w for w in locked.values() if w.user_id == user.pk)
        r = next(w for w in locked.values() if w.user_id == recipient.pk)
        fee = fee_for("transfer", amount)
        if s.balance < amount + fee:  # RG4
            raise ApiError("insufficient_funds", "Solde insuffisant pour ce transfert (frais inclus).")
        _check_daily(user, amount)
        _check_max_balance(r, amount)
        s.balance -= amount + fee
        r.balance += amount
        s.save(update_fields=["balance", "updated_at"])
        r.save(update_fields=["balance", "updated_at"])
        tx = Transaction.objects.create(
            reference=new_reference(), type=Transaction.TRANSFER, amount=amount, fee=fee, sender_wallet=s,
            recipient_wallet=r, initiator=user, status=Transaction.SUCCESS, idempotency_key=key)
        notify(user, f"Envoi de {fmt(amount)} à {recipient.full_name or ident} réussi.", transaction=tx)
        notify(recipient, f"Vous avez reçu {fmt(amount)} de {user.full_name or user.identifier}.", transaction=tx)
        audit.log("transfer", actor=user, object_type="Transaction", object_id=tx.reference, details={"amount": str(amount), "to": ident}, request=request)
        return tx

    return _execute(user, key, pin, amount, build, request)


def withdraw(user, amount, method, phone, pin, key, request=None):
    phone = normalize_identifier(phone)

    def build(amount):
        w = next(iter(_lock_wallets(Wallet.objects.get(user=user)).values()))
        fee = fee_for("withdrawal", amount)
        if amount > w.balance - fee:  # RG4 : montant + frais <= solde
            raise ApiError("insufficient_funds", "Solde insuffisant pour ce retrait (frais inclus).")
        _check_daily(user, amount)
        w.balance -= amount + fee
        w.save(update_fields=["balance", "updated_at"])
        tx = Transaction.objects.create(
            reference=new_reference(), type=Transaction.WITHDRAWAL, amount=amount, fee=fee, sender_wallet=w,
            initiator=user, status=Transaction.PENDING, method=method, external_name=NETWORKS[method],
            external_identifier=phone, idempotency_key=key)
        notify(user, f"Demande de retrait de {fmt(amount)} enregistrée (en attente).", transaction=tx)
        audit.log("withdrawal", actor=user, object_type="Transaction", object_id=tx.reference, details={"amount": str(amount), "method": method}, request=request)
        return tx

    return _execute(user, key, pin, amount, build, request)


# ---------- traitement des retraits par l'administrateur (BF11, RG10, RG12) ----------
def approve_withdrawal(tx_id, admin, request=None):
    with transaction.atomic():
        tx = Transaction.objects.select_for_update().get(pk=tx_id)
        if tx.type != Transaction.WITHDRAWAL or tx.status != Transaction.PENDING:
            raise ApiError("validation_error", "Seul un retrait en attente peut être validé.")
        tx.status = Transaction.SUCCESS
        tx.save(update_fields=["status", "updated_at"])
        notify(tx.sender_wallet.user, f"Votre retrait de {fmt(tx.amount)} a été validé.", transaction=tx)
        audit.log("withdrawal_approved", actor=admin, object_type="Transaction", object_id=tx.reference, request=request)
    return tx


def reject_withdrawal(tx_id, admin, request=None):
    """Rejet = remboursement par une opération inverse tracée (jamais de modification directe du solde)."""
    with transaction.atomic():
        tx = Transaction.objects.select_for_update().get(pk=tx_id)
        if tx.type != Transaction.WITHDRAWAL or tx.status != Transaction.PENDING:
            raise ApiError("validation_error", "Seul un retrait en attente peut être rejeté.")
        w = next(iter(_lock_wallets(tx.sender_wallet).values()))
        refund = tx.amount + tx.fee
        w.balance += refund
        w.save(update_fields=["balance", "updated_at"])
        tx.status = Transaction.FAILED
        tx.save(update_fields=["status", "updated_at"])
        rev = Transaction.objects.create(
            reference=new_reference(), type=Transaction.REVERSAL, amount=refund, fee=0, recipient_wallet=w,
            initiator=admin, status=Transaction.SUCCESS, related_to=tx, external_name="Portefeuille électronique")
        notify(w.user, f"Votre retrait de {fmt(tx.amount)} a été rejeté et remboursé.", transaction=rev)
        audit.log("withdrawal_rejected", actor=admin, object_type="Transaction", object_id=tx.reference, details={"refund": rev.reference}, request=request)
    return tx


def seed_balance(user, amount):
    """Données de démonstration : crédit initial, tracé par une recharge (jamais de solde modifié sans opération)."""
    with transaction.atomic():
        w = next(iter(_lock_wallets(Wallet.objects.get(user=user)).values()))
        w.balance += Decimal(amount)
        w.save(update_fields=["balance", "updated_at"])
        return Transaction.objects.create(
            reference=new_reference(), type=Transaction.RECHARGE, amount=Decimal(amount), recipient_wallet=w,
            initiator=None, status=Transaction.SUCCESS, method="orange_money", external_name=NETWORKS["orange_money"])
