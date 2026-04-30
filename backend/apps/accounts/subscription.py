from django.db import models
from django.conf import settings


class SubscriptionPlan(models.Model):
    TIERS = [
        ('free',       'Free'),
        ('pro',        'Pro'),
        ('enterprise', 'Enterprise'),
    ]
    name = models.CharField(max_length=20, choices=TIERS, unique=True)
    price_ugx = models.IntegerField(default=0)          # monthly price
    max_properties = models.IntegerField(default=1)
    max_units = models.IntegerField(default=5)
    transaction_fee_pct = models.DecimalField(max_digits=4, decimal_places=2, default=1.0)  # %
    sms_alerts = models.BooleanField(default=False)
    whatsapp_alerts = models.BooleanField(default=False)
    pdf_receipts = models.BooleanField(default=True)
    analytics = models.BooleanField(default=False)

    def __str__(self):
        return self.name


class Subscription(models.Model):
    STATUS = [('active', 'Active'), ('expired', 'Expired'), ('cancelled', 'Cancelled')]
    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='subscription')
    plan = models.ForeignKey(SubscriptionPlan, on_delete=models.PROTECT)
    status = models.CharField(max_length=15, choices=STATUS, default='active')
    started_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField(null=True, blank=True)
    auto_renew = models.BooleanField(default=True)

    def __str__(self):
        return f"{self.user.email} — {self.plan.name}"

    @property
    def is_active(self):
        from django.utils import timezone
        return self.status == 'active' and (
            self.expires_at is None or self.expires_at > timezone.now()
        )


# Free-tier defaults used when no subscription row exists
_FREE_LIMITS = {'max_properties': 1, 'max_units': 5}


def get_plan_limits(user):
    """Return (max_properties, max_units) for the user's active plan."""
    sub = getattr(user, 'subscription', None)
    if sub and sub.is_active:
        return sub.plan.max_properties, sub.plan.max_units
    return _FREE_LIMITS['max_properties'], _FREE_LIMITS['max_units']
