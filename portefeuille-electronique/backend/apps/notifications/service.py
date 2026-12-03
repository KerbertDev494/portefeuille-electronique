from .models import Notification


def notify(user, message, kind=Notification.TRANSACTION, transaction=None):
    return Notification.objects.create(user=user, message=message, kind=kind, transaction=transaction)
