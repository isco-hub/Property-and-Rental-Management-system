import hashlib
import hmac
import time
from collections import defaultdict

from django.contrib.auth import authenticate
from django.contrib.auth import get_user_model
from django.db import IntegrityError
from django.conf import settings
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.token_blacklist.models import OutstandingToken, BlacklistedToken
from apps.accounts.models import UserProfile

# ── Rate limiting (in-memory, per IP) ────────────────────────────────────────
_login_attempts: dict = defaultdict(list)
MAX_ATTEMPTS = 5
WINDOW_SECONDS = 300  # 5 minutes


def _is_rate_limited(ip: str) -> bool:
    now = time.time()
    attempts = [t for t in _login_attempts[ip] if now - t < WINDOW_SECONDS]
    _login_attempts[ip] = attempts
    if len(attempts) >= MAX_ATTEMPTS:
        return True
    _login_attempts[ip].append(now)
    return False


def _get_client_ip(request) -> str:
    x_forwarded = request.META.get('HTTP_X_FORWARDED_FOR')
    return x_forwarded.split(',')[0] if x_forwarded else request.META.get('REMOTE_ADDR', '')


# ── Token helper ──────────────────────────────────────────────────────────────
User = get_user_model()


def _token_response(user) -> dict:
    refresh = RefreshToken.for_user(user)
    refresh['role'] = user.role
    return {
        'success': True,
        'message': 'Authentication successful',
        'user': {
            'id': str(user.id),
            'email': user.email,
            'first_name': user.first_name,
            'last_name': user.last_name,
            'full_name': f'{user.first_name} {user.last_name}'.strip(),
            'phone': user.phone,
            'role': user.role,
            'is_phone_verified': user.is_phone_verified,
            'is_email_verified': user.is_email_verified,
            'date_joined': user.date_joined.isoformat(),
        },
        'tokens': {
            'access': str(refresh.access_token),
            'refresh': str(refresh),
        },
    }


# ── Login ─────────────────────────────────────────────────────────────────────
@api_view(['POST'])
@permission_classes([AllowAny])
def login_view(request):
    ip = _get_client_ip(request)
    if _is_rate_limited(ip):
        return Response(
            {'error': 'Too many login attempts. Try again in 5 minutes.'},
            status=status.HTTP_429_TOO_MANY_REQUESTS
        )

    email = request.data.get('email', '').strip()
    password = request.data.get('password', '')

    if not email or not password:
        return Response({'error': 'Email and password are required'}, status=status.HTTP_400_BAD_REQUEST)

    try:
        user_obj = User.objects.get(email=email)
        user = authenticate(username=user_obj.username, password=password)
    except User.DoesNotExist:
        user = None

    if not user:
        return Response({'error': 'Invalid credentials'}, status=status.HTTP_401_UNAUTHORIZED)

    if not user.is_active:
        return Response({'error': 'Account is disabled'}, status=status.HTTP_403_FORBIDDEN)

    # Blacklist all previous outstanding tokens for this user (single session)
    for token in OutstandingToken.objects.filter(user=user):
        BlacklistedToken.objects.get_or_create(token=token)

    return Response(_token_response(user))


# ── Register ──────────────────────────────────────────────────────────────────
@api_view(['POST'])
@permission_classes([AllowAny])
def register_view(request):
    email = request.data.get('email', '').strip()
    password = request.data.get('password', '')
    first_name = request.data.get('first_name', '')
    last_name = request.data.get('last_name', '')
    role = request.data.get('role', 'tenant')  # tenant | landlord | admin
    phone = request.data.get('phone', '').strip()

    if not email or not password:
        return Response({'error': 'Email and password are required'}, status=status.HTTP_400_BAD_REQUEST)

    if len(password) < 8:
        return Response({'error': 'Password must be at least 8 characters'}, status=status.HTTP_400_BAD_REQUEST)

    if role not in ('tenant', 'landlord', 'admin'):
        role = 'tenant'

    # Normalise phone: accept 07XXXXXXXX → +25607XXXXXXXX, or use placeholder
    if phone and not phone.startswith('+'):
        phone = '+256' + phone.lstrip('0')
    if not phone:
        # Generate a unique placeholder so the unique constraint doesn't block
        import uuid as _uuid
        phone = f'+2560{str(_uuid.uuid4().int)[:8]}'

    try:
        user = User.objects.create_user(
            username=email,
            email=email,
            password=password,
            first_name=first_name,
            last_name=last_name,
            role=role,
            phone=phone,
        )
        UserProfile.objects.create(user=user)

        return Response(_token_response(user), status=status.HTTP_201_CREATED)

    except IntegrityError:
        return Response({'error': 'User with this email already exists'}, status=status.HTTP_400_BAD_REQUEST)


# ── Webhook verification ──────────────────────────────────────────────────────
@api_view(['POST'])
@permission_classes([AllowAny])
def webhook_verify(request):
    """Verify MTN/Airtel payment webhook using HMAC-SHA256 signature."""
    signature = request.headers.get('X-Webhook-Signature', '')
    secret = getattr(settings, 'WEBHOOK_SECRET', '')

    if not secret:
        return Response({'error': 'Webhook secret not configured'}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

    body = request.body
    expected = hmac.new(secret.encode(), body, hashlib.sha256).hexdigest()  # noqa

    if not hmac.compare_digest(expected, signature):
        return Response({'error': 'Invalid webhook signature'}, status=status.HTTP_401_UNAUTHORIZED)

    # Process verified webhook payload
    event = request.data.get('event')
    reference_id = request.data.get('reference_id')

    return Response({'status': 'received', 'event': event, 'reference_id': reference_id})


# ── Profile (GET + PATCH) ─────────────────────────────────────────────────────
@api_view(['GET', 'PATCH'])
@permission_classes([IsAuthenticated])
def me_view(request):
    user = request.user
    if request.method == 'PATCH':
        allowed = ('first_name', 'last_name', 'phone')
        for field in allowed:
            if field in request.data:
                setattr(user, field, request.data[field])
        user.save(update_fields=[f for f in allowed if f in request.data])
    return Response({
        'success': True,
        'message': 'Profile updated' if request.method == 'PATCH' else 'Profile retrieved',
        'data': {
            'id': str(user.id),
            'email': user.email,
            'first_name': user.first_name,
            'last_name': user.last_name,
            'full_name': f'{user.first_name} {user.last_name}'.strip(),
            'phone': user.phone,
            'role': user.role,
            'is_phone_verified': user.is_phone_verified,
            'is_email_verified': user.is_email_verified,
            'date_joined': user.date_joined.isoformat(),
        }
    })


# ── Import here to avoid circular import ─────────────────────────────────────
