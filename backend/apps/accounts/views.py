from rest_framework import status, generics, permissions
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAuthenticated, AllowAny
from rest_framework.response import Response
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.views import TokenObtainPairView
from django.contrib.auth import get_user_model
from django.utils import timezone
from django.core.mail import send_mail
from django.conf import settings
from datetime import timedelta
import secrets
import uuid
from services.sms.sms_service import sms_service

from .models import User, UserProfile, PhoneVerification, EmailVerification
from .serializers import (
    UserRegistrationSerializer, UserLoginSerializer, UserProfileSerializer,
    PhoneVerificationSerializer, EmailVerificationSerializer,
    PasswordResetRequestSerializer, PasswordResetSerializer
)
from apps.core.utils import APIResponse
from .subscription import SubscriptionPlan, Subscription
from .throttles import RegisterThrottle, LoginThrottle, OTPThrottle, ResendVerificationThrottle

User = get_user_model()

class RegisterView(generics.CreateAPIView):
    """User registration endpoint"""
    queryset = User.objects.all()
    serializer_class = UserRegistrationSerializer
    permission_classes = [AllowAny]
    throttle_classes = [RegisterThrottle]
    
    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        if serializer.is_valid():
            user = serializer.save()
            
            # Generate JWT tokens
            refresh = RefreshToken.for_user(user)
            
            # Send verification codes
            self._send_phone_verification(user)
            self._send_email_verification(user)
            
            return APIResponse.created({
                'user': UserProfileSerializer(user).data,
                'tokens': {
                    'refresh': str(refresh),
                    'access': str(refresh.access_token),
                },
                'message': 'Registration successful. Please verify your phone and email.'
            })
        return APIResponse.error('Registration failed', serializer.errors)
    
    def _send_phone_verification(self, user):
        code = str(secrets.randbelow(900000) + 100000)
        PhoneVerification.objects.create(
            user=user,
            code=code,
            expires_at=timezone.now() + timedelta(minutes=10)
        )
        sms_service.send(user.phone, f'Your NyumbaHub verification code is {code}. It expires in 10 minutes.')

    def _send_email_verification(self, user):
        token = uuid.uuid4()
        EmailVerification.objects.create(
            user=user,
            token=token,
            expires_at=timezone.now() + timedelta(hours=24)
        )
        verify_url = f"{getattr(settings, 'FRONTEND_URL', 'http://localhost:3000')}/verify-email?token={token}"
        send_mail(
            subject='NyumbaHub - Verify your email',
            message=f'Click the link to verify your email: {verify_url}\n\nThis link expires in 24 hours.',
            from_email=settings.DEFAULT_FROM_EMAIL,
            recipient_list=[user.email],
            fail_silently=True,
        )

class LoginView(TokenObtainPairView):
    """Enhanced login view with user data"""
    permission_classes = [AllowAny]
    throttle_classes = [LoginThrottle]
    
    def post(self, request, *args, **kwargs):
        serializer = UserLoginSerializer(data=request.data)
        if serializer.is_valid():
            user = serializer.validated_data['user']
            refresh = RefreshToken.for_user(user)
            
            return APIResponse.success({
                'user': UserProfileSerializer(user).data,
                'tokens': {
                    'refresh': str(refresh),
                    'access': str(refresh.access_token),
                }
            }, 'Login successful')
        return APIResponse.error('Login failed', serializer.errors)

class LogoutView(generics.GenericAPIView):
    """Logout view - blacklist refresh token"""
    permission_classes = [IsAuthenticated]
    
    def post(self, request):
        try:
            refresh_token = request.data.get('refresh_token')
            if refresh_token:
                token = RefreshToken(refresh_token)
                token.blacklist()
            return APIResponse.success(message='Logged out successfully')
        except Exception as e:
            return APIResponse.error('Logout failed')

