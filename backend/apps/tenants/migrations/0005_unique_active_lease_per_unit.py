from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('tenants', '0004_depositrefund'),
    ]

    operations = [
        migrations.AddConstraint(
            model_name='lease',
            constraint=models.UniqueConstraint(
                condition=models.Q(is_active=True),
                fields=['unit'],
                name='unique_active_lease_per_unit',
            ),
        ),
    ]
