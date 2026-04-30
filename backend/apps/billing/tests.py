from django.test import TestCase
from django.utils import timezone
from datetime import date, timedelta
from apps.accounts.models import User
from apps.properties.models import Property, Unit
from apps.tenants.models import Tenant, Lease
from .models import Invoice, Payment


def _setup_lease():
    owner = User.objects.create_user(
        username='billowner', email='billowner@example.com',
        phone='+256700001001', password='Pass123!', role='landlord',
    )
    tenant_user = User.objects.create_user(
        username='billtenant', email='billtenant@example.com',
        phone='+256700001002', password='Pass123!', role='tenant',
    )
    prop = Property.objects.create(
        owner=owner, name='Test Property',
        address='Kampala', property_type='apartment', total_units=2,
    )
    unit = Unit.objects.create(property=prop, unit_number='B1', rent_amount=500000)
    tenant = Tenant.objects.create(
        user=tenant_user, national_id='CM12345678', emergency_contact='+256700001003',
    )
    lease = Lease.objects.create(
        tenant=tenant, unit=unit,
        start_date=date.today(),
        end_date=date.today() + timedelta(days=365),
        monthly_rent=500000,
        deposit_amount=1000000,
    )
    return lease


class InvoiceModelTest(TestCase):
    def setUp(self):
        self.lease = _setup_lease()
        self.invoice = Invoice.objects.create(
            lease=self.lease,
            amount=500000,
            period='2025-01',
            due_date=date.today() + timedelta(days=7),
            status='pending',
        )

    def test_str(self):
        self.assertIn('2025-01', str(self.invoice))
        self.assertIn('pending', str(self.invoice))

    def test_default_status_pending(self):
        inv = Invoice.objects.create(
            lease=self.lease, amount=500000,
            period='2025-02', due_date=date.today() + timedelta(days=30),
        )
        self.assertEqual(inv.status, 'pending')

    def test_valid_statuses(self):
        valid = [s[0] for s in Invoice.STATUS]
        self.assertIn('pending', valid)
        self.assertIn('paid', valid)
        self.assertIn('overdue', valid)

    def test_invoice_linked_to_lease(self):
        self.assertEqual(self.invoice.lease, self.lease)


class PaymentModelTest(TestCase):
    def setUp(self):
        self.lease = _setup_lease()
        self.invoice = Invoice.objects.create(
            lease=self.lease, amount=500000,
            period='2025-01', due_date=date.today() + timedelta(days=7),
        )
        self.payment = Payment.objects.create(
            lease=self.lease,
            invoice=self.invoice,
            amount=500000,
            method='mtn_momo',
            status='successful',
        )

    def test_str(self):
        self.assertIn('500000', str(self.payment))
        self.assertIn('mtn_momo', str(self.payment))

    def test_default_method_cash(self):
        p = Payment.objects.create(lease=self.lease, amount=100000, status='pending')
        self.assertEqual(p.method, 'cash')

    def test_default_status_pending(self):
        p = Payment.objects.create(lease=self.lease, amount=100000)
        self.assertEqual(p.status, 'pending')

    def test_valid_methods(self):
        valid = [m[0] for m in Payment.METHODS]
        self.assertIn('mtn_momo', valid)
        self.assertIn('airtel_money', valid)
        self.assertIn('cash', valid)
        self.assertIn('bank', valid)

    def test_payment_linked_to_invoice(self):
        self.assertEqual(self.payment.invoice, self.invoice)
