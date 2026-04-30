from rest_framework import serializers
from .models import Property, Unit

class UnitSerializer(serializers.ModelSerializer):
    class Meta:
        model = Unit
        fields = '__all__'
        read_only_fields = ['created_at']

class PropertySerializer(serializers.ModelSerializer):
    units = UnitSerializer(many=True, read_only=True)
    occupied_units = serializers.SerializerMethodField()
    vacant_units = serializers.SerializerMethodField()

    class Meta:
        model = Property
        fields = '__all__'
        read_only_fields = ['owner', 'created_at', 'updated_at']

    def get_occupied_units(self, obj):
        return obj.units.filter(is_occupied=True).count()

    def get_vacant_units(self, obj):
        return obj.units.filter(is_occupied=False).count()

    def create(self, validated_data):
        validated_data['owner'] = self.context['request'].user
        return super().create(validated_data)