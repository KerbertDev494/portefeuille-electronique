import threading
import uuid
from decimal import Decimal

from django.db import connections
from django.test import TransactionTestCase, skipIfDBFeature

from apps.core.testing import PIN, client_for, make_user
from apps.wallet.models import Wallet


@skipIfDBFeature("is_sqlite")  # nécessite PostgreSQL (verrouillage de lignes)
class ConcurrencyTests(TransactionTestCase):
    def test_parallel_transfers_never_double_debit(self):
        """Plan de tests : deux transferts simultanés ne provoquent aucun double débit."""
        a = make_user("a@x.example", "A", balance=1000)
        make_user("b@x.example", "B")
        results = []

        def run():
            try:
                c = client_for(a)
                r = c.post("/api/v1/transactions/transfer", {"recipient": "b@x.example", "amount": 700, "pin": PIN},
                           format="json", HTTP_IDEMPOTENCY_KEY=str(uuid.uuid4()))
                results.append(r.status_code)
            finally:
                connections.close_all()

        threads = [threading.Thread(target=run) for _ in range(2)]
        [t.start() for t in threads]
        [t.join() for t in threads]
        self.assertEqual(sorted(results), [201, 400])  # un seul passe, l'autre : solde insuffisant
        self.assertGreaterEqual(Wallet.objects.get(user=a).balance, 0)
        self.assertEqual(Wallet.objects.get(user=a).balance, Decimal("1000") - Decimal("700") - Decimal("250"))
