import uuid
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from django.contrib.auth import get_user_model
from django.core.exceptions import ValidationError
from django.db import transaction
from .models import Tenant, Lease
from .serializers import TenantSerializer, LeaseSerializer
from apps.properties.models import Unit

User = get_user_model()


class TenantViewSet(viewsets.ModelViewSet):
    serializer_class = TenantSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Tenant.objects.all()
        return Tenant.objects.filter(leases__unit__property__owner=user).distinct()

    def perform_destroy(self, instance):
        with transaction.atomic():
            for lease in instance.leases.select_related('unit').all():
                lease.invoices.all().delete()
                lease.payments.all().delete()
                lease.unit.is_occupied = False
                lease.unit.save(update_fields=['is_occupied'])
            instance.leases.all().delete()
            instance.delete()

    @action(detail=False, methods=['post'])
    def assign(self, request):
        """Create user + tenant + lease + mark unit occupied in one call."""
        data = request.data
        unit_id   = data.get('unit_id')
        full_name = data.get('full_name', '').strip()
        phone     = data.get('phone', '').strip()
        email     = data.get('email', '').strip()
        national_id    = data.get('national_id', '')
        emergency_contact = data.get('emergency_contact', phone)
        start_date = data.get('start_date')
        end_date   = data.get('end_date')
        monthly_rent = data.get('monthly_rent')
        deposit_amount = data.get('deposit_amount', monthly_rent)

        if not all([unit_id, full_name, phone, start_date, end_date]):
            return Response({'error': 'unit_id, full_name, phone, start_date, end_date are required'},
                            status=status.HTTP_400_BAD_REQUEST)

        try:
            unit = Unit.objects.get(id=unit_id)
        except Unit.DoesNotExist:
            return Response({'error': 'Unit not found'}, status=status.HTTP_404_NOT_FOUND)

        if unit.is_occupied:
            return Response({'error': 'Unit is already occupied'}, status=status.HTTP_400_BAD_REQUEST)

        # Normalise phone
        if phone and not phone.startswith('+'):
            phone = '+256' + phone.lstrip('0')

        # Split full name
        parts = full_name.split(' ', 1)
        first_name = parts[0]
        last_name  = parts[1] if len(parts) > 1 else ''

        # Use provided email or generate placeholder unique to this phone
        if not email:
            email = f"tenant_{phone.lstrip('+').replace(' ', '')}@nyumbahub.local"

        try:
            with transaction.atomic():
                # Reuse existing user if phone or email already registered
                user_obj = User.objects.filter(phone=phone).first()
                if user_obj is None and email and not email.endswith('@nyumbahub.local'):
                    user_obj = User.objects.filter(email=email).first()

                if user_obj is None:
                    user_obj = User.objects.create_user(
                        username=email,
                        email=email,
                        password=uuid.uuid4().hex,
                        first_name=first_name,
                        last_name=last_name,
                        role='tenant',
                        phone=phone,
                    )

                # Reuse existing tenant profile or create one
                tenant = Tenant.objects.filter(user=user_obj).first()
                if tenant is None:
                    tenant = Tenant.objects.create(
                        user=user_obj,
                        national_id=national_id or uuid.uuid4().hex[:10],
                        emergency_contact=emergency_contact,
                    )

                # Create lease
                rent = monthly_rent or unit.rent_amount
                lease = Lease(
                    tenant=tenant,
                    unit=unit,
                    start_date=start_date,
                    end_date=end_date,
                    monthly_rent=rent,
                    deposit_amount=deposit_amount or rent,
                    is_active=True,
                )
                lease.full_clean()
                lease.save()

                # Mark unit as occupied
                unit.is_occupied = True
                unit.save(update_fields=['is_occupied'])
        except ValidationError as e:
            return Response({'error': list(e.messages)}, status=status.HTTP_400_BAD_REQUEST)

        return Response({
            'tenant_id': tenant.id,
            'lease_id': lease.id,
            'message': f'{full_name} assigned to {unit.unit_number} successfully',
        }, status=status.HTTP_201_CREATED)


class LeaseViewSet(viewsets.ModelViewSet):
    serializer_class = LeaseSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Lease.objects.all()
        return Lease.objects.filter(unit__property__owner=user)
