from rest_framework import serializers
from .models import Invoice
from apps.payments.serializers import PaymentSerializer


class InvoiceSerializer(serializers.ModelSerializer):
    payments = PaymentSerializer(many=True, read_only=True)
    tenant_name = serializers.SerializerMethodField()
    unit_name = serializers.SerializerMethodField()

    class Meta:
        model = Invoice
        fields = '__all__'

    def get_tenant_name(self, obj):
        u = obj.lease.tenant.user
        return f"{u.first_name} {u.last_name}"

    def get_unit_name(self, obj):
        return obj.lease.unit.unit_number
