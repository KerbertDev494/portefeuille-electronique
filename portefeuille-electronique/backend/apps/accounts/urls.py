from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView

from . import views

urlpatterns = [
    path("auth/register", views.RegisterView.as_view()),
    path("auth/resend-code", views.ResendCodeView.as_view()),
    path("auth/verify", views.VerifyView.as_view()),
    path("auth/set-pin", views.SetPinView.as_view()),
    path("auth/login", views.LoginView.as_view()),
    path("auth/pin", views.PinLoginView.as_view()),
    path("auth/token/refresh", TokenRefreshView.as_view()),
    path("auth/logout", views.LogoutView.as_view()),
    path("me", views.MeView.as_view()),
    path("me/change-password", views.ChangePasswordView.as_view()),
    path("me/change-pin", views.ChangePinView.as_view()),
    path("me/limits", views.LimitsView.as_view()),
]
