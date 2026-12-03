from django.urls import path

from . import views

urlpatterns = [
    path("wallet", views.WalletView.as_view()),
    path("transactions/quote", views.QuoteView.as_view()),
    path("transactions/recharge", views.RechargeView.as_view()),
    path("transactions/transfer", views.TransferView.as_view()),
    path("transactions/withdraw", views.WithdrawView.as_view()),
    path("transactions", views.TransactionList.as_view()),
    path("transactions/<uuid:pk>", views.TransactionDetail.as_view()),
    path("transactions/<uuid:pk>/receipt", views.TransactionDetail.as_view()),
]
