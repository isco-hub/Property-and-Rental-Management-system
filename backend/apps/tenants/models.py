from django.db import models
from django.conf import settings
from django.core.exceptions import ValidationError
from django.db.models.signals import post_save, post_delete
from django.dispatch import receiver
from apps.properties.models import Unit

class Tenant(models.Model):
    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='tenant_profile')
    national_id = models.CharField(max_length=20, unique=True)

    @property
    def phone_number(self):
        return self.user.phone
    emergency_contact = models.CharField(max_length=15)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.user.first_name} {self.user.last_name}"

class Lease(models.Model):
    tenant = models.ForeignKey(Tenant, on_delete=models.CASCADE, related_name='leases')
    unit = models.ForeignKey(Unit, on_delete=models.CASCADE, related_name='leases')
    start_date = models.DateField()
    end_date = models.DateField()
    monthly_rent = models.DecimalField(max_digits=10, decimal_places=2)
    deposit_amount = models.DecimalField(max_digits=10, decimal_places=2)
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        constraints = [
            models.UniqueConstraint(
                fields=['unit'],
                condition=models.Q(is_active=True),
                name='unique_active_lease_per_unit',
            )
        ]

    def clean(self):
        if self.is_active and Lease.objects.filter(
            unit=self.unit, is_active=True
        ).exclude(pk=self.pk).exists():
            raise ValidationError(
                f"Unit {self.unit} already has an active lease."
            )

    def __str__(self):
        return f"{self.tenant} - {self.unit}"


class DepositRefund(models.Model):
    STATUS = [
        ('pending', 'Pending'),
        ('approved', 'Approved'),
        ('paid', 'Paid'),
        ('rejected', 'Rejected'),
    ]
    METHODS = [
        ('cash', 'Cash'),
        ('mtn_momo', 'MTN MoMo'),
        ('airtel_money', 'Airtel Money'),
        ('bank', 'Bank'),
    ]

    lease = models.OneToOneField(Lease, on_delete=models.CASCADE, related_name='deposit_refund')
    refund_amount = models.DecimalField(max_digits=10, decimal_places=2)
    deduction_amount = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    deduction_reason = models.TextField(blank=True)
    status = models.CharField(max_length=10, choices=STATUS, default='pending')
    method = models.CharField(max_length=20, choices=METHODS, default='cash')
    reference = models.CharField(max_length=100, blank=True)
    initiated_at = models.DateTimeField(auto_now_add=True)
    paid_at = models.DateTimeField(null=True, blank=True)

    def clean(self):
        total = self.refund_amount + self.deduction_amount
        if total > self.lease.deposit_amount:
            raise ValidationError(
                f"Refund ({self.refund_amount}) + deductions ({self.deduction_amount}) "
                f"exceed deposit ({self.lease.deposit_amount})."
            )

    def __str__(self):
        return f"Refund for {self.lease} – {self.status}"


def _sync_unit_occupied(unit):
    unit.is_occupied = unit.leases.filter(is_active=True).exists()
    unit.save(update_fields=['is_occupied'])


@receiver(post_save, sender=Lease)
def lease_saved(sender, instance, **kwargs):
    _sync_unit_occupied(instance.unit)


@receiver(post_delete, sender=Lease)
def lease_deleted(sender, instance, **kwargs):
    _sync_unit_occupied(instance.unit)