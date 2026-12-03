from datetime import datetime, time

from django.db.models import Q
from django.utils import timezone
from drf_spectacular.utils import OpenApiParameter, extend_schema, inline_serializer
from rest_framework import serializers as s
from rest_framework.generics import ListAPIView, RetrieveAPIView
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.core.errors import ApiError

from . import services
from .models import Transaction, Wallet
from .serializers import (QuoteQuery, RechargeInput, TransactionSerializer, TransferInput, WalletSerializer,
                          WithdrawInput)

IDEM = OpenApiParameter("Idempotency-Key", str, OpenApiParameter.HEADER, required=True)


def idem_key(request):
    key = request.headers.get("Idempotency-Key", "").strip()
    if not key or len(key) > 64:
        raise ApiError("validation_error", "En-tête Idempotency-Key manquant ou invalide.")
    return key


def mine(user):
    return Transaction.objects.filter(Q(sender_wallet__user=user) | Q(recipient_wallet__user=user)).select_related(
        "sender_wallet__user", "recipient_wallet__user")


class WalletView(APIView):
    @extend_schema(responses={200: WalletSerializer})
    def get(self, request):
        return Response(WalletSerializer(Wallet.objects.get(user=request.user)).data)


class QuoteView(APIView):
    @extend_schema(parameters=[QuoteQuery], responses={200: inline_serializer("QuoteOut", {
        "amount": s.DecimalField(14, 2), "fee": s.DecimalField(14, 2), "total": s.DecimalField(14, 2)})})
    def get(self, request):
        q = QuoteQuery(data=request.query_params)
        q.is_valid(raise_exception=True)
        out = services.quote(q.validated_data["type"], q.validated_data["amount"])
        return Response({k: f"{v:.2f}" for k, v in out.items()})


class _Money(APIView):
    input_class = None

    def respond(self, request, tx, created):
        data = TransactionSerializer(tx, context={"request": request}).data
        return Response(data, status=201 if created else 200)

    def parse(self, request):
        d = self.input_class(data=request.data)
        d.is_valid(raise_exception=True)
        return d.validated_data


class RechargeView(_Money):
    input_class = RechargeInput

    @extend_schema(request=RechargeInput, parameters=[IDEM], responses={201: TransactionSerializer})
    def post(self, request):
        d = self.parse(request)
        return self.respond(request, *services.recharge(request.user, d["amount"], d["method"], d["pin"], idem_key(request), request))


class TransferView(_Money):
    input_class = TransferInput

    @extend_schema(request=TransferInput, parameters=[IDEM], responses={201: TransactionSerializer})
    def post(self, request):
        d = self.parse(request)
        return self.respond(request, *services.transfer(request.user, d["recipient"], d["amount"], d["pin"], idem_key(request), request))


class WithdrawView(_Money):
    input_class = WithdrawInput

    @extend_schema(request=WithdrawInput, parameters=[IDEM], responses={201: TransactionSerializer})
    def post(self, request):
        d = self.parse(request)
        return self.respond(request, *services.withdraw(request.user, d["amount"], d["method"], d["phone"], d["pin"], idem_key(request), request))


class TransactionList(ListAPIView):
    serializer_class = TransactionSerializer

    @extend_schema(parameters=[
        OpenApiParameter("type", str), OpenApiParameter("status", str),
        OpenApiParameter("date_from", str, description="YYYY-MM-DD"), OpenApiParameter("date_to", str, description="YYYY-MM-DD")])
    def get(self, *a, **k):
        return super().get(*a, **k)

    def get_queryset(self):
        qs, p = mine(self.request.user), self.request.query_params
        if p.get("type"):
            qs = qs.filter(type=p["type"])
        if p.get("status"):
            qs = qs.filter(status=p["status"])
        tz = timezone.get_current_timezone()
        try:
            if p.get("date_from"):
                qs = qs.filter(created_at__gte=datetime.combine(datetime.strptime(p["date_from"], "%Y-%m-%d").date(), time.min, tz))
            if p.get("date_to"):
                qs = qs.filter(created_at__lte=datetime.combine(datetime.strptime(p["date_to"], "%Y-%m-%d").date(), time.max, tz))
        except ValueError:
            raise ApiError("validation_error", "Date invalide (format AAAA-MM-JJ).")
        return qs


class TransactionDetail(RetrieveAPIView):
    serializer_class = TransactionSerializer

    def get_queryset(self):
        return mine(self.request.user)
