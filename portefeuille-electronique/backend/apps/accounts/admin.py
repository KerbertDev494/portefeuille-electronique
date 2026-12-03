from django.contrib import admin

from .models import User, VerificationCode


@admin.register(User)
class UserAdmin(admin.ModelAdmin):
    list_display = ("identifier", "full_name", "role", "status", "created_at")
    list_filter = ("role", "status")
    search_fields = ("identifier", "full_name")
    readonly_fields = ("password", "pin_hash", "failed_pin_attempts", "locked_until", "created_at", "last_login")
    fields = ("identifier", "full_name", "role", "status") + readonly_fields

    def has_add_permission(self, request):
        return False

    def has_delete_permission(self, request, obj=None):
        return False


@admin.register(VerificationCode)
class VerificationCodeAdmin(admin.ModelAdmin):
    list_display = ("user", "expires_at", "used", "attempts")

    def has_change_permission(self, request, obj=None):
        return False

    def has_add_permission(self, request):
        return False
