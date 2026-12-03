from django.urls import path

from . import views

urlpatterns = [
    path("stats", views.StatsView.as_view()),
    path("users", views.UserList.as_view()),
    path("users/<int:pk>/block", views.BlockUser.as_view()),
    path("users/<int:pk>/unblock", views.UnblockUser.as_view()),
    path("transactions", views.TransactionList.as_view()),
    path("transactions/<uuid:pk>/approve", views.ApproveWithdrawal.as_view()),
    path("transactions/<uuid:pk>/reject", views.RejectWithdrawal.as_view()),
    path("settings", views.SettingsView.as_view()),
    path("audit-logs", views.AuditLogList.as_view()),
]
