"""
Management command: register_webhooks

Registers NyumbaHub's payment webhook callback URLs with MTN MoMo and
Airtel Money so the providers push status updates instead of relying on polling.

Usage:
    python manage.py register_webhooks              # both providers
    python manage.py register_webhooks --provider mtn
    python manage.py register_webhooks --provider airtel
"""

import requests
from django.conf import settings
from django.core.management.base import BaseCommand

MTN_WEBHOOK_PATH    = '/api/payments/mtn-momo/webhook/'
AIRTEL_WEBHOOK_PATH = '/api/payments/airtel-money/webhook/'


class Command(BaseCommand):
    help = 'Register webhook callback URLs with MTN MoMo and Airtel Money'

    def add_arguments(self, parser):
        parser.add_argument(
            '--provider',
            choices=['mtn', 'airtel', 'both'],
            default='both',
            help='Which provider to register (default: both)',
        )

    def handle(self, *args, **options):
        base_url = settings.SITE_BASE_URL.rstrip('/')
        provider = options['provider']

        if provider in ('mtn', 'both'):
            self._register_mtn(base_url + MTN_WEBHOOK_PATH)

        if provider in ('airtel', 'both'):
            self._register_airtel(base_url + AIRTEL_WEBHOOK_PATH)

    # ── MTN MoMo ─────────────────────────────────────────────────────────────

    def _mtn_access_token(self):
        """Obtain a Bearer token from the MTN Collections API."""
        url = f"{getattr(settings, 'MTN_MOMO_BASE_URL', 'https://sandbox.momodeveloper.mtn.com')}/collection/token/"
        resp = requests.post(
            url,
            headers={
                'Authorization': f"Basic {settings.MTN_MOMO_API_KEY}",
                'Ocp-Apim-Subscription-Key': settings.MTN_MOMO_SUBSCRIPTION_KEY,
            },
            timeout=10,
        )
        resp.raise_for_status()
        return resp.json()['access_token']

    def _register_mtn(self, callback_url):
        """
        MTN MoMo does not have a dedicated "register webhook" REST call in the
        standard Collections API — the callback URL is supplied per-request via
        the X-Callback-Url header on each requesttopay call.  What we *can* do
        is validate that the URL is reachable and log the value that must be
        configured in the MTN developer portal.
        """
        self.stdout.write(self.style.MIGRATE_HEADING('\n-- MTN MoMo --'))
        self.stdout.write(
            f'  Callback URL : {callback_url}\n'
            '  Action       : Set this URL in the MTN MoMo Developer Portal\n'
            '                 (Collections > App > Callback URL)\n'
            '                 It is also sent as X-Callback-Url on every\n'
            '                 requesttopay call automatically.\n'
        )

        # Verify the endpoint is reachable (HEAD request, no auth needed)
        try:
            r = requests.head(callback_url, timeout=5, allow_redirects=True)
            self.stdout.write(self.style.SUCCESS(
                f'  Reachability : HTTP {r.status_code} OK'
            ))
        except requests.RequestException as exc:
            self.stdout.write(self.style.WARNING(
                f'  Reachability : UNREACHABLE - {exc}\n'
                '  (This is expected in local/dev environments.)'
            ))

    # ── Airtel Money ─────────────────────────────────────────────────────────

    def _airtel_access_token(self):
        base = getattr(settings, 'AIRTEL_BASE_URL', 'https://openapiuat.airtel.africa')
        resp = requests.post(
            f'{base}/auth/oauth2/token',
            json={
                'client_id':     settings.AIRTEL_CLIENT_ID,
                'client_secret': settings.AIRTEL_CLIENT_SECRET,
                'grant_type':    'client_credentials',
            },
            headers={'Content-Type': 'application/json'},
            timeout=10,
        )
        resp.raise_for_status()
        return resp.json()['access_token']

    def _register_airtel(self, callback_url):
        """
        Airtel's OpenAPI exposes a webhook subscription endpoint:
        POST /standard/v1/subscription
        We call it here to register (or update) the callback URL.
        """
        self.stdout.write(self.style.MIGRATE_HEADING('\n-- Airtel Money --'))

        base = getattr(settings, 'AIRTEL_BASE_URL', 'https://openapiuat.airtel.africa')

        try:
            token = self._airtel_access_token()
        except Exception as exc:
            self.stdout.write(self.style.ERROR(f'  Token fetch failed: {exc}'))
            return

        try:
            resp = requests.post(
                f'{base}/standard/v1/subscription',
                json={
                    'notificationUrl': callback_url,
                    'notificationType': 'PAYMENT',
                },
                headers={
                    'Authorization': f'Bearer {token}',
                    'Content-Type':  'application/json',
                    'X-Country':     'UG',
                    'X-Currency':    'UGX',
                },
                timeout=10,
            )
        except requests.RequestException as exc:
            self.stdout.write(self.style.ERROR(f'  Registration request failed: {exc}'))
            return

        if resp.status_code in (200, 201):
            self.stdout.write(self.style.SUCCESS(
                f'  Registered    : {callback_url} OK  (HTTP {resp.status_code})'
            ))
        else:
            self.stdout.write(self.style.WARNING(
                f'  Unexpected response HTTP {resp.status_code}: {resp.text}\n'
                f'  Manually set callback URL to: {callback_url}'
            ))
