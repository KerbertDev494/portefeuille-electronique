import uuid
from decimal import Decimal

from django.test import TestCase

from apps.core.models import set_param
from apps.core.testing import PIN, CacheClearMixin, client_for, make_user
from apps.wallet.models import Transaction, Wallet

B = "/api/v1/"


def key():
    return {"HTTP_IDEMPOTENCY_KEY": str(uuid.uuid4())}


def bal(u):
    return Wallet.objects.get(user=u).balance


class TransactionTests(CacheClearMixin, TestCase):
    def setUp(self):
        super().setUp()
        self.a = make_user("a@x.example", "Aïcha", balance=100000)
        self.b = make_user("b@x.example", "Brice")
        self.ca = client_for(self.a)

    def transfer(self, amount, to="b@x.example", pin=PIN, headers=None):
        return self.ca.post(B + "transactions/transfer", {"recipient": to, "amount": amount, "pin": pin}, format="json", **(headers or key()))

    def test_transfer_debits_fee_and_credits_recipient(self):
        r = self.transfer(20000)
        self.assertEqual(r.status_code, 201, r.content)
        self.assertEqual(bal(self.a), Decimal("79941"))  # 100000 - 20000 - 59
        self.assertEqual(bal(self.b), Decimal("20000"))
        d = r.json()
        self.assertEqual((d["direction"], d["status"], d["fee"]), ("out", "success", "59.00"))
        self.assertTrue(d["reference"].startswith("PE-"))

    def test_rg4_insufficient_funds_including_fee(self):
        r = self.transfer(99900)  # 99900 + 250 > 100000
        self.assertEqual(r.json()["code"], "insufficient_funds")
        self.assertEqual(bal(self.a), Decimal("100000"))

    def test_rg5_limits(self):
        self.assertEqual(self.transfer(0).status_code, 400)
        self.assertEqual(self.transfer(-5).status_code, 400)
        set_param("max_per_transaction", 1000)
        self.assertEqual(self.transfer(5000).json()["code"], "limit_exceeded")
        set_param("max_per_transaction", 500000)
        set_param("max_per_day", 30000)
        self.assertEqual(self.transfer(20000).status_code, 201)
        self.assertEqual(self.transfer(20000).json()["code"], "limit_exceeded")

    def test_rg6_self_transfer_and_unknown_recipient(self):
        self.assertEqual(self.transfer(1000, to="a@x.example").json()["code"], "self_transfer")
        self.assertEqual(self.transfer(1000, to="nobody@x.example").json()["code"], "recipient_not_found")

    def test_rg3_blocked_recipient_refused(self):
        self.b.status = "blocked"
        self.b.save()
        self.assertEqual(self.transfer(1000).json()["code"], "recipient_not_found")

    def test_wrong_pin_changes_nothing(self):
        r = self.transfer(1000, pin="0000")
        self.assertEqual(r.json()["code"], "pin_invalid")
        self.assertEqual(r.json()["attempts_left"], 2)
        self.assertEqual(Transaction.objects.filter(type="transfer").count(), 0)

    def test_rg9_idempotency_same_key_same_transaction(self):
        h = key()
        r1, r2 = self.transfer(10000, headers=h), self.transfer(10000, headers=h)
        self.assertEqual((r1.status_code, r2.status_code), (201, 200))
        self.assertEqual(r1.json()["id"], r2.json()["id"])
        self.assertEqual(bal(self.a), Decimal("89971"))  # un seul débit

    def test_missing_idempotency_key_rejected(self):
        r = self.ca.post(B + "transactions/transfer", {"recipient": "b@x.example", "amount": 100, "pin": PIN}, format="json")
        self.assertEqual(r.status_code, 400)

    def test_recharge(self):
        r = self.ca.post(B + "transactions/recharge", {"amount": 5000, "method": "orange_money", "pin": PIN}, format="json", **key())
        self.assertEqual(r.status_code, 201, r.content)
        self.assertEqual(bal(self.a), Decimal("105000"))

    def test_max_balance(self):
        set_param("max_balance", 100000)
        r = self.ca.post(B + "transactions/recharge", {"amount": 5000, "method": "card", "pin": PIN}, format="json", **key())
        self.assertEqual(r.json()["code"], "limit_exceeded")

    def test_withdraw_pending_then_admin_reject_refunds_with_traced_reversal(self):
        r = self.ca.post(B + "transactions/withdraw", {"amount": 30000, "method": "mtn_momo", "phone": "650987654", "pin": PIN}, format="json", **key())
        self.assertEqual(r.status_code, 201, r.content)
        self.assertEqual(r.json()["status"], "pending")
        self.assertEqual(bal(self.a), Decimal("69706"))  # 100000 - 30000 - 294
        admin = make_user("admin@x.example", "Admin", role="admin")
        res = client_for(admin).post(B + f"admin/transactions/{r.json()['id']}/reject")
        self.assertEqual(res.status_code, 200, res.content)
        self.assertEqual(bal(self.a), Decimal("100000"))
        self.assertTrue(Transaction.objects.filter(type="reversal", related_to_id=r.json()["id"]).exists())
        # le retrait déjà rejeté ne peut plus être traité
        self.assertEqual(client_for(admin).post(B + f"admin/transactions/{r.json()['id']}/approve").status_code, 400)

    def test_withdraw_cannot_exceed_balance_rg4(self):
        r = self.ca.post(B + "transactions/withdraw", {"amount": 100000, "method": "mtn_momo", "phone": "650987654", "pin": PIN}, format="json", **key())
        self.assertEqual(r.json()["code"], "insufficient_funds")

    def test_history_filters_and_receipt(self):
        self.transfer(1000)
        self.ca.post(B + "transactions/recharge", {"amount": 5000, "method": "card", "pin": PIN}, format="json", **key())
        allr = self.ca.get(B + "transactions").json()
        self.assertEqual(allr["count"], 3)  # dépôt initial + transfert + recharge
        only = self.ca.get(B + "transactions?type=transfer").json()
        self.assertEqual(only["count"], 1)
        tx = only["results"][0]
        rc = self.ca.get(B + f"transactions/{tx['id']}/receipt").json()
        self.assertEqual(rc["beneficiary"]["identifier"], "b@x.example")
        self.assertEqual(rc["sender"]["name"], "Aïcha")
        # un tiers ne voit pas la transaction d'un autre
        other = make_user("c@x.example")
        self.assertEqual(client_for(other).get(B + f"transactions/{tx['id']}").status_code, 404)

    def test_quote_shows_fees_rg11(self):
        transfer = self.ca.get(
            B + "transactions/quote?type=transfer&amount=1000"
        ).json()
        self.assertEqual((transfer["fee"], transfer["total"]), ("3.00", "1003.00"))

        withdrawal = self.ca.get(
            B + "transactions/quote?type=withdrawal&amount=1000"
        ).json()
        self.assertEqual((withdrawal["fee"], withdrawal["total"]), ("10.00", "1010.00"))

        larger_transfer = self.ca.get(
            B + "transactions/quote?type=transfer&amount=2000"
        ).json()
        larger_withdrawal = self.ca.get(
            B + "transactions/quote?type=withdrawal&amount=2000"
        ).json()
        self.assertEqual(larger_transfer["fee"], "6.00")
        self.assertEqual(larger_withdrawal["fee"], "20.00")

    def test_notifications_created_for_both_parties(self):
        self.transfer(1000)
        self.assertEqual(client_for(self.b).get(B + "notifications/unread-count").json()["count"], 1)

    def test_rg10_transaction_is_immutable(self):
        self.transfer(1000)
        tx = Transaction.objects.get(type="transfer")
        tx.amount = Decimal("1")
        with self.assertRaises(ValueError):
            tx.save()
        with self.assertRaises(ValueError):
            tx.delete()

    def test_rg12_admin_has_no_balance_edit_and_user_cannot_use_admin_api(self):
        self.assertEqual(self.ca.get(B + "admin/users").status_code, 403)
        admin = make_user("admin@x.example", "Admin", role="admin")
        c = client_for(admin)
        self.assertEqual(c.get(B + "admin/users").status_code, 200)
        users = c.get(B + "admin/users?q=Aïcha").json()["results"]
        self.assertEqual(users[0]["balance"], "100000.00")
        self.assertEqual(c.patch(B + f"admin/users/{self.a.pk}", {"balance": 1}, format="json").status_code, 404)

    def test_admin_block_unblock_settings_and_audit(self):
        admin = make_user("admin@x.example", "Admin", role="admin")
        c = client_for(admin)
        self.assertEqual(c.post(B + f"admin/users/{self.b.pk}/block").json()["status"], "blocked")
        self.assertEqual(self.transfer(1000).json()["code"], "recipient_not_found")
        self.assertEqual(c.post(B + f"admin/users/{self.b.pk}/unblock").json()["status"], "active")
        r = c.put(
            B + "admin/settings",
            {"fee_transfer_per_thousand": 7},
            format="json",
        )
        self.assertEqual(r.status_code, 200, r.content)
        self.assertEqual(
            client_for(self.a)
            .get(B + "transactions/quote?type=transfer&amount=1000")
            .json()["fee"],
            "7.00",
        )
        actions = {l["action"] for l in c.get(B + "admin/audit-logs").json()["results"]}
        self.assertTrue({"account_blocked", "account_unblocked", "setting_changed"} <= actions)
        self.assertEqual(c.put(B + "admin/settings", {"inconnu": 1}, format="json").status_code, 400)
