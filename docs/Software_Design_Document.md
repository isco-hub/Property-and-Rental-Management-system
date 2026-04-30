# NyumbaHub - Software Design Document (SDD)

## 1. Executive Summary

**Project Name:** NyumbaHub  
**Version:** 1.0  
**Date:** January 2025  
**Document Type:** Software Design Document  

NyumbaHub is a comprehensive property and rental management platform designed specifically for the Ugandan market. It provides landlords and tenants with digital tools to manage properties, handle payments, track maintenance, and streamline rental operations through mobile money integration and local communication channels.

## 2. System Overview

### 2.1 Purpose
NyumbaHub digitizes property management in Uganda by providing:
- Property portfolio management for landlords
- Tenant onboarding and management
- Automated billing and payment processing
- Maintenance request tracking
- Financial reporting and analytics
- Multi-channel notifications (SMS, WhatsApp, Push)

### 2.2 Scope
The system serves three primary user types:
- **Landlords**: Property owners managing rental units
- **Tenants**: Individuals renting properties
- **Admins**: System administrators and support staff

### 2.3 Technology Stack
- **Backend**: Django REST Framework, PostgreSQL, Celery, Redis
- **Frontend**: Flutter (Mobile & Web)
- **Payments**: MTN MoMo, Airtel Money APIs
- **Notifications**: SMS Gateway, WhatsApp Business API
- **Infrastructure**: Docker, AWS/Local deployment

## 3. System Architecture

### 3.1 High-Level Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Flutter App   │    │   Web Portal    │    │  Admin Panel    │
│   (Mobile)      │    │   (Flutter Web) │    │   (Django)      │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 │
                    ┌─────────────────┐
                    │  API Gateway    │
                    │ (Django REST)   │
                    └─────────────────┘
                                 │
         ┌───────────────────────┼───────────────────────┐
         │                       │                       │
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Core Services │    │  External APIs  │    │   Background    │
│   (Business     │    │  (Payments &    │    │     Jobs        │
│    Logic)       │    │ Notifications)  │    │   (Celery)      │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         └───────────────────────┼───────────────────────┘
                                 │
                    ┌─────────────────┐
                    │   Database      │
                    │ (PostgreSQL)    │
                    └─────────────────┘
