import hashlib
import hmac
import json
import logging

from django.conf import settings
from django.utils import timezone
from django.views.decorators.csrf import csrf_exempt
from rest_framework import status, viewsets
from rest_framework.decorators import api_view, permission_classes
from django.core.exceptions import ImproperlyConfigured
from rest_framework.exceptions import PermissionDenied
from rest_framework.permissions import IsAuthenticated, AllowAny
from rest_framework.response import Response
from apps.billing.models import Invoice
from apps.tenants.models import Lease
from .models import Payment
from .serializers import PaymentSerializer
from services.mtn_momo.mtn_momo_service import MTNMoMoService
from services.airtel_money.airtel_money_service import AirtelMoneyService

logger = logging.getLogger(__name__)


class PaymentViewSet(viewsets.ModelViewSet):
    serializer_class = PaymentSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return Payment.objects.all().order_by('-paid_at')
        if user.role == 'tenant':
            return Payment.objects.filter(lease__tenant__user=user).order_by('-paid_at')
        return Payment.objects.filter(lease__unit__property__owner=user).order_by('-paid_at')

    def initial(self, request, *args, **kwargs):
        super().initial(request, *args, **kwargs)
        if request.user.role == 'tenant' and self.action in {'update', 'partial_update', 'destroy', 'create'}:
            raise PermissionDenied()


def _record_payment(invoice_id, amount, method, reference_id):
    """Create a pending Payment record linked to an invoice."""
    try:
        invoice = Invoice.objects.get(id=invoice_id)
        Payment.objects.create(
            invoice=invoice,
            lease=invoice.lease,
            amount=amount,
            method=method,
            reference=reference_id,
        )
        invoice.status = 'paid'
        invoice.save(update_fields=['status'])
    except Invoice.DoesNotExist:
        pass


def _mark_payment_confirmed(reference_id):
    """Mark payment successful and its invoice paid."""
    payment = Payment.objects.filter(reference=reference_id).first()
    if not payment:
        return
    payment.status = 'successful'
    payment.paid_at = timezone.now()
    payment.save(update_fields=['status', 'paid_at'])
    if payment.invoice:
        payment.invoice.status = 'paid'
        payment.invoice.save(update_fields=['status'])


def _mark_payment_failed(reference_id):
    payment = Payment.objects.filter(reference=reference_id).first()
    if payment:
        payment.status = 'failed'
        payment.save(update_fields=['status'])


