from django.contrib.auth.base_user import AbstractBaseUser, BaseUserManager
from django.contrib.auth.hashers import check_password, make_password
from django.contrib.auth.models import PermissionsMixin
from django.db import models
from django.utils import timezone

from apps.core.identifiers import normalize_identifier


class UserManager(BaseUserManager):
    use_in_migrations = True

    def create_user(self, identifier, full_name="", password=None, pin=None, **extra):
        from apps.wallet.models import Wallet  # import tardif : évite l'import circulaire

        user = self.model(identifier=normalize_identifier(identifier), full_name=full_name, **extra)
        user.set_password(password)
        if pin:
            user.set_pin(pin)
        user.save(using=self._db)
        Wallet.objects.get_or_create(user=user)  # RG2 : un seul portefeuille par utilisateur
        return user

    def create_superuser(self, identifier, full_name="Administrateur", password=None, pin=None, **extra):
        import os

        extra.update(role=User.ADMIN, status=User.ACTIVE, is_superuser=True)
        return self.create_user(identifier, full_name, password, pin=pin or os.environ.get("ADMIN_PIN", "1234"), **extra)


class User(AbstractBaseUser, PermissionsMixin):
    PENDING, ACTIVE, BLOCKED = "pending", "active", "blocked"
    STATUSES = [(PENDING, "En attente"), (ACTIVE, "Actif"), (BLOCKED, "Bloqué")]
    USER, ADMIN = "user", "admin"
    ROLES = [(USER, "Utilisateur"), (ADMIN, "Administrateur")]

    identifier = models.CharField("identifiant", max_length=150, unique=True)  # RG1
    full_name = models.CharField(max_length=150, blank=True)
    role = models.CharField(max_length=10, choices=ROLES, default=USER)
    status = models.CharField(max_length=10, choices=STATUSES, default=PENDING)
    pin_hash = models.CharField(max_length=128, blank=True)
    failed_pin_attempts = models.PositiveSmallIntegerField(default=0)
    locked_until = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(default=timezone.now)

    USERNAME_FIELD = "identifier"
    REQUIRED_FIELDS = ["full_name"]
    objects = UserManager()

    class Meta:
        ordering = ["-created_at"]

    @property
    def is_staff(self):
        return self.role == self.ADMIN and self.status == self.ACTIVE

    def set_pin(self, raw):
        self.pin_hash = make_password(raw)

    def pin_matches(self, raw):
        return bool(self.pin_hash) and check_password(raw, self.pin_hash)

    def __str__(self):
        return f"{self.full_name or self.identifier} ({self.identifier})"


class VerificationCode(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="verification_codes")
    code_hash = models.CharField(max_length=128)
    expires_at = models.DateTimeField()
    used = models.BooleanField(default=False)
    attempts = models.PositiveSmallIntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]
