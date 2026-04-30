from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from django.utils import timezone
from django.db.models import Sum, Count
from apps.billing.models import Invoice
from apps.payments.models import Payment
from apps.properties.models import Property, Unit
from apps.tenants.models import Tenant, Lease


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def dashboard_stats(request):
    user = request.user
    now = timezone.now()

    if user.role == 'admin':
        properties = Property.objects.all()
        units = Unit.objects.all()
        tenants = Tenant.objects.all()
        payments = Payment.objects.all()
        invoices = Invoice.objects.all()
    elif user.role == 'landlord':
        properties = Property.objects.filter(owner=user)
        units = Unit.objects.filter(property__owner=user)
        tenants = Tenant.objects.filter(leases__unit__property__owner=user).distinct()
        payments = Payment.objects.filter(lease__unit__property__owner=user)
        invoices = Invoice.objects.filter(lease__unit__property__owner=user)
    else:
        lease = Lease.objects.filter(tenant__user=user, is_active=True).first()
        return Response({
            'lease': {
                'unit': lease.unit.unit_number if lease else None,
                'property': lease.unit.property.name if lease else None,
                'monthly_rent': str(lease.monthly_rent) if lease else '0',
                'end_date': lease.end_date.isoformat() if lease else None,
            },
            'balance': _tenant_balance(user),
        })

    total_collected = payments.filter(
        paid_at__month=now.month, paid_at__year=now.year
    ).aggregate(total=Sum('amount'))['total'] or 0

    total_collected_all = payments.aggregate(total=Sum('amount'))['total'] or 0

    overdue_invoices = invoices.filter(status='overdue').count()
    pending_invoices = invoices.filter(status='pending').count()

    monthly = []
    for i in range(5, -1, -1):
        month = now.month - i
        year = now.year
        if month <= 0:
            month += 12
            year -= 1
        amt = payments.filter(paid_at__month=month, paid_at__year=year).aggregate(
            total=Sum('amount'))['total'] or 0
        monthly.append({
            'month': timezone.datetime(year, month, 1).strftime('%b %Y'),
            'amount': int(amt),
        })

    return Response({
        'total_properties': properties.count(),
        'total_units': units.count(),
        'occupied_units': units.filter(is_occupied=True).count(),
        'vacant_units': units.filter(is_occupied=False).count(),
        'total_tenants': tenants.count(),
        'collected_this_month': int(total_collected),
        'total_collected': int(total_collected_all),
        'overdue_invoices': overdue_invoices,
        'pending_invoices': pending_invoices,
        'monthly_collections': monthly,
    })


def _tenant_balance(user):
    now = timezone.now()
    lease = Lease.objects.filter(tenant__user=user, is_active=True).first()
    if not lease:
        return 0
    paid = Payment.objects.filter(
        lease=lease, paid_at__month=now.month, paid_at__year=now.year
    ).aggregate(total=Sum('amount'))['total'] or 0
    balance = lease.monthly_rent - paid
    return int(balance) if balance > 0 else 0
