from django.urls import path, include
from rest_framework.routers import SimpleRouter
from .views import TenantViewSet, LeaseViewSet

router = SimpleRouter()
router.register(r'tenants', TenantViewSet, basename='tenant')
router.register(r'leases', LeaseViewSet, basename='lease')

urlpatterns = router.urls
