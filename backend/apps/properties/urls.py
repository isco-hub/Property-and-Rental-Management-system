from django.urls import path, include
from rest_framework.routers import SimpleRouter
from .views import PropertyViewSet, UnitViewSet

router = SimpleRouter()
router.register(r'properties', PropertyViewSet, basename='property')
router.register(r'units', UnitViewSet, basename='unit')

urlpatterns = router.urls