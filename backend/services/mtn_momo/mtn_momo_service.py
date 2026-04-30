import requests
import uuid
from django.conf import settings
from django.core.cache import cache

_MTN_TOKEN_CACHE_KEY = 'mtn_momo_access_token'
_MTN_TOKEN_TTL = 3300  # 55 min (tokens expire in 60 min)


class MTNMoMoService:
    def __init__(self):
        self.base_url         = getattr(settings, 'MTN_MOMO_BASE_URL',          'https://sandbox.momodeveloper.mtn.com')
        self.environment      = getattr(settings, 'MTN_MOMO_ENVIRONMENT',       'sandbox')
        self.subscription_key = getattr(settings, 'MTN_MOMO_SUBSCRIPTION_KEY',  '')
        self.api_user         = getattr(settings, 'MTN_MOMO_API_USER',          '')
        self.api_key          = getattr(settings, 'MTN_MOMO_API_KEY',           '')

    def _is_configured(self):
        return self.subscription_key not in ('', 'your_key') and self.api_user not in ('', 'your_user')

    def _get_access_token(self):
        """Return cached token, fetching a fresh one only when expired."""
        token = cache.get(_MTN_TOKEN_CACHE_KEY)
        if token:
            return token
        url = f"{self.base_url}/collection/token/"
        headers = {
            'Authorization': f'Basic {self.api_key}',
            'Ocp-Apim-Subscription-Key': self.subscription_key,
        }
        try:
            response = requests.post(url, headers=headers)
            if response.status_code == 200:
                token = response.json()['access_token']
                cache.set(_MTN_TOKEN_CACHE_KEY, token, timeout=_MTN_TOKEN_TTL)
                return token
        except Exception as e:
            print(f"MTN MoMo token error: {e}")
        return None

    def request_to_pay(self, phone_number, amount, reference_id=None):
        """Request payment from customer"""
        if not reference_id:
            reference_id = str(uuid.uuid4())

        # Demo mode: no real credentials configured
        if not self._is_configured():
            return {'success': True, 'reference_id': reference_id, 'demo': True}

        access_token = self._get_access_token()
        if not access_token:
            return {'success': False, 'error': 'Could not obtain MTN MoMo access token'}

        url = f"{self.base_url}/collection/v1_0/requesttopay"

        site_base    = getattr(settings, 'SITE_BASE_URL', '').rstrip('/')
        callback_url = f"{site_base}/api/payments/mtn-momo/webhook/" if site_base else ''

        headers = {
            'Authorization': f'Bearer {access_token}',
            'X-Reference-Id': reference_id,
            'X-Target-Environment': self.environment,
            'Ocp-Apim-Subscription-Key': self.subscription_key,
            'Content-Type': 'application/json',
        }
        if callback_url:
            headers['X-Callback-Url'] = callback_url

        if phone_number.startswith('+'):
            phone_number = phone_number[1:]

        payload = {
            "amount": str(amount),
            "currency": "UGX",
            "externalId": reference_id,
            "payer": {
                "partyIdType": "MSISDN",
                "partyId": phone_number
            },
            "payerMessage": "Rent payment for NyumbaHub",
            "payeeNote": "NyumbaHub rent collection"
        }

        try:
            response = requests.post(url, headers=headers, json=payload)
            return {
                'success': response.status_code == 202,
                'reference_id': reference_id,
                'status_code': response.status_code,
                'response': response.text
            }
        except Exception as e:
            return {'success': False, 'error': str(e)}

    def check_payment_status(self, reference_id):
        """Check the status of a payment request"""
        if not self._is_configured():
            return {'status': 'SUCCESSFUL', 'demo': True}

        access_token = self._get_access_token()
        if not access_token:
            return None

        url = f"{self.base_url}/collection/v1_0/requesttopay/{reference_id}"
        headers = {
            'Authorization': f'Bearer {access_token}',
            'X-Target-Environment': self.environment,
            'Ocp-Apim-Subscription-Key': self.subscription_key,
        }

        try:
            response = requests.get(url, headers=headers)
            if response.status_code == 200:
                return response.json()
        except Exception as e:
            print(f"MTN MoMo status check error: {e}")
        return None

