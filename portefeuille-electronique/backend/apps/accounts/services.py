import logging
import secrets
import string
from datetime import timedelta

from django.conf import settings
from django.contrib.auth.hashers import check_password, make_password
from django.core import signing
from django.core.mail import send_mail
from django.db import IntegrityError, transaction
from django.utils import timezone
from rest_framework_simplejwt.tokens import RefreshToken

from apps.audit import service as audit
from apps.core.errors import ApiError
from apps.core.identifiers import normalize_identifier
from apps.core.models import get_param
from apps.notifications.models import Notification
from apps.notifications.service import notify

from .models import User, VerificationCode

log = logging.getLogger(__name__)
SALT = "portefeuille.pin-token"
MAX_CODE_TRIES = 5


# ---------- jetons intermédiaires (étape PIN) ----------
def make_token(user, purpose):
    return signing.dumps({"uid": user.pk, "p": purpose}, salt=SALT)


def read_token(token, purpose, max_age):
    try:
        data = signing.loads(token, salt=SALT, max_age=max_age)
    except signing.SignatureExpired:
        raise ApiError("token_invalid", "Session expirée, recommencez.", 400)
    except signing.BadSignature:
        raise ApiError("token_invalid", "Jeton invalide.", 400)
    if data.get("p") != purpose:
        raise ApiError("token_invalid", "Jeton invalide.", 400)
    try:
        return User.objects.get(pk=data["uid"])
    except User.DoesNotExist:
        raise ApiError("token_invalid", "Jeton invalide.", 400)


def tokens_for(user):
    refresh = RefreshToken.for_user(user)
    return {"access": str(refresh.access_token), "refresh": str(refresh)}


# ---------- codes de vérification (BF2) ----------
def _deliver_code(user, code):
    # Pas d'opérateur réel (hors périmètre) : journal + e-mail console, ou SMS simulé.
    log.info("Code de vérification pour %s : %s", user.identifier, code)
    if "@" in user.identifier:
        send_mail("Votre code de vérification", f"Votre code : {code}", None, [user.identifier], fail_silently=True)


def issue_code(user):
    VerificationCode.objects.filter(user=user, used=False).update(used=True)
    code = "".join(secrets.choice(string.digits) for _ in range(6))
    minutes = get_param("code_validity_minutes")
    VerificationCode.objects.create(
        user=user, code_hash=make_password(code), expires_at=timezone.now() + timedelta(minutes=minutes)
    )
    _deliver_code(user, code)
    out = {"expires_in": minutes * 60}
    if settings.EXPOSE_DEBUG_CODE:
        out["debug_code"] = code
    return out


def register(identifier, full_name, password, request=None):
    ident = normalize_identifier(identifier)
    user = User.objects.filter(identifier=ident).first()
    if user and user.status != User.PENDING:
        raise ApiError("validation_error", "Cet identifiant est déjà utilisé.", 400,
                       errors={"identifier": ["Cet identifiant est déjà utilisé."]})  # RG1
    if user:  # inscription non terminée : on repart de zéro
        user.full_name = full_name
        user.set_password(password)
        user.save(update_fields=["full_name", "password"])
    else:
        try:
            user = User.objects.create_user(ident, full_name, password)
        except IntegrityError:
            raise ApiError("validation_error", "Cet identifiant est déjà utilisé.", 400)
    audit.log("register", actor=user, object_type="User", object_id=user.pk, request=request)
    return {"identifier": ident, **issue_code(user)}


def resend_code(identifier):
    user = User.objects.filter(identifier=normalize_identifier(identifier), status=User.PENDING).first()
    if not user:
        raise ApiError("not_found", "Aucune inscription en attente pour cet identifiant.", 404)
    return issue_code(user)


def verify_code(identifier, code, request=None):
    user = User.objects.filter(identifier=normalize_identifier(identifier), status=User.PENDING).first()
    vc = user and VerificationCode.objects.filter(user=user, used=False).order_by("-created_at").first()
    if not vc:
        raise ApiError("code_invalid", "Code invalide.")
    if vc.expires_at < timezone.now():
        raise ApiError("code_expired", "Ce code a expiré. Demandez-en un nouveau.")
    if vc.attempts >= MAX_CODE_TRIES:
        raise ApiError("code_invalid", "Trop d'essais. Demandez un nouveau code.")
    if not check_password(code, vc.code_hash):
        vc.attempts += 1
        vc.save(update_fields=["attempts"])
        raise ApiError("code_invalid", "Code invalide.")
    vc.used = True
    vc.save(update_fields=["used"])
    audit.log("verify", actor=user, object_type="User", object_id=user.pk, request=request)
    return {"pin_token": make_token(user, "set_pin")}


