from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers

from .models import User

PIN = dict(min_length=4, max_length=4)


def _pin(**kw):
    return serializers.RegexField(r"^\d{4}$", error_messages={"invalid": "Le PIN doit contenir 4 chiffres."}, **kw)


class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ["id", "identifier", "full_name", "role", "status", "created_at"]
        read_only_fields = ["id", "identifier", "role", "status", "created_at"]


class RegisterSerializer(serializers.Serializer):
    identifier = serializers.CharField(max_length=150)
    full_name = serializers.CharField(max_length=150)
    password = serializers.CharField(write_only=True, trim_whitespace=False)

    def validate_password(self, value):
        validate_password(value)
        return value


class IdentifierSerializer(serializers.Serializer):
    identifier = serializers.CharField(max_length=150)


class VerifySerializer(serializers.Serializer):
    identifier = serializers.CharField(max_length=150)
    code = serializers.RegexField(r"^\d{6}$")


class SetPinSerializer(serializers.Serializer):
    pin_token = serializers.CharField()
    pin = _pin()


class LoginSerializer(serializers.Serializer):
    identifier = serializers.CharField(max_length=150)
    password = serializers.CharField(trim_whitespace=False)


class PinLoginSerializer(serializers.Serializer):
    pin_token = serializers.CharField()
    pin = _pin()


class RefreshSerializer(serializers.Serializer):
    refresh = serializers.CharField()


class ChangePasswordSerializer(serializers.Serializer):
    old_password = serializers.CharField(trim_whitespace=False)
    new_password = serializers.CharField(trim_whitespace=False)

    def validate_new_password(self, value):
        validate_password(value)
        return value


class ChangePinSerializer(serializers.Serializer):
    old_pin = _pin()
    new_pin = _pin()


class AuthResponseSerializer(serializers.Serializer):
    access = serializers.CharField()
    refresh = serializers.CharField()
    user = UserSerializer()
