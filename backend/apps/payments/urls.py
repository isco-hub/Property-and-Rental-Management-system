from django.urls import path
from rest_framework.routers import SimpleRouter
from .views import (
    PaymentViewSet, mtn_momo_payment, mtn_momo_status,
    airtel_money_payment, airtel_money_status, payment_status,
    mtn_momo_webhook, airtel_money_webhook,
)

router = SimpleRouter()
router.register(r'', PaymentViewSet, basename='payment')

urlpatterns = router.urls + [
    path('mtn-momo/',                               mtn_momo_payment,     name='mtn_momo_payment'),
    path('mtn-momo/status/<str:reference_id>/',     mtn_momo_status,      name='mtn_momo_status'),
    path('mtn-momo/webhook/',                       mtn_momo_webhook,     name='mtn_momo_webhook'),
    path('airtel-money/',                           airtel_money_payment, name='airtel_money_payment'),
    path('airtel-money/status/<str:reference_id>/', airtel_money_status,  name='airtel_money_status'),
    path('airtel-money/webhook/',                   airtel_money_webhook, name='airtel_money_webhook'),
    path('status/<str:reference_id>/',              payment_status,       name='payment_status'),
]
