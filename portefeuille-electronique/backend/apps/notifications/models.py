from django.conf import settings
from django.db import models


class Notification(models.Model):
    TRANSACTION, SECURITY = "transaction", "security"
    KINDS = [(TRANSACTION, "Transaction"), (SECURITY, "Sécurité")]

    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="notifications")
    kind = models.CharField(max_length=20, choices=KINDS, default=TRANSACTION)
    message = models.CharField(max_length=255)
    transaction = models.ForeignKey("wallet.Transaction", null=True, blank=True, on_delete=models.SET_NULL, related_name="notifications")
    is_read = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at", "-id"]
        indexes = [models.Index(fields=["user", "is_read"])]