```

### 3.2 Backend Architecture

```
backend/
├── apps/
│   ├── accounts/          # User management & authentication
│   ├── properties/        # Property & unit management
│   ├── tenants/          # Tenant profiles & lease management
│   ├── billing/          # Invoicing & payment tracking
│   ├── payments/         # Payment processing
│   ├── maintenance/      # Maintenance request system
│   ├── notifications/    # Multi-channel notifications
│   ├── analytics/        # Reports & dashboards
│   └── insights/         # AI-driven insights
├── services/
│   ├── mtn_momo/         # MTN Mobile Money
│   ├── airtel_money/     # Airtel Money
│   ├── sms/              # SMS gateway
│   └── whatsapp/         # WhatsApp Business API
└── core/                 # Shared utilities & base classes
```

## 4. Feature Specifications

### 4.1 User Management & Authentication

#### 4.1.1 User Registration & Verification
- **Multi-role registration**: Landlord, Tenant, Admin
- **Phone verification**: SMS OTP for Ugandan numbers (+256)
- **Email verification**: Token-based verification
- **KYC compliance**: National ID validation
- **Profile management**: Avatar, personal details, preferences

#### 4.1.2 Authentication & Security
- **JWT-based authentication**
- **Role-based access control (RBAC)**
- **Two-factor authentication (2FA)**
- **Password policies & reset**
- **Session management**

### 4.2 Property Management

#### 4.2.1 Property Portfolio
- **Property registration**: Name, address, type, total units
- **Property types**: Apartment, House, Commercial, Hostel
- **Unit management**: Unit numbers, rent amounts, occupancy status
- **Property documentation**: Photos, legal documents
- **Location mapping**: GPS coordinates, area details

#### 4.2.2 Unit Management
- **Unit configuration**: Bedrooms, bathrooms, amenities
- **Rent pricing**: Base rent, utilities, service charges
- **Availability tracking**: Vacant/occupied status
- **Unit photos & virtual tours**
- **Maintenance history per unit**

### 4.3 Tenant Management

#### 4.3.1 Tenant Onboarding
- **Digital application process**
- **Document upload**: ID, references, employment proof
- **Background verification**
- **Lease agreement generation**
- **Digital signature collection**

#### 4.3.2 Lease Management
- **Lease creation & tracking**
- **Automatic renewal notifications**
- **Lease termination process**
- **Deposit management**
- **Lease document storage**

### 4.4 Billing & Invoicing

#### 4.4.1 Automated Billing
- **Monthly rent generation**
- **Utility bill integration**
- **Service charge calculations**
- **Late fee automation**
- **Proration for partial months**

#### 4.4.2 Invoice Management
- **Digital invoice generation**
- **Multi-format delivery** (SMS, WhatsApp, Email, App)
- **Payment due reminders**
- **Overdue tracking**
- **Invoice history & archiving**

### 4.5 Payment Processing

#### 4.5.1 Mobile Money Integration
- **MTN MoMo API integration**
- **Airtel Money API integration**
- **Real-time payment verification**
- **Automatic receipt generation**
- **Payment reconciliation**

#### 4.5.2 Payment Tracking
- **Payment history**
- **Outstanding balance tracking**
- **Partial payment handling**
- **Refund processing**
- **Payment analytics**

### 4.6 Maintenance Management

#### 4.6.1 Request System
- **Tenant request submission**
- **Photo/video attachments**
- **Priority classification** (Low, Medium, High, Urgent)
- **Status tracking** (Open, In Progress, Resolved, Closed)
- **Landlord notifications**

#### 4.6.2 Maintenance Workflow
- **Service provider assignment**
- **Cost estimation & approval**
- **Progress updates**
- **Completion verification**
- **Maintenance history**

### 4.7 Notifications & Communication

#### 4.7.1 Multi-Channel Notifications
- **SMS notifications** (Payment reminders, maintenance updates)
- **WhatsApp messages** (Rich media, documents)
- **Push notifications** (Real-time app alerts)
- **Email notifications** (Formal communications)

#### 4.7.2 Communication Features
- **In-app messaging**
- **Broadcast messaging**
- **Notification preferences**
- **Message templates**
- **Delivery tracking**

### 4.8 Analytics & Reporting

#### 4.8.1 Financial Reports
- **Revenue tracking**
- **Expense management**
- **Profit/loss statements**
- **Cash flow analysis**
- **Tax reporting**

#### 4.8.2 Operational Analytics
- **Occupancy rates**
- **Tenant turnover**
- **Maintenance costs**
- **Payment patterns**
- **Performance dashboards**

### 4.9 AI-Driven Insights

#### 4.9.1 Predictive Analytics
- **Rent optimization suggestions**
- **Tenant risk assessment**
- **Maintenance prediction**
- **Market trend analysis**
- **Vacancy forecasting**

#### 4.9.2 Automated Recommendations
- **Pricing recommendations**
- **Tenant screening insights**
- **Maintenance scheduling**
- **Investment opportunities**
- **Risk alerts**

## 5. System Workflow

### 5.1 Landlord Workflow

```mermaid
graph TD
    A[Register as Landlord] --> B[Verify Phone & Email]
    B --> C[Complete KYC]
    C --> D[Add Properties]
    D --> E[Configure Units]
    E --> F[Set Rent Prices]
    F --> G[Publish Listings]
    G --> H[Receive Applications]
    H --> I[Screen Tenants]
    I --> J[Create Lease]
    J --> K[Collect Deposit]
    K --> L[Generate Invoices]
    L --> M[Track Payments]
    M --> N[Handle Maintenance]
    N --> O[Generate Reports]
