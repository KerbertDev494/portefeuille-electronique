from django.http import Http404
from rest_framework import exceptions as drf
from rest_framework.response import Response
from rest_framework.views import exception_handler as drf_exception_handler

from .errors import ApiError


def _flatten(value):
    if isinstance(value, dict):
        return {k: _flatten(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [_flatten(v) if isinstance(v, (dict, list)) else str(v) for v in value]
    return [str(value)]


def api_exception_handler(exc, context):
    if isinstance(exc, Http404):
        exc = drf.NotFound()
    response = drf_exception_handler(exc, context)
    if response is None:
        return None  # erreur 500 gérée par Django

    if isinstance(exc, ApiError):
        body = {"code": exc.code, "detail": str(exc.detail), **exc.extra}
    elif isinstance(exc, drf.ValidationError):
        data = response.data
        errors = _flatten(data) if isinstance(data, dict) else {"non_field_errors": _flatten(data)}
        body = {"code": "validation_error", "detail": "Certaines informations sont invalides.", "errors": errors}
    elif isinstance(exc, (drf.NotAuthenticated, drf.AuthenticationFailed)):
        body = {"code": "not_authenticated", "detail": "Authentification requise ou jeton invalide."}
    elif isinstance(exc, drf.PermissionDenied):
        body = {"code": "permission_denied", "detail": "Vous n'avez pas le droit d'effectuer cette action."}
    elif isinstance(exc, drf.NotFound):
        body = {"code": "not_found", "detail": "Ressource introuvable."}
    elif isinstance(exc, drf.Throttled):
        wait = int(exc.wait or 0)
        body = {"code": "throttled", "detail": f"Trop de tentatives. Réessayez dans {wait} secondes."}
    elif isinstance(exc, drf.ParseError):
        body = {"code": "validation_error", "detail": "Requête JSON invalide."}
    else:
        body = {"code": "error", "detail": str(getattr(exc, "detail", exc))}
    return Response(body, status=response.status_code)
