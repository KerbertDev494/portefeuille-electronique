from datetime import timedelta
from decimal import Decimal

from django.db.models import Count, Q, Sum
from django.shortcuts import get_object_or_404
from django.utils import timezone
from drf_spectacular.utils import OpenApiParameter, extend_schema, inline_serializer
from rest_framework import serializers as s
from rest_framework.generics import ListAPIView
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.accounts.models import User
from apps.audit import service as audit
from apps.audit.models import AuditLog
from apps.core.errors import ApiError
from apps.core.models import DEFAULTS, all_params, get_param, set_param
from apps.core.permissions import IsAdminRole
from apps.notifications.models import Notification
from apps.notifications.service import notify
from apps.wallet import services as wallet_services
from apps.wallet.models import Transaction

from .serializers import AdminTransactionSerializer, AdminUserSerializer, AuditLogSerializer

Q_PARAMS = [OpenApiParameter("q", str), OpenApiParameter("status", str)]


class AdminBase:
    permission_classes = [IsAdminRole]


class StatsView(AdminBase, APIView):
    @extend_schema(responses={200: inline_serializer("StatsOut", {
        "operations_today": s.IntegerField(), "volume_today": s.CharField(),
        "active_accounts": s.IntegerField(), "pending_operations": s.IntegerField()})})
    def get(self, request):
        start = timezone.localtime().replace(hour=0, minute=0, second=0, microsecond=0)
        today = Transaction.objects.filter(created_at__gte=start).exclude(type=Transaction.REVERSAL)
        volume = today.filter(status=Transaction.SUCCESS).aggregate(v=Sum("amount"))["v"] or Decimal(0)
        return Response({
            "operations_today": today.count(),
            "volume_today": f"{volume:.2f}",
            "active_accounts": User.objects.filter(status=User.ACTIVE).count(),
            "pending_operations": Transaction.objects.filter(status=Transaction.PENDING).count(),
        })


class UserList(AdminBase, ListAPIView):
    serializer_class = AdminUserSerializer

    @extend_schema(parameters=Q_PARAMS)
    def get(self, *a, **k):
        return super().get(*a, **k)

    def get_queryset(self):
        qs, p = User.objects.select_related("wallet").order_by("-created_at"), self.request.query_params
        if p.get("status"):
            qs = qs.filter(status=p["status"])
        if p.get("q"):
            qs = qs.filter(Q(identifier__icontains=p["q"]) | Q(full_name__icontains=p["q"]))
        return qs


class _UserAction(AdminBase, APIView):
    @extend_schema(request=None, responses={200: AdminUserSerializer})
    def post(self, request, pk):
        user = get_object_or_404(User.objects.select_related("wallet"), pk=pk)
        self.apply(request, user)
        return Response(AdminUserSerializer(user).data)


class BlockUser(_UserAction):
    def apply(self, request, user):
        if user.role == User.ADMIN:
            raise ApiError("validation_error", "Un compte administrateur ne peut pas être bloqué ici.")
        user.status = User.BLOCKED
        user.save(update_fields=["status"])
        audit.log("account_blocked", actor=request.user, object_type="User", object_id=user.pk, details={"identifier": user.identifier}, request=request)
        notify(user, "Votre compte a été bloqué par l'administration.", Notification.SECURITY)


class UnblockUser(_UserAction):
    def apply(self, request, user):
        if user.status != User.BLOCKED:
            raise ApiError("validation_error", "Ce compte n'est pas bloqué.")
        user.status = User.ACTIVE if user.pin_hash else User.PENDING
        user.failed_pin_attempts, user.locked_until = 0, None
        user.save(update_fields=["status", "failed_pin_attempts", "locked_until"])
        audit.log("account_unblocked", actor=request.user, object_type="User", object_id=user.pk, details={"identifier": user.identifier}, request=request)
        notify(user, "Votre compte a été débloqué.", Notification.SECURITY)


class TransactionList(AdminBase, ListAPIView):
    serializer_class = AdminTransactionSerializer

    @extend_schema(parameters=Q_PARAMS + [OpenApiParameter("type", str)])
    def get(self, *a, **k):
        return super().get(*a, **k)

    def get_queryset(self):
        qs = Transaction.objects.select_related("sender_wallet__user", "recipient_wallet__user")
        p = self.request.query_params
        for f in ("type", "status"):
            if p.get(f):
                qs = qs.filter(**{f: p[f]})
        if p.get("q"):
            q = p["q"]
            qs = qs.filter(Q(reference__icontains=q) | Q(sender_wallet__user__identifier__icontains=q)
                           | Q(recipient_wallet__user__identifier__icontains=q)
                           | Q(sender_wallet__user__full_name__icontains=q) | Q(recipient_wallet__user__full_name__icontains=q))
        return qs


class ApproveWithdrawal(AdminBase, APIView):
    @extend_schema(request=None, responses={200: AdminTransactionSerializer})
    def post(self, request, pk):
        tx = wallet_services.approve_withdrawal(get_object_or_404(Transaction, pk=pk).pk, request.user, request)
        return Response(AdminTransactionSerializer(tx).data)


class RejectWithdrawal(AdminBase, APIView):
    @extend_schema(request=None, responses={200: AdminTransactionSerializer})
    def post(self, request, pk):
        tx = wallet_services.reject_withdrawal(get_object_or_404(Transaction, pk=pk).pk, request.user, request)
        return Response(AdminTransactionSerializer(tx).data)


class SettingsView(AdminBase, APIView):
    @extend_schema(responses={200: inline_serializer("SettingOut", {"name": s.CharField(), "value": s.IntegerField(), "description": s.CharField()}, many=True)})
    def get(self, request):
        return Response(all_params())

    @extend_schema(request=inline_serializer("SettingsIn", {"max_per_transaction": s.IntegerField(required=False)}), responses={200: None})
    def put(self, request):
        data = request.data if isinstance(request.data, dict) else {}
        for name, value in data.items():
            if name not in DEFAULTS:
                raise ApiError("validation_error", f"Paramètre inconnu : {name}.")
            if isinstance(value, bool) or not isinstance(value, int) or value < 0:
                raise ApiError("validation_error", f"Valeur invalide pour {name} (entier positif attendu).")
        for name, value in data.items():
            old = get_param(name)
            if old != value:
                set_param(name, value)
                audit.log("setting_changed", actor=request.user, object_type="SystemParameter", object_id=name,
                          details={"old": old, "new": value}, request=request)
        return Response(all_params())


class AuditLogList(AdminBase, ListAPIView):
    serializer_class = AuditLogSerializer

    @extend_schema(parameters=[OpenApiParameter("action", str), OpenApiParameter("q", str)])
    def get(self, *a, **k):
        return super().get(*a, **k)

    def get_queryset(self):
        qs, p = AuditLog.objects.all(), self.request.query_params
        if p.get("action"):
            qs = qs.filter(action=p["action"])
        if p.get("q"):
            qs = qs.filter(Q(actor_label__icontains=p["q"]) | Q(object_id__icontains=p["q"]) | Q(action__icontains=p["q"]))
        return qs
