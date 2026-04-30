from django.urls import path, include
from rest_framework.routers import SimpleRouter
from .views import InvoiceViewSet
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

router = SimpleRouter()
router.register(r'invoices', InvoiceViewSet, basename='invoice')


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def trigger_invoices(request):
    from apps.billing.tasks import generate_monthly_invoices, mark_overdue_invoices
    r1 = generate_monthly_invoices()
    r2 = mark_overdue_invoices()
    return Response({'generated': r1, 'overdue': r2})


urlpatterns = router.urls + [
    path('trigger-invoices/', trigger_invoices),
]
