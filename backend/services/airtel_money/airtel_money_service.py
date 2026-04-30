import requests
import uuid
from django.conf import settings
from django.core.cache import cache

_AIRTEL_TOKEN_CACHE_KEY = 'airtel_money_access_token'
_AIRTEL_TOKEN_TTL = 3300  # 55 min


class AirtelMoneyService:
    def __init__(self):
        self.base_url      = getattr(settings, 'AIRTEL_BASE_URL',     'https://openapiuat.airtel.africa')
        self.client_id     = getattr(settings, 'AIRTEL_CLIENT_ID',    '')
        self.client_secret = getattr(settings, 'AIRTEL_CLIENT_SECRET', '')

    def _is_configured(self):
        return self.client_id not in ('', 'your_id') and self.client_secret not in ('', 'your_secret')

    def _get_access_token(self):
        """Return cached token, fetching a fresh one only when expired."""
        token = cache.get(_AIRTEL_TOKEN_CACHE_KEY)
        if token:
            return token
        url = f"{self.base_url}/auth/oauth2/token"
        headers = {'Content-Type': 'application/json', 'Accept': '*/*'}
        payload = {
            "client_id": self.client_id,
            "client_secret": self.client_secret,
            "grant_type": "client_credentials"
        }
        try:
            response = requests.post(url, headers=headers, json=payload)
            if response.status_code == 200:
                token = response.json()['access_token']
                cache.set(_AIRTEL_TOKEN_CACHE_KEY, token, timeout=_AIRTEL_TOKEN_TTL)
                return token
        except Exception as e:
            print(f"Airtel Money token error: {e}")
        return None

    def request_payment(self, phone_number, amount, reference_id=None):
        """Request payment from customer"""
        if not reference_id:
            reference_id = str(uuid.uuid4())

        if not self._is_configured():
            return {'success': True, 'reference_id': reference_id, 'demo': True}

        access_token = self._get_access_token()
        if not access_token:
            return {'success': False, 'error': 'Could not obtain Airtel Money access token'}

        url = f"{self.base_url}/merchant/v1/payments/"
        headers = {
            'Authorization': f'Bearer {access_token}',
            'Content-Type': 'application/json',
            'Accept': '*/*',
            'X-Country': 'UG',
            'X-Currency': 'UGX'
        }

        if phone_number.startswith('+256'):
            phone_number = phone_number[4:]
        elif phone_number.startswith('256'):
            phone_number = phone_number[3:]

        payload = {
            "reference": reference_id,
            "subscriber": {
                "country": "UG",
                "currency": "UGX",
                "msisdn": phone_number
            },
            "transaction": {
                "amount": float(amount),
                "country": "UG",
                "currency": "UGX",
                "id": reference_id
            }
        }

        try:
            response = requests.post(url, headers=headers, json=payload)
            return {
                'success': response.status_code in [200, 201],
                'reference_id': reference_id,
                'status_code': response.status_code,
                'response': response.json() if response.status_code in [200, 201] else response.text
            }
        except Exception as e:
            return {'success': False, 'error': str(e)}

    def check_payment_status(self, reference_id):
        """Check the status of a payment request"""
        if not self._is_configured():
            return {'data': {'transaction': {'status': 'TS'}}, 'demo': True}

        access_token = self._get_access_token()
        if not access_token:
            return None

        url = f"{self.base_url}/standard/v1/payments/{reference_id}"
        headers = {
            'Authorization': f'Bearer {access_token}',
            'Accept': '*/*',
            'X-Country': 'UG',
            'X-Currency': 'UGX'
        }

        try:
            response = requests.get(url, headers=headers)
            if response.status_code == 200:
                return response.json()
        except Exception as e:
            print(f"Airtel Money status check error: {e}")
        return None