```

### 5.2 Tenant Workflow

```mermaid
graph TD
    A[Register as Tenant] --> B[Verify Phone & Email]
    B --> C[Browse Properties]
    C --> D[Apply for Unit]
    D --> E[Upload Documents]
    E --> F[Background Check]
    F --> G[Lease Approval]
    G --> H[Sign Lease Digitally]
    H --> I[Pay Deposit]
    I --> J[Move In]
    J --> K[Receive Invoices]
    K --> L[Make Payments]
    L --> M[Submit Maintenance]
    M --> N[Renew/Terminate Lease]
```

### 5.3 Payment Workflow

```mermaid
graph TD
    A[Invoice Generated] --> B[Send Notifications]
    B --> C[Tenant Receives Invoice]
    C --> D[Choose Payment Method]
    D --> E{Payment Method}
    E -->|Mobile Money| F[MTN/Airtel API]
    E -->|Bank Transfer| G[Manual Verification]
    E -->|Cash| H[Landlord Confirmation]
    F --> I[Real-time Verification]
    G --> I
    H --> I
    I --> J[Update Payment Status]
    J --> K[Send Receipt]
    K --> L[Update Ledger]
```

## 6. Database Design

### 6.1 Core Entities

#### Users & Authentication
- **User**: Core user model with roles
- **UserProfile**: Extended profile information
- **PhoneVerification**: SMS verification codes
- **EmailVerification**: Email verification tokens

#### Property Management
- **Property**: Property details and ownership
- **Unit**: Individual rental units
- **PropertyDocument**: Legal documents and photos

#### Tenant Management
- **Tenant**: Tenant profile extension
- **Lease**: Lease agreements and terms
- **LeaseDocument**: Lease-related documents

#### Financial Management
- **Invoice**: Billing and invoicing
- **Payment**: Payment records and tracking
- **Transaction**: Financial transaction log

#### Operations
- **MaintenanceRequest**: Maintenance tracking
- **Notification**: Multi-channel notifications
- **Report**: Generated reports and analytics

### 6.2 Entity Relationships

```
User (1) -----> (M) Property
User (1) -----> (1) Tenant
Property (1) -> (M) Unit
Unit (1) -----> (M) Lease
Lease (1) ----> (M) Invoice
Invoice (1) --> (M) Payment
Unit (1) -----> (M) MaintenanceRequest
User (1) -----> (M) Notification
```

## 7. API Design

### 7.1 RESTful API Structure

```
/api/v1/
├── auth/
│   ├── register/
│   ├── login/
│   ├── logout/
│   ├── verify-phone/
│   └── verify-email/
├── properties/
│   ├── /
│   ├── /{id}/
│   ├── /{id}/units/
│   └── /{id}/analytics/
├── tenants/
│   ├── /
│   ├── /{id}/
│   ├── /{id}/leases/
│   └── /{id}/payments/
├── billing/
│   ├── invoices/
│   ├── payments/
│   └── statements/
├── maintenance/
│   ├── requests/
│   ├── /{id}/updates/
│   └── /analytics/
├── notifications/
│   ├── /
│   ├── /send/
│   └── /preferences/
└── analytics/
    ├── financial/
    ├── operational/
    └── insights/
