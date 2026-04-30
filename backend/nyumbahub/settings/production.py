from .base import *

DEBUG = False
_allowed_hosts = config('ALLOWED_HOSTS')
ALLOWED_HOSTS = [h.strip() for h in _allowed_hosts.split(',') if h.strip()]
if not ALLOWED_HOSTS:
    raise ValueError('ALLOWED_HOSTS must not be empty in production')

DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.postgresql',
        'NAME': config('DB_NAME'),
        'USER': config('DB_USER'),
        'PASSWORD': config('DB_PASSWORD'),
        'HOST': config('DB_HOST', default='localhost'),
        'PORT': config('DB_PORT', default='5432'),
    }
}

# Security settings
SECURE_SSL_REDIRECT = True
SESSION_COOKIE_SECURE = True
CSRF_COOKIE_SECURE = True
SECURE_BROWSER_XSS_FILTER = True
SECURE_CONTENT_TYPE_NOSNIFF = True
X_FRAME_OPTIONS = 'DENY'

# CORS settings for production
_cors_origins = config('CORS_ALLOWED_ORIGINS')
CORS_ALLOWED_ORIGINS = [o.strip() for o in _cors_origins.split(',') if o.strip()]
if not CORS_ALLOWED_ORIGINS:
    raise ValueError('CORS_ALLOWED_ORIGINS must not be empty in production')

# Static files (production)
STATIC_ROOT = BASE_DIR / 'staticfiles'