class VerifyPhoneView(generics.GenericAPIView):
    """Phone verification endpoint"""
    permission_classes = [IsAuthenticated]
    serializer_class = PhoneVerificationSerializer
    throttle_classes = [OTPThrottle]
    
    def post(self, request):
        serializer = self.get_serializer(data=request.data)
        if serializer.is_valid():
            code = serializer.validated_data['code']
            
            verification = PhoneVerification.objects.filter(
                user=request.user,
                code=code,
                is_used=False,
                expires_at__gt=timezone.now()
            ).first()
            
            if verification:
                verification.is_used = True
                verification.save()
                
                request.user.is_phone_verified = True
                request.user.save()
                
                return APIResponse.success(message='Phone verified successfully')
            return APIResponse.error('Invalid or expired verification code')
        return APIResponse.error('Invalid data', serializer.errors)

class VerifyEmailView(generics.GenericAPIView):
    """Email verification endpoint"""
    permission_classes = [AllowAny]
    serializer_class = EmailVerificationSerializer
    
    def post(self, request):
        serializer = self.get_serializer(data=request.data)
        if serializer.is_valid():
            token = serializer.validated_data['token']
            
            verification = EmailVerification.objects.filter(
                token=token,
                is_used=False,
                expires_at__gt=timezone.now()
            ).first()
            
            if verification:
                verification.is_used = True
                verification.save()
                
                verification.user.is_email_verified = True
                verification.user.save()
                
                return APIResponse.success(message='Email verified successfully')
            return APIResponse.error('Invalid or expired verification token')
        return APIResponse.error('Invalid data', serializer.errors)

class PasswordResetRequestView(generics.GenericAPIView):
    permission_classes = [AllowAny]
    serializer_class = PasswordResetRequestSerializer

    def post(self, request):
        serializer = self.get_serializer(data=request.data)
        if serializer.is_valid():
            email = serializer.validated_data['email']
            try:
                user = User.objects.get(email=email)
                token = uuid.uuid4()
                EmailVerification.objects.create(
                    user=user,
                    token=token,
                    expires_at=timezone.now() + timedelta(hours=1)
                )
                reset_url = f"{getattr(settings, 'FRONTEND_URL', 'http://localhost:3000')}/reset-password?token={token}"
                send_mail(
                    subject='NyumbaHub — Password Reset',
                    message=f'Click the link to reset your password: {reset_url}\n\nThis link expires in 1 hour.',
                    from_email=settings.DEFAULT_FROM_EMAIL,
                    recipient_list=[email],
                    fail_silently=True,
                )
            except User.DoesNotExist:
                pass  # don't reveal whether email exists
            return APIResponse.success(message='If that email exists, a reset link has been sent.')
        return APIResponse.error('Invalid data', serializer.errors)


class PasswordResetConfirmView(generics.GenericAPIView):
    permission_classes = [AllowAny]
    serializer_class = PasswordResetSerializer

    def post(self, request):
        serializer = self.get_serializer(data=request.data)
        if serializer.is_valid():
            token = serializer.validated_data['token']
            verification = EmailVerification.objects.filter(
                token=token, is_used=False, expires_at__gt=timezone.now()
            ).first()
            if not verification:
                return APIResponse.error('Invalid or expired token')
            verification.user.set_password(serializer.validated_data['password'])
            verification.user.save()
            verification.is_used = True
            verification.save()
            return APIResponse.success(message='Password reset successful')
        return APIResponse.error('Invalid data', serializer.errors)


class ProfileView(generics.RetrieveUpdateAPIView):
    serializer_class = UserProfileSerializer
    permission_classes = [IsAuthenticated]

    def get_object(self):
        return self.request.user

