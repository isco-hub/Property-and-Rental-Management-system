import requests
from django.conf import settings


class WhatsAppService:
    """WhatsApp Business Cloud API (Meta)."""

    def __init__(self):
        self.token = getattr(settings, 'WHATSAPP_TOKEN', '')
        self.phone_id = getattr(settings, 'WHATSAPP_PHONE_ID', '')
        self.base_url = f"https://graph.facebook.com/v19.0/{self.phone_id}/messages"

    def send_text(self, phone: str, message: str) -> dict:
        """Send a plain-text WhatsApp message. phone must be in international format."""
        if not self.token or not self.phone_id:
            print(f"[WhatsApp stub] To {phone}: {message}")
            return {'success': True, 'stub': True}

        headers = {
            'Authorization': f'Bearer {self.token}',
            'Content-Type': 'application/json',
        }
        payload = {
            'messaging_product': 'whatsapp',
            'to': phone.lstrip('+'),
            'type': 'text',
            'text': {'body': message},
        }
        try:
            resp = requests.post(self.base_url, headers=headers, json=payload, timeout=10)
            return {'success': resp.status_code == 200, 'response': resp.json()}
        except Exception as e:
            return {'success': False, 'error': str(e)}


whatsapp_service = WhatsAppService()
