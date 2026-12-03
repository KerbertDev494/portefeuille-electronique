import re

from .errors import ApiError

_EMAIL = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def normalize_identifier(raw):
    """E-mail en minuscules, ou téléphone au format +<indicatif><numéro> (9 chiffres => +237)."""
    value = (raw or "").strip()
    if "@" in value:
        if not _EMAIL.match(value):
            raise ApiError("validation_error", "Adresse e-mail invalide.")
        return value.lower()
    digits = re.sub(r"[\s().-]", "", value)
    if re.fullmatch(r"\d{9}", digits):
        digits = "+237" + digits
    elif re.fullmatch(r"237\d{9}", digits):
        digits = "+" + digits
    elif re.fullmatch(r"00\d{8,14}", digits):
        digits = "+" + digits[2:]
    if not re.fullmatch(r"\+\d{8,15}", digits):
        raise ApiError("validation_error", "Numéro de téléphone ou e-mail invalide.")
    return digits
