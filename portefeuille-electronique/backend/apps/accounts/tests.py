from django.test import TestCase, override_settings

from apps.accounts.models import User
from apps.audit.models import AuditLog
from apps.core.testing import PASSWORD, PIN, CacheClearMixin, client_for, make_user
from rest_framework.test import APIClient

BASE = "/api/v1/"


@override_settings(EXPOSE_DEBUG_CODE=True)
class AuthFlowTests(CacheClearMixin, TestCase):
    def setUp(self):
        super().setUp()
        self.c = APIClient()

    def _register(self, ident="677123456"):
        r = self.c.post(BASE + "auth/register", {"identifier": ident, "full_name": "Aïcha", "password": PASSWORD}, format="json")
        self.assertEqual(r.status_code, 201, r.content)
        return r.json()

    def test_full_signup_then_login(self):
        reg = self._register()
        self.assertEqual(reg["identifier"], "+237677123456")
        ver = self.c.post(BASE + "auth/verify", {"identifier": reg["identifier"], "code": reg["debug_code"]}, format="json")
        self.assertEqual(ver.status_code, 200, ver.content)
        r = self.c.post(BASE + "auth/set-pin", {"pin_token": ver.json()["pin_token"], "pin": PIN}, format="json")
        self.assertEqual(r.status_code, 200, r.content)
        self.assertEqual(User.objects.get(identifier="+237677123456").status, "active")
        self.assertTrue(User.objects.get(identifier="+237677123456").wallet.balance == 0)
        # connexion : mot de passe puis PIN
        lg = self.c.post(BASE + "auth/login", {"identifier": "677123456", "password": PASSWORD}, format="json")
        self.assertEqual(lg.status_code, 200)
        r = self.c.post(BASE + "auth/pin", {"pin_token": lg.json()["pin_token"], "pin": PIN}, format="json")
        self.assertEqual(r.status_code, 200)
        self.assertIn("access", r.json())

    def test_identifier_unique_rg1(self):
        make_user("a@x.example")
        r = self.c.post(BASE + "auth/register", {"identifier": "a@x.example", "full_name": "B", "password": PASSWORD}, format="json")
        self.assertEqual(r.status_code, 400)

    def test_wrong_code_rejected_and_account_stays_pending(self):
        reg = self._register()
        bad = "000000" if reg["debug_code"] != "000000" else "111111"
        r = self.c.post(BASE + "auth/verify", {"identifier": reg["identifier"], "code": bad}, format="json")
        self.assertEqual(r.json()["code"], "code_invalid")
        self.assertEqual(User.objects.get(identifier=reg["identifier"]).status, "pending")

    def test_pending_cannot_login(self):
        self._register()
        r = self.c.post(BASE + "auth/login", {"identifier": "677123456", "password": PASSWORD}, format="json")
        self.assertEqual(r.status_code, 403)
        self.assertEqual(r.json()["code"], "account_not_active")

    def test_pin_lock_after_three_failures_rg7(self):
        make_user("a@x.example")
        tok = self.c.post(BASE + "auth/login", {"identifier": "a@x.example", "password": PASSWORD}, format="json").json()["pin_token"]
        codes = []
        for _ in range(3):
            r = self.c.post(BASE + "auth/pin", {"pin_token": tok, "pin": "9999"}, format="json")
            codes.append((r.status_code, r.json()["code"]))
        self.assertEqual(codes, [(400, "pin_invalid"), (400, "pin_invalid"), (423, "account_locked")])
        # même avec le bon PIN, le compte reste verrouillé
        r = self.c.post(BASE + "auth/pin", {"pin_token": tok, "pin": PIN}, format="json")
        self.assertEqual(r.status_code, 423)
        self.assertTrue(AuditLog.objects.filter(action="pin_locked").exists())

    def test_change_pin_and_password(self):
        u = make_user("a@x.example")
        c = client_for(u)
        self.assertEqual(c.post(BASE + "me/change-pin", {"old_pin": PIN, "new_pin": "4321"}, format="json").status_code, 204)
        self.assertEqual(c.post(BASE + "me/change-pin", {"old_pin": PIN, "new_pin": "1111"}, format="json").status_code, 400)
        self.assertEqual(c.post(BASE + "me/change-password", {"old_password": PASSWORD, "new_password": "Nouveau#2026x"}, format="json").status_code, 204)

    def test_requires_auth(self):
        self.assertEqual(APIClient().get(BASE + "wallet").status_code, 401)
        self.assertEqual(APIClient().get(BASE + "me").json()["code"], "not_authenticated")

    def test_blocked_user_refused(self):
        u = make_user("a@x.example", status=User.BLOCKED)
        r = client_for(u).get(BASE + "wallet")
        self.assertEqual(r.status_code, 403)
        self.assertEqual(r.json()["code"], "account_not_active")
