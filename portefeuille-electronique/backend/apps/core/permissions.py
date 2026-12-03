from rest_framework.permissions import BasePermission

from .errors import ApiError


class IsActiveUser(BasePermission):
    """Utilisateur authentifié ET compte actif (RG3 : ni en attente, ni bloqué)."""

    def has_permission(self, request, view):
        user = request.user
        if not (user and user.is_authenticated):
            return False
        if user.status != "active":
            raise ApiError("account_not_active", "Votre compte n'est pas actif.", 403)
        return True


class IsAdminRole(IsActiveUser):
    def has_permission(self, request, view):
        if not super().has_permission(request, view):
            return False
        if request.user.role != "admin":
            from rest_framework.exceptions import PermissionDenied

            raise PermissionDenied()
        return True
