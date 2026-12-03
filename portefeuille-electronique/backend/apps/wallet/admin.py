from django.contrib import admin

from .models import Transaction, Wallet


class ReadOnly(admin.ModelAdmin):
    def has_add_permission(self, request):
        return False

    def has_change_permission(self, request, obj=None):
        return False

    def has_delete_permission(self, request, obj=None):
        return False


@admin.register(Wallet)
class WalletAdmin(ReadOnly):  # RG12 : aucun solde modifiable sans opération tracée
    list_display = ("user", "balance", "updated_at")
    search_fields = ("user__identifier", "user__full_name")


@admin.register(Transaction)
class TransactionAdmin(ReadOnly):
    list_display = ("reference", "type", "amount", "fee", "status", "created_at")
    list_filter = ("type", "status")
    search_fields = ("reference",)
