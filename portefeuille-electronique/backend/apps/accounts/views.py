from drf_spectacular.utils import extend_schema, inline_serializer
from rest_framework import serializers as s
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.exceptions import TokenError
from rest_framework_simplejwt.tokens import RefreshToken

from apps.core.models import get_param
from apps.wallet import services as wallet_services

from . import serializers as ser
from . import services


class PublicView(APIView):
    permission_classes = [AllowAny]
    authentication_classes = []
    throttle_scope = "auth"


def _auth_payload(data):
    return {"access": data["access"], "refresh": data["refresh"], "user": ser.UserSerializer(data["user"]).data}


class RegisterView(PublicView):
    @extend_schema(request=ser.RegisterSerializer, responses={201: inline_serializer("RegisterOut", {
        "identifier": s.CharField(), "expires_in": s.IntegerField(), "debug_code": s.CharField(required=False)})})
    def post(self, request):
        d = ser.RegisterSerializer(data=request.data)
        d.is_valid(raise_exception=True)
        return Response(services.register(request=request, **d.validated_data), status=201)


class ResendCodeView(PublicView):
    @extend_schema(request=ser.IdentifierSerializer, responses={200: inline_serializer("ResendOut", {"expires_in": s.IntegerField()})})
    def post(self, request):
        d = ser.IdentifierSerializer(data=request.data)
        d.is_valid(raise_exception=True)
        return Response(services.resend_code(d.validated_data["identifier"]))


class VerifyView(PublicView):
    @extend_schema(request=ser.VerifySerializer, responses={200: inline_serializer("VerifyOut", {"pin_token": s.CharField()})})
    def post(self, request):
        d = ser.VerifySerializer(data=request.data)
        d.is_valid(raise_exception=True)
        return Response(services.verify_code(request=request, **d.validated_data))


class SetPinView(PublicView):
    @extend_schema(request=ser.SetPinSerializer, responses={200: ser.AuthResponseSerializer})
    def post(self, request):
        d = ser.SetPinSerializer(data=request.data)
        d.is_valid(raise_exception=True)
        return Response(_auth_payload(services.set_pin(request=request, **d.validated_data)))


class LoginView(PublicView):
    @extend_schema(request=ser.LoginSerializer, responses={200: inline_serializer("LoginOut", {"pin_token": s.CharField()})})
    def post(self, request):
        d = ser.LoginSerializer(data=request.data)
        d.is_valid(raise_exception=True)
        return Response(services.login(request=request, **d.validated_data))


class PinLoginView(PublicView):
    @extend_schema(request=ser.PinLoginSerializer, responses={200: ser.AuthResponseSerializer})
    def post(self, request):
        d = ser.PinLoginSerializer(data=request.data)
        d.is_valid(raise_exception=True)
        return Response(_auth_payload(services.login_pin(request=request, **d.validated_data)))


class LogoutView(PublicView):
    @extend_schema(request=ser.RefreshSerializer, responses={204: None})
    def post(self, request):
        d = ser.RefreshSerializer(data=request.data)
        d.is_valid(raise_exception=True)
        try:
            RefreshToken(d.validated_data["refresh"]).blacklist()
        except TokenError:
            pass
        return Response(status=204)


class MeView(APIView):
    @extend_schema(responses={200: ser.UserSerializer})
    def get(self, request):
        return Response(ser.UserSerializer(request.user).data)

    @extend_schema(request=ser.UserSerializer, responses={200: ser.UserSerializer})
    def patch(self, request):
        d = ser.UserSerializer(request.user, data=request.data, partial=True)
        d.is_valid(raise_exception=True)
        d.save()
        from apps.audit import service as audit

        audit.log("profile_updated", actor=request.user, object_type="User", object_id=request.user.pk, request=request)
        return Response(d.data)


class ChangePasswordView(APIView):
    @extend_schema(request=ser.ChangePasswordSerializer, responses={204: None})
    def post(self, request):
        d = ser.ChangePasswordSerializer(data=request.data)
        d.is_valid(raise_exception=True)
        services.change_password(request.user, d.validated_data["old_password"], d.validated_data["new_password"], request)
        return Response(status=204)


class ChangePinView(APIView):
    @extend_schema(request=ser.ChangePinSerializer, responses={204: None})
    def post(self, request):
        d = ser.ChangePinSerializer(data=request.data)
        d.is_valid(raise_exception=True)
        services.change_pin(request.user, d.validated_data["old_pin"], d.validated_data["new_pin"], request)
        return Response(status=204)


class LimitsView(APIView):
    @extend_schema(responses={200: inline_serializer("LimitsOut", {
        "per_transaction": s.IntegerField(), "per_day": s.IntegerField(), "used_today": s.IntegerField(),
        "max_balance": s.IntegerField(), "fees": s.DictField(child=s.IntegerField())})})
    def get(self, request):
        return Response({
            "per_transaction": get_param("max_per_transaction"),
            "per_day": get_param("max_per_day"),
            "used_today": int(wallet_services.daily_used(request.user)),
            "max_balance": get_param("max_balance"),
            "fees": {
                "transfer": get_param("fee_transfer_per_thousand"),
                "withdrawal": get_param("fee_withdrawal_per_thousand"),
                "recharge": get_param("fee_recharge"),
            },
        })
