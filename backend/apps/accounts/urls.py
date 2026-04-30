from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView
from . import views

app_name = 'accounts'

urlpatterns = [
    # login/register/me handled by apps.auth_views (rate-limited)
    path('logout/', views.LogoutView.as_view(), name='logout'),
    path('token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),

    # Verification
    path('verify/phone/', views.VerifyPhoneView.as_view(), name='verify_phone'),
    path('verify/email/', views.VerifyEmailView.as_view(), name='verify_email'),
    path('resend-verification/', views.ResendVerificationView.as_view(), name='resend_verification'),

    # Password reset
    path('password-reset/', views.PasswordResetRequestView.as_view(), name='password_reset_request'),
    path('password-reset/confirm/', views.PasswordResetConfirmView.as_view(), name='password_reset_confirm'),

    # Profile
    path('profile/', views.ProfileView.as_view(), name='profile'),

    # Subscriptions
    path('plans/', views.list_plans, name='list_plans'),
    path('subscription/', views.current_plan, name='current_plan'),
    path('subscription/upgrade/', views.upgrade_plan, name='upgrade_plan'),
]
