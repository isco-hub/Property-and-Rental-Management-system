from celery import shared_task
from django.utils import timezone
from datetime import timedelta
from apps.tenants.models import Lease
from apps.billing.models import Invoice, Payment
from services.sms.sms_service import sms_service


@shared_task
def generate_monthly_invoices():
    """Runs on 1st of every month — creates invoices for all active leases."""
    today = timezone.now().date()
    period = today.strftime('%b %Y')
    due_date = today.replace(day=28)  # due by 28th of month
    created = 0

    for lease in Lease.objects.filter(is_active=True, end_date__gte=today):
        # Skip if invoice already exists for this period
        exists = Invoice.objects.filter(lease=lease, period=period).exists()
        if not exists:
            Invoice.objects.create(
                lease=lease,
                amount=lease.monthly_rent,
                period=period,
                due_date=due_date,
                status='pending',
            )
            created += 1

    return f"Generated {created} invoices for {period}"


@shared_task
def mark_overdue_invoices():
    """Runs daily — marks unpaid invoices past due date as overdue."""
    today = timezone.now().date()
    updated = Invoice.objects.filter(
        status='pending',
        due_date__lt=today,
    ).update(status='overdue')
    return f"Marked {updated} invoices as overdue"


@shared_task
def send_rent_reminders():
    """Runs on 25th of month — reminds tenants 3 days before due date."""
    today = timezone.now().date()
    period = today.strftime('%b %Y')
    reminders_sent = 0

    pending = Invoice.objects.filter(
        status='pending',
        period=period,
    ).select_related('lease__tenant__user', 'lease__unit')

    for invoice in pending:
        user = invoice.lease.tenant.user
        unit = invoice.lease.unit
        days_left = (invoice.due_date - today).days

        if 0 <= days_left <= 5:
            sms_service.send(
                user.phone,
                f"Dear {user.first_name}, your rent of UGX {invoice.amount} "
                f"for {unit.unit_number} is due in {days_left} day(s). Please pay via NyumbaHub."
            )
            reminders_sent += 1

    return f"Sent {reminders_sent} rent reminders"


@shared_task
def calculate_late_fees():
    """Adds 5% late fee to invoices overdue by more than 7 days."""
    cutoff = timezone.now().date() - timedelta(days=7)
    overdue = Invoice.objects.filter(status='overdue', due_date__lte=cutoff)
    updated = 0

    for invoice in overdue:
        late_fee = invoice.amount * 5 // 100  # 5%
        # Only add if not already added (check via reference field)
        existing = Payment.objects.filter(
            invoice=invoice, reference='late_fee'
        ).exists()
        if not existing and late_fee > 0:
            invoice.amount += late_fee
            invoice.save(update_fields=['amount'])
            updated += 1

    return f"Applied late fees to {updated} invoices"
