from django.db import models
from apps.tenants.models import Lease


class Invoice(models.Model):
    STATUS = [('pending', 'Pending'), ('paid', 'Paid'), ('overdue', 'Overdue')]
    lease = models.ForeignKey(Lease, on_delete=models.CASCADE, related_name='invoices')
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    period = models.CharField(max_length=20)
    due_date = models.DateField()
    status = models.CharField(max_length=10, choices=STATUS, default='pending')
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.lease} - {self.period} - {self.status}"


class Payment(models.Model):
    METHODS = [('cash', 'Cash'), ('mtn_momo', 'MTN MoMo'),
               ('airtel_money', 'Airtel Money'), ('bank', 'Bank')]
    STATUSES = [('pending', 'Pending'), ('successful', 'Successful'), ('failed', 'Failed')]
    invoice = models.ForeignKey(Invoice, on_delete=models.CASCADE,
                                related_name='payments', null=True, blank=True)
    lease = models.ForeignKey(Lease, on_delete=models.CASCADE, related_name='payments')
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    method = models.CharField(max_length=20, choices=METHODS, default='cash')
    reference = models.CharField(max_length=100, blank=True)
    status = models.CharField(max_length=12, choices=STATUSES, default='pending')
    paid_at = models.DateTimeField(null=True, blank=True)

    def __str__(self):
        return f"{self.lease} - {self.amount} via {self.method}"
