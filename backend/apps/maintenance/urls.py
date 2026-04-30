from django.urls import path, include
from rest_framework.routers import SimpleRouter
from .views import MaintenanceViewSet

router = SimpleRouter()
router.register(r'requests', MaintenanceViewSet, basename='maintenance')

urlpatterns = router.urls
