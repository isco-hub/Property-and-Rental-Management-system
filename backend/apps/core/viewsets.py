from rest_framework import viewsets, permissions
from rest_framework.decorators import action
from django.db import models
from .utils import APIResponse

class BaseViewSet(viewsets.ModelViewSet):
    """Base viewset with common functionality"""
    permission_classes = [permissions.IsAuthenticated]
    
    def perform_create(self, serializer):
        """Set created_by field when creating objects"""
        serializer.save(created_by=self.request.user)
    
    def perform_update(self, serializer):
        """Set updated_by field when updating objects"""
        serializer.save(updated_by=self.request.user)
    
    @action(detail=True, methods=['post'])
    def soft_delete(self, request, pk=None):
        """Soft delete an object"""
        obj = self.get_object()
        if hasattr(obj, 'delete'):
            obj.deleted_by = request.user
            obj.delete()
            return APIResponse.success(message="Deleted successfully")
        return APIResponse.error("Object cannot be deleted")
    
    @action(detail=True, methods=['post'])
    def restore(self, request, pk=None):
        """Restore a soft-deleted object"""
        obj = self.get_object()
        if hasattr(obj, 'is_deleted'):
            obj.is_deleted = False
            obj.deleted_at = None
            obj.deleted_by = None
            obj.save()
            return APIResponse.success(message="Restored successfully")
        return APIResponse.error("Object cannot be restored")