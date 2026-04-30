from rest_framework import serializers
from .models import Tenant, Lease

class TenantSerializer(serializers.ModelSerializer):
    email = serializers.EmailField(source='user.email', read_only=True)
    first_name = serializers.CharField(source='user.first_name', read_only=True)
    last_name = serializers.CharField(source='user.last_name', read_only=True)
    phone_number = serializers.CharField(source='user.phone', read_only=True)
    full_name = serializers.SerializerMethodField()

    class Meta:
        model = Tenant
        fields = ['id', 'full_name', 'first_name', 'last_name', 'email',
                  'phone_number', 'national_id', 'emergency_contact', 'created_at']

    def get_full_name(self, obj):
        return f"{obj.user.first_name} {obj.user.last_name}"

class LeaseSerializer(serializers.ModelSerializer):
    tenant_name = serializers.SerializerMethodField()
    tenant_phone = serializers.CharField(source='tenant.user.phone', read_only=True)
    unit_number = serializers.CharField(source='unit.unit_number', read_only=True)
    property_name = serializers.CharField(source='unit.property.name', read_only=True)
    rent_amount = serializers.DecimalField(source='unit.rent_amount', max_digits=10, decimal_places=2, read_only=True)

    class Meta:
        model = Lease
        fields = '__all__'

    def get_tenant_name(self, obj):
        return f"{obj.tenant.user.first_name} {obj.tenant.user.last_name}"
