# Payment model and table live in apps.billing (billing_payment table).
# Import directly from there — do not duplicate the model here.
from apps.billing.models import Payment  # noqa: F401