class ResendVerificationView(generics.GenericAPIView):
    """Resend verification codes"""
    permission_classes = [IsAuthenticated]
    throttle_classes = [ResendVerificationThrottle]
    
    def post(self, request):
        verification_type = request.data.get('type')  # 'phone' or 'email'
        
        if verification_type == 'phone' and not request.user.is_phone_verified:
            self._send_phone_verification(request.user)
            return APIResponse.success(message='Phone verification code sent')
        elif verification_type == 'email' and not request.user.is_email_verified:
            self._send_email_verification(request.user)
            return APIResponse.success(message='Email verification link sent')
        else:
            return APIResponse.error('Invalid verification type or already verified')
    
    def _send_phone_verification(self, user):
        PhoneVerification.objects.filter(user=user, is_used=False).update(is_used=True)
        code = str(secrets.randbelow(900000) + 100000)
        PhoneVerification.objects.create(
            user=user,
            code=code,
            expires_at=timezone.now() + timedelta(minutes=10)
        )
        sms_service.send(user.phone, f'Your NyumbaHub verification code is {code}. It expires in 10 minutes.')

    def _send_email_verification(self, user):
        EmailVerification.objects.filter(user=user, is_used=False).update(is_used=True)
        token = uuid.uuid4()
        EmailVerification.objects.create(
            user=user,
            token=token,
            expires_at=timezone.now() + timedelta(hours=24)
        )
        verify_url = f"{getattr(settings, 'FRONTEND_URL', 'http://localhost:3000')}/verify-email?token={token}"
        send_mail(
            subject='NyumbaHub - Verify your email',
            message=f'Click the link to verify your email: {verify_url}\n\nThis link expires in 24 hours.',
            from_email=settings.DEFAULT_FROM_EMAIL,
            recipient_list=[user.email],
            fail_silently=True,
        )

# Subscription views (keeping existing functionality)
PLANS = [
    {
        'name': 'free',
        'label': 'Free',
        'price_ugx': 0,
        'max_properties': 1,
        'max_units': 5,
        'transaction_fee_pct': '2.0',
        'features': ['1 property', '5 units', 'PDF receipts', '2% transaction fee'],
    },
    {
        'name': 'pro',
        'label': 'Pro',
        'price_ugx': 50000,
        'max_properties': 10,
        'max_units': 100,
        'transaction_fee_pct': '1.0',
        'features': ['10 properties', '100 units', 'SMS alerts', 'PDF receipts',
                     'Analytics', '1% transaction fee'],
    },
    {
        'name': 'enterprise',
        'label': 'Enterprise',
        'price_ugx': 150000,
        'max_properties': -1,
        'max_units': -1,
        'transaction_fee_pct': '0.5',
        'features': ['Unlimited properties', 'Unlimited units', 'SMS + WhatsApp alerts',
                     'Advanced analytics', 'Priority support', '0.5% transaction fee'],
    },
]

@api_view(['GET'])
@permission_classes([AllowAny])
def list_plans(request):
    return Response(PLANS)

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def current_plan(request):
    sub = Subscription.objects.filter(user=request.user).first()
    if not sub:
        return Response({'plan': 'free', 'status': 'active', 'expires_at': None})
    return Response({
        'plan': sub.plan.name,
        'status': sub.status,
        'is_active': sub.is_active,
        'expires_at': sub.expires_at,
        'auto_renew': sub.auto_renew,
    })

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def upgrade_plan(request):
    plan_name = request.data.get('plan')
    if plan_name not in ('free', 'pro', 'enterprise'):
        return Response({'error': 'Invalid plan'}, status=status.HTTP_400_BAD_REQUEST)

    plan, _ = SubscriptionPlan.objects.get_or_create(
        name=plan_name,
        defaults=next(p for p in PLANS if p['name'] == plan_name)
    )

    sub, created = Subscription.objects.get_or_create(
        user=request.user,
        defaults={'plan': plan, 'expires_at': timezone.now() + timedelta(days=30)}
    )
    if not created:
        sub.plan = plan
        sub.status = 'active'
        sub.expires_at = timezone.now() + timedelta(days=30)
        sub.save()

    return Response({'message': f'Upgraded to {plan_name}', 'plan': plan_name})