```

### 7.2 Authentication & Authorization

- **JWT tokens** for API authentication
- **Role-based permissions** for endpoint access
- **Rate limiting** to prevent abuse
- **API versioning** for backward compatibility

## 8. Security Considerations

### 8.1 Data Protection
- **Encryption at rest** for sensitive data
- **HTTPS/TLS** for data in transit
- **PII anonymization** in logs and analytics
- **GDPR compliance** for data handling

### 8.2 Access Control
- **Multi-factor authentication**
- **Role-based access control**
- **API rate limiting**
- **Input validation & sanitization**

### 8.3 Payment Security
- **PCI DSS compliance** considerations
- **Secure API key management**
- **Transaction logging & monitoring**
- **Fraud detection mechanisms**

## 9. Performance & Scalability

### 9.1 Performance Optimization
- **Database indexing** for frequent queries
- **Caching strategy** (Redis) for API responses
- **Image optimization** for property photos
- **Lazy loading** for mobile app performance

### 9.2 Scalability Planning
- **Horizontal scaling** with load balancers
- **Database sharding** for large datasets
- **CDN integration** for static assets
- **Microservices architecture** for future growth

## 10. World-Class Feature Additions

### 10.1 Advanced Property Management
- **Smart Home Integration**: IoT device management
- **Energy Management**: Utility consumption tracking
- **Space Optimization**: AI-powered layout suggestions
- **Predictive Maintenance**: ML-based maintenance scheduling

### 10.2 Enhanced Tenant Experience
- **Virtual Property Tours**: 360° property viewing
- **Tenant Community Platform**: Social features for tenants
- **Smart Move-in/Move-out**: Digital inventory management
- **Tenant Rewards Program**: Loyalty points for timely payments

### 10.3 Financial Intelligence
- **Dynamic Pricing**: AI-powered rent optimization
- **Investment Analytics**: ROI and market analysis
- **Automated Accounting**: Integration with accounting software
- **Cryptocurrency Payments**: Bitcoin/stablecoin support

### 10.4 Market Intelligence
- **Property Valuation**: Automated property appraisal
- **Market Trends**: Real estate market insights
- **Competitor Analysis**: Rental market benchmarking
- **Investment Opportunities**: AI-driven investment suggestions

### 10.5 Sustainability Features
- **Carbon Footprint Tracking**: Environmental impact monitoring
- **Green Building Certification**: Sustainability scoring
- **Energy Efficiency Reports**: Utility optimization insights
- **Waste Management**: Tracking and optimization

### 10.6 Advanced Communication
- **AI Chatbot**: 24/7 tenant support
- **Video Conferencing**: Virtual property meetings
- **Multi-language Support**: Local language interfaces
- **Voice Commands**: Voice-activated property management

### 10.7 Legal & Compliance
- **Legal Document Automation**: Contract generation
- **Compliance Monitoring**: Regulatory requirement tracking
- **Dispute Resolution**: Mediation platform
- **Insurance Integration**: Property insurance management

### 10.8 Business Intelligence
- **Advanced Analytics Dashboard**: Real-time KPIs
- **Predictive Modeling**: Future trend predictions
- **Custom Report Builder**: Flexible reporting tools
- **Data Export/Import**: Integration with external systems

## 11. Implementation Roadmap

### Phase 1: Core Platform (Months 1-3)
- User management & authentication
- Basic property & tenant management
- Simple billing & payment processing
- Mobile money integration

### Phase 2: Enhanced Features (Months 4-6)
- Maintenance management system
- Multi-channel notifications
- Basic reporting & analytics
- Mobile app optimization

### Phase 3: Advanced Features (Months 7-9)
- AI-driven insights
- Advanced analytics dashboard
- API integrations
- Performance optimization

### Phase 4: Market Expansion (Months 10-12)
- Multi-language support
- Advanced security features
- Third-party integrations
- Scalability improvements

## 12. Success Metrics

### 12.1 User Adoption
- **Monthly Active Users (MAU)**
- **User retention rates**
- **Feature adoption rates**
- **Customer satisfaction scores**

### 12.2 Business Impact
- **Revenue per user**
- **Transaction volume**
- **Payment success rates**
- **Cost reduction for landlords**

### 12.3 Technical Performance
- **API response times**
- **System uptime**
- **Mobile app performance**
- **Payment processing speed**

## 13. Conclusion

NyumbaHub represents a comprehensive solution for property management in Uganda, addressing local market needs while incorporating world-class features. The modular architecture ensures scalability, while the focus on mobile money integration and local communication channels makes it highly relevant for the Ugandan market.

The system's design prioritizes user experience, security, and performance while providing a foundation for future enhancements and market expansion. With proper implementation and continuous improvement, NyumbaHub can become the leading property management platform in East Africa.

---

**Document Version**: 1.0  
**Last Updated**: January 2025  
**Next Review**: March 2025