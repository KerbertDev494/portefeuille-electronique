from django.db import models

# nom -> (valeur par défaut, description). Modifiables par l'administrateur (BF11).
DEFAULTS = {
    "max_per_transaction": (500000, "Plafond par transaction (FCFA)"),
    "max_per_day": (1000000, "Plafond par jour et par compte (FCFA)"),
    "max_balance": (5000000, "Solde maximum du portefeuille (FCFA)"),
    "fee_transfer_per_thousand": (
        3,
        "Tarif de transfert par 1 000 FCFA, avant remise de 2 %",
    ),
    "fee_withdrawal_per_thousand": (
        10,
        "Tarif de retrait par 1 000 FCFA, avant remise de 2 %",
    ),
    "fee_recharge": (0, "Frais de recharge (FCFA)"),
    "pin_max_attempts": (3, "Essais de PIN avant verrouillage"),
    "pin_lock_minutes": (15, "Durée du verrouillage (minutes)"),
    "code_validity_minutes": (10, "Validité du code de vérification (minutes)"),
}


class SystemParameter(models.Model):
    name = models.CharField(max_length=64, primary_key=True)
    value = models.CharField(max_length=64)
    description = models.CharField(max_length=200, blank=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.name}={self.value}"


def get_param(name):
    try:
        return int(SystemParameter.objects.get(pk=name).value)
    except (SystemParameter.DoesNotExist, ValueError):
        return DEFAULTS[name][0]


def all_params():
    return [{"name": n, "value": get_param(n), "description": d[1]} for n, d in DEFAULTS.items()]


def set_param(name, value):
    SystemParameter.objects.update_or_create(
        name=name, defaults={"value": str(int(value)), "description": DEFAULTS[name][1]}
    )
