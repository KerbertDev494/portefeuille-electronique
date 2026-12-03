from django.core.cache import cache
from rest_framework.test import APIClient
from rest_framework_simplejwt.tokens import RefreshToken

from apps.accounts.models import User

PIN = "1234"
PASSWORD = "Demo@2026"


def make_user(ident, name="Test", balance=0, status=User.ACTIVE, role=User.USER):
    from apps.wallet.services import seed_balance

    u = User.objects.create_user(ident, name, PASSWORD, pin=PIN, status=status, role=role)
    if balance:
        seed_balance(u, balance)
    return u


def client_for(user):
    c = APIClient()
    c.credentials(HTTP_AUTHORIZATION=f"Bearer {RefreshToken.for_user(user).access_token}")
    return c


class CacheClearMixin:
    def setUp(self):
        super().setUp()
        cache.clear()  # remet à zéro les compteurs de limitation de débit