def _initiate(request, method_key):
    """Shared logic for MTN and Airtel initiation."""
    phone_number = request.data.get('phone_number', '').strip()
    amount       = request.data.get('amount')
    invoice_id   = request.data.get('invoice_id')
    lease_id     = request.data.get('lease_id')

    if not phone_number or not amount:
        return Response({'error': 'phone_number and amount are required'},
                        status=status.HTTP_400_BAD_REQUEST)

    # Normalise phone to international format
    if not phone_number.startswith('+'):
        phone_number = '+256' + phone_number.lstrip('0')

    if method_key == 'mtn_momo':
        result = MTNMoMoService().request_to_pay(phone_number, amount)
    else:
        result = AirtelMoneyService().request_payment(phone_number, amount)

    if not result['success']:
        return Response({'error': 'Payment request failed',
                         'details': result.get('error', '')},
                        status=status.HTTP_400_BAD_REQUEST)

    ref = result['reference_id']

    # If invoice_id provided, record immediately (will be confirmed by webhook)
    if invoice_id:
        _record_payment(invoice_id, amount, method_key, ref)
    elif lease_id:
        # No invoice yet — create a bare payment against the lease
        try:
            lease = Lease.objects.get(id=lease_id)
            Payment.objects.create(
                lease=lease,
                amount=amount,
                method=method_key,
                reference=ref,
            )
        except Lease.DoesNotExist:
            pass

    return Response({
        'message': 'Payment prompt sent. Approve on your phone.',
        'reference_id': ref,
        'status': 'pending',
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def mtn_momo_payment(request):
    return _initiate(request, 'mtn_momo')


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def mtn_momo_status(request, reference_id):
    data = MTNMoMoService().check_payment_status(reference_id)
    if not data:
        return Response({'error': 'Could not retrieve payment status'},
                        status=status.HTTP_400_BAD_REQUEST)
    if data.get('status') == 'SUCCESSFUL':
        _mark_payment_confirmed(reference_id)
    return Response({'reference_id': reference_id, 'status': data.get('status', 'PENDING').upper()})


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def airtel_money_payment(request):
    return _initiate(request, 'airtel_money')


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def airtel_money_status(request, reference_id):
    data = AirtelMoneyService().check_payment_status(reference_id)
    if not data:
        return Response({'error': 'Could not retrieve payment status'},
                        status=status.HTTP_400_BAD_REQUEST)
    txn_status = data.get('data', {}).get('transaction', {}).get('status', '')
    if txn_status == 'TS':
        _mark_payment_confirmed(reference_id)
    mapped = 'SUCCESSFUL' if txn_status == 'TS' else 'FAILED' if txn_status == 'TF' else 'PENDING'
    return Response({'reference_id': reference_id, 'status': mapped})


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def payment_status(request, reference_id):
    """Unified status endpoint — detects provider from reference and polls."""
    payment = Payment.objects.filter(reference=reference_id).first()
    if not payment:
        return Response({'error': 'Payment not found'}, status=status.HTTP_404_NOT_FOUND)

    if payment.method == 'mtn_momo':
        return mtn_momo_status(request._request, reference_id)
    if payment.method == 'airtel_money':
        return airtel_money_status(request._request, reference_id)
    return Response({'reference_id': reference_id, 'status': 'SUCCESSFUL'})


# ── Webhook receivers ────────────────────────────────────────────────────────

def _verify_mtn_signature(request):
    """MTN sends X-Callback-Signature: HMAC-SHA256 of the raw body."""
    secret = getattr(settings, 'MTN_WEBHOOK_SECRET', getattr(settings, 'WEBHOOK_SECRET', ''))
    if not secret:
        raise ImproperlyConfigured("MTN_WEBHOOK_SECRET is not set. Webhook verification cannot proceed.")
    sig = request.headers.get('X-Callback-Signature', '')
    expected = hmac.new(secret.encode(), request.body, hashlib.sha256).hexdigest()
    return hmac.compare_digest(sig, expected)


def _verify_airtel_signature(request):
    """Airtel sends X-Signature: HMAC-SHA256 of the raw body."""
    secret = getattr(settings, 'AIRTEL_WEBHOOK_SECRET', getattr(settings, 'WEBHOOK_SECRET', ''))
    if not secret:
        raise ImproperlyConfigured("AIRTEL_WEBHOOK_SECRET is not set. Webhook verification cannot proceed.")
    sig = request.headers.get('X-Signature', '')
    expected = hmac.new(secret.encode(), request.body, hashlib.sha256).hexdigest()
    return hmac.compare_digest(sig, expected)


@csrf_exempt
@api_view(['POST'])
@permission_classes([AllowAny])
def mtn_momo_webhook(request):
    """
    MTN MoMo callback — called by MTN when a requesttopay transaction settles.
    Expected payload:
      { "referenceId": "<uuid>", "status": "SUCCESSFUL" | "FAILED" }
    """
    try:
        if not _verify_mtn_signature(request):
            logger.warning("MTN webhook: invalid signature")
            return Response(status=status.HTTP_401_UNAUTHORIZED)
    except ImproperlyConfigured as e:
        logger.error("MTN webhook misconfiguration: %s", e)
        return Response(status=status.HTTP_500_INTERNAL_SERVER_ERROR)

    try:
        body = json.loads(request.body)
    except (ValueError, KeyError):
        return Response(status=status.HTTP_400_BAD_REQUEST)

    reference_id = body.get('referenceId') or body.get('externalId', '')
    txn_status   = body.get('status', '').upper()

    logger.info("MTN webhook received: ref=%s status=%s", reference_id, txn_status)

    if txn_status == 'SUCCESSFUL':
        _mark_payment_confirmed(reference_id)
    elif txn_status == 'FAILED':
        _mark_payment_failed(reference_id)

    return Response(status=status.HTTP_200_OK)


@csrf_exempt
@api_view(['POST'])
@permission_classes([AllowAny])
def airtel_money_webhook(request):
    """
    Airtel Money callback — called by Airtel when a payment transaction settles.
    Expected payload:
      { "transaction": { "id": "<ref>", "status": "TS" | "TF" } }
    """
    try:
        if not _verify_airtel_signature(request):
            logger.warning("Airtel webhook: invalid signature")
            return Response(status=status.HTTP_401_UNAUTHORIZED)
    except ImproperlyConfigured as e:
        logger.error("Airtel webhook misconfiguration: %s", e)
        return Response(status=status.HTTP_500_INTERNAL_SERVER_ERROR)

    try:
        body = json.loads(request.body)
    except (ValueError, KeyError):
        return Response(status=status.HTTP_400_BAD_REQUEST)

    txn          = body.get('transaction', {})
    reference_id = txn.get('id', '')
    txn_status   = txn.get('status', '')

    logger.info("Airtel webhook received: ref=%s status=%s", reference_id, txn_status)

    if txn_status == 'TS':
        _mark_payment_confirmed(reference_id)
    elif txn_status == 'TF':
        _mark_payment_failed(reference_id)

    return Response(status=status.HTTP_200_OK)
