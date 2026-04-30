from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static
from apps.auth_views import login_view, register_view, me_view, webhook_verify

urlpatterns = [
    path('admin/', admin.site.urls),

    # Auth — rate-limited login/register + me
    path('api/auth/login/', login_view, name='login'),
    path('api/auth/register/', register_view, name='register'),
    path('api/auth/me/', me_view, name='me'),
    path('api/auth/webhook/', webhook_verify, name='webhook_verify'),

    # Remaining accounts endpoints (token refresh, verify, profile, subscriptions)
    path('api/auth/', include('apps.accounts.urls')),

    path('api/properties/', include('apps.properties.urls')),
    path('api/tenants/', include('apps.tenants.urls')),
    path('api/billing/', include('apps.billing.urls')),
    path('api/payments/', include('apps.payments.urls')),
    path('api/analytics/', include('apps.analytics.urls')),
    path('api/notifications/', include('apps.notifications.urls')),
    path('api/maintenance/', include('apps.maintenance.urls')),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)