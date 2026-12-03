from rest_framework import serializers

from .models import Transaction, Wallet
from .services import INTERNAL, NETWORKS


class WalletSerializer(serializers.ModelSerializer):
    currency = serializers.SerializerMethodField()

    class Meta:
        model = Wallet
        fields = ["balance", "currency", "updated_at"]

    def get_currency(self, obj):
        return "XAF"


def _party(user):
    return {"name": user.full_name or user.identifier, "identifier": user.identifier}


class TransactionSerializer(serializers.ModelSerializer):
    direction = serializers.SerializerMethodField()
    network = serializers.SerializerMethodField()
    sender = serializers.SerializerMethodField()
    beneficiary = serializers.SerializerMethodField()
    counterpart_name = serializers.SerializerMethodField()

    class Meta:
        model = Transaction
        fields = ["id", "reference", "type", "direction", "amount", "fee", "status", "created_at",
                  "network", "sender", "beneficiary", "counterpart_name"]

    def _ext(self, obj):
        return {"name": obj.external_name, "identifier": obj.external_identifier}

    def get_direction(self, obj):
        uid = self.context["request"].user.pk
        return "in" if obj.recipient_wallet and obj.recipient_wallet.user_id == uid else "out"

    def get_network(self, obj):
        return NETWORKS.get(obj.method) or (INTERNAL if obj.type == Transaction.TRANSFER else "Portefeuille électronique")

    def get_sender(self, obj):
        return _party(obj.sender_wallet.user) if obj.sender_wallet else self._ext(obj)

    def get_beneficiary(self, obj):
        return _party(obj.recipient_wallet.user) if obj.recipient_wallet else self._ext(obj)

    def get_counterpart_name(self, obj):
        party = self.get_beneficiary(obj) if self.get_direction(obj) == "out" else self.get_sender(obj)
        return party["name"]


AMOUNT = dict(min_value=1, max_value=10**9)


class PinField(serializers.RegexField):
    def __init__(self, **kw):
        super().__init__(r"^\d{4}$", error_messages={"invalid": "Le PIN doit contenir 4 chiffres."}, write_only=True, **kw)


class RechargeInput(serializers.Serializer):
    amount = serializers.IntegerField(**AMOUNT)
    method = serializers.ChoiceField(choices=list(NETWORKS))
    pin = PinField()


class TransferInput(serializers.Serializer):
    recipient = serializers.CharField(max_length=150)
    amount = serializers.IntegerField(**AMOUNT)
    pin = PinField()


class WithdrawInput(serializers.Serializer):
    amount = serializers.IntegerField(**AMOUNT)
    method = serializers.ChoiceField(choices=["orange_money", "mtn_momo"])
    phone = serializers.CharField(max_length=30)
    pin = PinField()


class QuoteQuery(serializers.Serializer):
    type = serializers.ChoiceField(choices=["transfer", "withdrawal", "recharge"])
    amount = serializers.IntegerField(**AMOUNT)