def set_pin(pin_token, pin, request=None):
    user = read_token(pin_token, "set_pin", 15 * 60)
    if user.status != User.PENDING:
        raise ApiError("token_invalid", "Ce compte est déjà activé.", 400)
    user.set_pin(pin)
    user.status = User.ACTIVE  # le compte n'est activé qu'après code + PIN (BF2)
    user.save(update_fields=["pin_hash", "status"])
    audit.log("pin_set", actor=user, object_type="User", object_id=user.pk, request=request)
    notify(user, "Bienvenue ! Votre compte est activé.", Notification.SECURITY)
    return {**tokens_for(user), "user": user}


# ---------- connexion (BF3) ----------
def login(identifier, password, request=None):
    try:
        ident = normalize_identifier(identifier)
    except ApiError:
        raise ApiError("invalid_credentials", "Identifiant ou mot de passe incorrect.", 401)
    user = User.objects.filter(identifier=ident).first()
    if not user or not user.check_password(password):
        audit.log("login_failed", actor=user, details={"identifier": ident}, request=request, actor_label=ident)
        raise ApiError("invalid_credentials", "Identifiant ou mot de passe incorrect.", 401)
    if user.status != User.ACTIVE:
        raise ApiError("account_not_active", "Votre compte n'est pas actif (non vérifié ou bloqué).", 403)
    return {"pin_token": make_token(user, "pin")}


def check_pin(user, pin, request=None):
    """Vérifie le PIN, gère le compteur d'échecs et le verrouillage temporaire (RG7)."""
    outcome = None
    with transaction.atomic():
        u = User.objects.select_for_update().get(pk=user.pk)
        now = timezone.now()
        if u.locked_until and u.locked_until > now:
            outcome = ("locked", u.locked_until)
        else:
            if u.locked_until:
                u.locked_until, u.failed_pin_attempts = None, 0
            if u.pin_matches(pin):
                u.failed_pin_attempts = 0
                outcome = ("ok", None)
            else:
                u.failed_pin_attempts += 1
                left = get_param("pin_max_attempts") - u.failed_pin_attempts
                if left <= 0:
                    u.locked_until = now + timedelta(minutes=get_param("pin_lock_minutes"))
                    u.failed_pin_attempts = 0
                    outcome = ("locked", u.locked_until)
                    audit.log("pin_locked", actor=u, object_type="User", object_id=u.pk, request=request)
                    notify(u, "Compte verrouillé temporairement après plusieurs codes PIN erronés.", Notification.SECURITY)
                else:
                    outcome = ("invalid", left)
            u.save(update_fields=["failed_pin_attempts", "locked_until"])
    kind, value = outcome
    if kind == "locked":
        raise ApiError("account_locked", "Compte verrouillé temporairement.", 423, locked_until=value.isoformat())
    if kind == "invalid":
        raise ApiError("pin_invalid", "Code PIN incorrect.", 400, attempts_left=value)


def login_pin(pin_token, pin, request=None):
    user = read_token(pin_token, "pin", 5 * 60)
    if user.status != User.ACTIVE:
        raise ApiError("account_not_active", "Votre compte n'est pas actif.", 403)
    check_pin(user, pin, request)
    audit.log("login_success", actor=user, object_type="User", object_id=user.pk, request=request)
    return {**tokens_for(user), "user": user}


# ---------- profil / sécurité (BF10) ----------
def change_password(user, old, new, request=None):
    if not user.check_password(old):
        raise ApiError("validation_error", "Ancien mot de passe incorrect.", 400, errors={"old_password": ["Incorrect."]})
    user.set_password(new)
    user.save(update_fields=["password"])
    audit.log("password_changed", actor=user, object_type="User", object_id=user.pk, request=request)
    notify(user, "Votre mot de passe a été modifié.", Notification.SECURITY)


def change_pin(user, old, new, request=None):
    check_pin(user, old, request)
    user.set_pin(new)
    user.save(update_fields=["pin_hash"])
    audit.log("pin_changed", actor=user, object_type="User", object_id=user.pk, request=request)
    notify(user, "Votre code PIN a été modifié.", Notification.SECURITY)
