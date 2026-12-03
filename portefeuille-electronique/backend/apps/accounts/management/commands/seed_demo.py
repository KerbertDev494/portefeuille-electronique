from django.core.management.base import BaseCommand
from django.db import transaction

from apps.accounts.models import User
from apps.wallet import services


class Command(BaseCommand):
    help = "Crée l'administrateur et des comptes de démonstration."

    def handle(self, *args, **opts):
        pw, pin = "Demo@2026", "1234"
        with transaction.atomic():
            if not User.objects.filter(identifier="admin@portefeuille.example").exists():
                User.objects.create_superuser("admin@portefeuille.example", "Admin principal", pw, pin=pin)
            for ident, name, start in [
                ("aicha@portefeuille.example", "Aïcha Mbarga", 125500),
                ("carine@portefeuille.example", "Carine Eyenga", 38200),
                ("brice@portefeuille.example", "Brice Tamo", 0),
            ]:
                if User.objects.filter(identifier=ident).exists():
                    continue
                u = User.objects.create_user(ident, name, pw, pin=pin, status=User.ACTIVE)
                if start:
                    services.seed_balance(u, start)
        self.stdout.write(self.style.SUCCESS(f"Comptes prêts. Mot de passe : {pw} · PIN : {pin}"))
