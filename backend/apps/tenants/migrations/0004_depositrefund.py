from django.db import migrations, models
import django.db.models.deletion


class Migration(migrations.Migration):

    dependencies = [
        ('tenants', '0003_remove_tenant_phone_number'),
    ]

    operations = [
        migrations.CreateModel(
            name='DepositRefund',
            fields=[
                ('id', models.BigAutoField(auto_created=True, primary_key=True, serialize=False, verbose_name='ID')),
                ('refund_amount', models.DecimalField(decimal_places=2, max_digits=10)),
                ('deduction_amount', models.DecimalField(decimal_places=2, default=0, max_digits=10)),
                ('deduction_reason', models.TextField(blank=True)),
                ('status', models.CharField(
                    choices=[('pending', 'Pending'), ('approved', 'Approved'), ('paid', 'Paid'), ('rejected', 'Rejected')],
                    default='pending', max_length=10,
                )),
                ('method', models.CharField(
                    choices=[('cash', 'Cash'), ('mtn_momo', 'MTN MoMo'), ('airtel_money', 'Airtel Money'), ('bank', 'Bank')],
                    default='cash', max_length=20,
                )),
                ('reference', models.CharField(blank=True, max_length=100)),
                ('initiated_at', models.DateTimeField(auto_now_add=True)),
                ('paid_at', models.DateTimeField(blank=True, null=True)),
                ('lease', models.OneToOneField(
                    on_delete=django.db.models.deletion.CASCADE,
                    related_name='deposit_refund',
                    to='tenants.lease',
                )),
            ],
        ),
    ]
