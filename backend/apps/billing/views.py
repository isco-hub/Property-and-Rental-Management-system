from rest_framework import viewsets
from rest_framework.exceptions import PermissionDenied
from rest_framework.permissions import IsAuthenticated
from .models import Invoice
from .serializers import InvoiceSerializer

_TENANT_READONLY = {'update', 'partial_update', 'destroy', 'create'}


class InvoiceViewSet(viewsets.ModelViewSet):
    serializer_class = InvoiceSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Invoice.objects.all().order_by('-created_at')
        if user.role == 'tenant':
            return Invoice.objects.filter(lease__tenant__user=user).order_by('-created_at')
        return Invoice.objects.filter(lease__unit__property__owner=user).order_by('-created_at')

    def initial(self, request, *args, **kwargs):
        super().initial(request, *args, **kwargs)
        if request.user.role == 'tenant' and self.action in _TENANT_READONLY:
            raise PermissionDenied()
