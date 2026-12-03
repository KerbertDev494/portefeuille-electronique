from rest_framework.exceptions import APIException


class ApiError(APIException):
    """Erreur métier au format {code, detail, ...extras}."""

    def __init__(self, code, detail, status_code=400, **extra):
        self.status_code = status_code
        self.code = code
        self.extra = extra
        super().__init__(detail=detail, code=code)
