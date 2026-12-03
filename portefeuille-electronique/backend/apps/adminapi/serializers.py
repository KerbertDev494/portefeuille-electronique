from rest_framework import serializers

from apps.accounts.models import User
from apps.audit.models import AuditLog
from apps.wallet.models import Transaction


class AdminUserSerializer(serializers.ModelSerializer):
    balance = serializers.DecimalField(max_digits=14, decimal_places=2, source="wallet.balance", read_only=True)

    class Meta:
        model = User
        fields = ["id", "identifier", "full_name", "role", "status", "balance", "created_at"]


class AdminTransactionSerializer(serializers.ModelSerializer):
    sender = serializers.SerializerMethodField()
    beneficiary = serializers.SerializerMethodField()

    class Meta:
        model = Transaction
        fields = ["id", "reference", "type", "amount", "fee", "status", "created_at", "method", "sender", "beneficiary"]

    def _w(self, wallet, obj):
        if wallet:
            return {"name": wallet.user.full_name or wallet.user.identifier, "identifier": wallet.user.identifier}
        return {"name": obj.external_name, "identifier": obj.external_identifier}

    def get_sender(self, obj):
        return self._w(obj.sender_wallet, obj)

    def get_beneficiary(self, obj):
        return self._w(obj.recipient_wallet, obj)


class AuditLogSerializer(serializers.ModelSerializer):
    actor = serializers.CharField(source="actor_label")

    class Meta:
        model = AuditLog
        fields = ["id", "actor", "action", "object_type", "object_id", "details", "created_at"]
