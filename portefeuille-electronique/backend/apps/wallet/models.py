import uuid

from django.conf import settings
from django.db import models
from django.db.models import Q
from django.utils import timezone


class Wallet(models.Model):
    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.PROTECT, related_name="wallet")  # RG2
    balance = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        constraints = [models.CheckConstraint(condition=Q(balance__gte=0), name="wallet_balance_non_negative")]  # RG2

    def __str__(self):
        return f"Portefeuille de {self.user.identifier} : {self.balance}"


class Transaction(models.Model):
    RECHARGE, TRANSFER, WITHDRAWAL, REVERSAL = "recharge", "transfer", "withdrawal", "reversal"
    TYPES = [(RECHARGE, "Recharge"), (TRANSFER, "Transfert"), (WITHDRAWAL, "Retrait"), (REVERSAL, "Opération inverse")]
    PENDING, SUCCESS, FAILED = "pending", "success", "failed"
    STATUSES = [(PENDING, "En attente"), (SUCCESS, "Réussie"), (FAILED, "Échouée")]

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    reference = models.CharField(max_length=24, unique=True)  # RG10
    type = models.CharField(max_length=12, choices=TYPES)
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    fee = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    sender_wallet = models.ForeignKey(Wallet, null=True, blank=True, on_delete=models.PROTECT, related_name="sent")
    recipient_wallet = models.ForeignKey(Wallet, null=True, blank=True, on_delete=models.PROTECT, related_name="received")
    initiator = models.ForeignKey(settings.AUTH_USER_MODEL, null=True, on_delete=models.PROTECT, related_name="initiated_transactions")
    status = models.CharField(max_length=10, choices=STATUSES, default=SUCCESS)
    method = models.CharField(max_length=20, blank=True)  # orange_money, mtn_momo, card
    external_name = models.CharField(max_length=100, blank=True)
    external_identifier = models.CharField(max_length=40, blank=True)
    idempotency_key = models.CharField(max_length=64, null=True, blank=True)  # RG9
    related_to = models.ForeignKey("self", null=True, blank=True, on_delete=models.PROTECT, related_name="reversals")
    created_at = models.DateTimeField(default=timezone.now, db_index=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at", "-reference"]
        constraints = [
            models.CheckConstraint(condition=Q(amount__gt=0), name="tx_amount_positive"),  # RG5
            models.CheckConstraint(condition=Q(fee__gte=0), name="tx_fee_non_negative"),
            models.UniqueConstraint(fields=["initiator", "idempotency_key"], condition=Q(idempotency_key__isnull=False), name="tx_idempotency_unique"),
        ]

    def save(self, *args, **kwargs):
        # RG10 : une transaction n'est pas modifiable, sauf son statut.
        if not self._state.adding:
            fields = kwargs.get("update_fields")
            if fields is None or not set(fields) <= {"status", "updated_at"}:
                raise ValueError("Une transaction est immuable (seul le statut peut évoluer).")
        super().save(*args, **kwargs)

    def delete(self, *args, **kwargs):
        raise ValueError("Une transaction ne peut pas être supprimée.")

    def __str__(self):
        return f"{self.reference} {self.type} {self.amount}"
