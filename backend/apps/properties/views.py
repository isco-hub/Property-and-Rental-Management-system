from rest_framework import viewsets
from rest_framework.permissions import IsAuthenticated
from rest_framework.exceptions import PermissionDenied
from django.db import transaction
from .models import Property, Unit
from .serializers import PropertySerializer, UnitSerializer
from apps.accounts.subscription import get_plan_limits

class PropertyViewSet(viewsets.ModelViewSet):
    serializer_class = PropertySerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Property.objects.all()
        return Property.objects.filter(owner=user)

    def perform_create(self, serializer):
        user = self.request.user
        max_properties, _ = get_plan_limits(user)
        if max_properties != -1 and Property.objects.filter(owner=user).count() >= max_properties:
            raise PermissionDenied(
                f"Your plan allows a maximum of {max_properties} propert"
                f"{'y' if max_properties == 1 else 'ies'}. Upgrade to add more."
            )
        serializer.save(owner=user)

    def perform_destroy(self, instance):
        with transaction.atomic():
            for unit in instance.units.all():
                # Delete maintenance requests on this unit
                unit.maintenance_requests.all().delete()
                # Delete invoices and payments on each lease
                for lease in unit.leases.all():
                    lease.invoices.all().delete()
                    lease.payments.all().delete()
                unit.leases.all().delete()
            instance.units.all().delete()
            instance.delete()

    def perform_update(self, serializer):
        serializer.save()

class UnitViewSet(viewsets.ModelViewSet):
    serializer_class = UnitSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Unit.objects.all()
        return Unit.objects.filter(property__owner=user)

    def perform_create(self, serializer):
        prop = serializer.validated_data.get('property')
        user = self.request.user
        if prop.owner != user and user.role != 'admin':
            raise PermissionDenied("You do not own this property.")
        _, max_units = get_plan_limits(user)
        if max_units != -1 and Unit.objects.filter(property__owner=user).count() >= max_units:
            raise PermissionDenied(
                f"Your plan allows a maximum of {max_units} unit"
                f"{'s' if max_units != 1 else ''}. Upgrade to add more."
            )
        serializer.save()