from rest_framework import serializers
from django.utils import timezone
from .models import Payment


class PaymentSerializer(serializers.ModelSerializer):
    paid_at = serializers.DateTimeField(default=timezone.now)
    lease_detail = serializers.SerializerMethodField()

    class Meta:
        model = Payment
        fields = '__all__'

    def get_lease_detail(self, obj):
        u = obj.lease.tenant.user
        return {
            'tenant_name': f"{u.first_name} {u.last_name}".strip(),
            'unit_number': obj.lease.unit.unit_number,
            'property_name': obj.lease.unit.property.name,
        }
