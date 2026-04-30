import requests
from django.conf import settings


class SMSService:
    """Africa's Talking SMS gateway (Uganda)."""

    BASE_URL = "https://api.africastalking.com/version1/messaging"

    def __init__(self):
        self.api_key = getattr(settings, 'AT_API_KEY', '')
        self.username = getattr(settings, 'AT_USERNAME', 'sandbox')
        self.sender_id = getattr(settings, 'AT_SENDER_ID', 'NyumbaHub')

    def send(self, phone: str, message: str) -> dict:
        """Send SMS to a single phone number (+256XXXXXXXXX)."""
        if not self.api_key:
            print(f"[SMS stub] To {phone}: {message}")
            return {'success': True, 'stub': True}

        headers = {
            'apiKey': self.api_key,
            'Accept': 'application/json',
            'Content-Type': 'application/x-www-form-urlencoded',
        }
        payload = {
            'username': self.username,
            'to': phone,
            'message': message,
            'from': self.sender_id,
        }
        try:
            resp = requests.post(self.BASE_URL, headers=headers, data=payload, timeout=10)
            return {'success': resp.status_code == 201, 'response': resp.json()}
        except Exception as e:
            return {'success': False, 'error': str(e)}


sms_service = SMSService()
