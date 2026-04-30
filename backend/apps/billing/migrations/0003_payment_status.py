from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('billing', '0002_alter_payment_paid_at'),
    ]

    operations = [
        migrations.AddField(
            model_name='payment',
            name='status',
            field=models.CharField(
                choices=[('pending', 'Pending'), ('successful', 'Successful'), ('failed', 'Failed')],
                default='pending',
                max_length=12,
            ),
        ),
    ]
