from .models import AuditLog


def _ip(request):
    if request is None:
        return None
    fwd = request.META.get("HTTP_X_FORWARDED_FOR")
    return (fwd.split(",")[0].strip() if fwd else request.META.get("REMOTE_ADDR")) or None


def log(action, actor=None, object_type="", object_id="", details=None, request=None, actor_label=""):
    """Enregistre une action sensible (connexion, transaction, action admin)."""
    return AuditLog.objects.create(
        actor=actor if getattr(actor, "pk", None) else None,
        actor_label=actor_label or (actor.identifier if getattr(actor, "pk", None) else ""),
        action=action,
        object_type=object_type,
        object_id=str(object_id),
        details=details or {},
        ip_address=_ip(request),
    )
