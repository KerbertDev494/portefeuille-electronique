from drf_spectacular.utils import extend_schema
from rest_framework.generics import ListAPIView
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.core.errors import ApiError

from .models import Notification
from .serializers import NotificationSerializer


class NotificationList(ListAPIView):
    serializer_class = NotificationSerializer

    def get_queryset(self):
        return Notification.objects.filter(user=self.request.user)


class UnreadCount(APIView):
    @extend_schema(responses={200: {"type": "object", "properties": {"count": {"type": "integer"}}}})
    def get(self, request):
        return Response({"count": Notification.objects.filter(user=request.user, is_read=False).count()})


class MarkRead(APIView):
    @extend_schema(request=None, responses={204: None})
    def post(self, request, pk):
        updated = Notification.objects.filter(pk=pk, user=request.user).update(is_read=True)
        if not updated:
            raise ApiError("not_found", "Notification introuvable.", 404)
        return Response(status=204)


class MarkAllRead(APIView):
    @extend_schema(request=None, responses={204: None})
    def post(self, request):
        Notification.objects.filter(user=request.user, is_read=False).update(is_read=True)
        return Response(status=204)
