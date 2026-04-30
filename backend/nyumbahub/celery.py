from celery import Celery
from celery.schedules import crontab

app = Celery('nyumbahub')
app.config_from_object('django.conf:settings', namespace='CELERY')
app.autodiscover_tasks()

app.conf.beat_schedule = {
    # 1st of every month at 6am — generate invoices
    'generate-monthly-invoices': {
        'task': 'apps.billing.tasks.generate_monthly_invoices',
        'schedule': crontab(hour=6, minute=0, day_of_month=1),
    },
    # Every day at 8am — mark overdue
    'mark-overdue-invoices': {
        'task': 'apps.billing.tasks.mark_overdue_invoices',
        'schedule': crontab(hour=8, minute=0),
    },
    # 25th of every month at 9am — send reminders
    'send-rent-reminders': {
        'task': 'apps.billing.tasks.send_rent_reminders',
        'schedule': crontab(hour=9, minute=0, day_of_month=25),
    },
    # Every day at 9am — apply late fees
    'calculate-late-fees': {
        'task': 'apps.billing.tasks.calculate_late_fees',
        'schedule': crontab(hour=9, minute=30),
    },
}
