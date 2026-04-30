# NyumbaHub – Property & Rental Management System

A full-stack property and rental management platform built for Ugandan landlords and tenants.

## Stack
- **Backend** – Django (REST Framework) + SQLite (dev) / PostgreSQL (prod)
- **Frontend** – Flutter (mobile & web)
- **Payments** – MTN MoMo, Airtel Money
- **Notifications** – SMS, WhatsApp

## Structure
```
NyumbaHub/
├── backend/
│   ├── apps/
│   │   ├── properties/       # Property listings & management
│   │   ├── tenants/          # Tenant profiles & onboarding
│   │   ├── billing/          # Rent invoicing & billing cycles
│   │   ├── payments/         # Payment processing & history
│   │   ├── analytics/        # Reports & dashboards
│   │   ├── insights/         # AI-driven insights
│   │   └── notifications/    # Push, SMS, WhatsApp alerts
│   └── services/
│       ├── mtn_momo/         # MTN Mobile Money integration
│       ├── airtel_money/     # Airtel Money integration
│       ├── sms/              # SMS gateway
│       └── whatsapp/         # WhatsApp Business API
├── frontend/
│   └── lib/
│       ├── core/             # App config, theme, routing
│       ├── features/         # Feature modules (properties, tenants, etc.)
│       └── widgets/          # Reusable UI components
├── docs/                     # API docs, architecture diagrams
├── docker/                   # Docker & docker-compose files
└── scripts/                  # Dev, build, deploy scripts
```

## Getting Started
```bash
# Backend
cd backend
python -m venv venv
venv\Scripts\activate        # Windows
source venv/bin/activate     # macOS/Linux
pip install -r requirements.txt
python manage.py migrate
python manage.py runserver   # http://localhost:8000

# Frontend
cd frontend
flutter pub get
flutter run                  # mobile/desktop
flutter run -d chrome        # web
```
