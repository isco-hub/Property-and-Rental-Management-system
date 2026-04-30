from django.test import TestCase
from django.core.exceptions import ValidationError
from django.utils import timezone
from datetime import timedelta
from rest_framework.test import APITestCase
from rest_framework import status
from .models import User, UserProfile, PhoneVerification, EmailVerification


class UserModelTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            username='testuser',
            email='test@example.com',
            phone='+256700000001',
            first_name='John',
            last_name='Doe',
            password='StrongPass123!',
            role='tenant',
        )

    def test_str(self):
        self.assertEqual(str(self.user), 'test@example.com (tenant)')

    def test_full_name(self):
        self.assertEqual(self.user.full_name, 'John Doe')

    def test_full_name_strips_whitespace(self):
        self.user.first_name = ''
        self.assertEqual(self.user.full_name, 'Doe')

    def test_email_is_username_field(self):
        self.assertEqual(User.USERNAME_FIELD, 'email')

    def test_default_role_is_tenant(self):
        user = User.objects.create_user(
            username='u2', email='u2@example.com',
            phone='+256700000002', password='Pass123!',
        )
        self.assertEqual(user.role, 'tenant')

    def test_phone_uniqueness(self):
        with self.assertRaises(Exception):
            User.objects.create_user(
                username='u3', email='u3@example.com',
                phone='+256700000001', password='Pass123!',
            )

    def test_email_uniqueness(self):
        with self.assertRaises(Exception):
            User.objects.create_user(
                username='u4', email='test@example.com',
                phone='+256700000003', password='Pass123!',
            )

    def test_is_phone_verified_default_false(self):
        self.assertFalse(self.user.is_phone_verified)

    def test_is_email_verified_default_false(self):
        self.assertFalse(self.user.is_email_verified)

    def test_valid_roles(self):
        valid_roles = ['admin', 'landlord', 'tenant']
        for role in valid_roles:
            self.assertIn(role, [r[0] for r in User.ROLES])


class UserProfileModelTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            username='profileuser', email='profile@example.com',
            phone='+256700000010', password='Pass123!',
        )
        self.profile = UserProfile.objects.create(user=self.user)

    def test_str(self):
        self.assertEqual(str(self.profile), 'profile@example.com Profile')

    def test_default_country(self):
        self.assertEqual(self.profile.country, 'Uganda')

    def test_one_to_one_relation(self):
        self.assertEqual(self.user.profile, self.profile)


class PhoneVerificationModelTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            username='phoneuser', email='phone@example.com',
            phone='+256700000020', password='Pass123!',
        )

    def test_str(self):
        v = PhoneVerification.objects.create(
            user=self.user,
            code='123456',
            expires_at=timezone.now() + timedelta(minutes=10),
        )
        self.assertIn(self.user.phone, str(v))

    def test_default_is_used_false(self):
        v = PhoneVerification.objects.create(
            user=self.user,
            code='654321',
            expires_at=timezone.now() + timedelta(minutes=10),
        )
        self.assertFalse(v.is_used)


class EmailVerificationModelTest(TestCase):
    def setUp(self):
        self.user = User.objects.create_user(
            username='emailuser', email='emailv@example.com',
            phone='+256700000030', password='Pass123!',
        )

    def test_str(self):
        v = EmailVerification.objects.create(
            user=self.user,
            expires_at=timezone.now() + timedelta(hours=24),
        )
        self.assertIn(self.user.email, str(v))

    def test_token_auto_generated(self):
        v = EmailVerification.objects.create(
            user=self.user,
            expires_at=timezone.now() + timedelta(hours=24),
        )
        self.assertIsNotNone(v.token)

    def test_default_is_used_false(self):
        v = EmailVerification.objects.create(
            user=self.user,
            expires_at=timezone.now() + timedelta(hours=24),
        )
        self.assertFalse(v.is_used)


class UserRegistrationAPITest(APITestCase):
    url = '/api/auth/register/'

    def _payload(self, **overrides):
        data = {
            'email': 'newuser@example.com',
            'phone': '+256700000099',
            'first_name': 'New',
            'last_name': 'User',
            'role': 'tenant',
            'password': 'StrongPass123!',
            'password_confirm': 'StrongPass123!',
        }
        data.update(overrides)
        return data

    def test_register_success(self):
        response = self.client.post(self.url, self._payload(), format='json')
        self.assertIn(response.status_code, [status.HTTP_200_OK, status.HTTP_201_CREATED])
        self.assertIn('tokens', response.data)

    def test_register_password_mismatch(self):
        response = self.client.post(
            self.url, self._payload(password_confirm='WrongPass!'), format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_register_duplicate_email(self):
        self.client.post(self.url, self._payload(), format='json')
        response = self.client.post(
            self.url, self._payload(phone='+256700000098'), format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_register_invalid_phone(self):
        response = self.client.post(
            self.url, self._payload(phone='0700000099'), format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class UserLoginAPITest(APITestCase):
    url = '/api/auth/login/'

    def setUp(self):
        User.objects.create_user(
            username='loginuser', email='login@example.com',
            phone='+256700000050', password='StrongPass123!',
        )

    def test_login_success(self):
        response = self.client.post(
            self.url, {'email': 'login@example.com', 'password': 'StrongPass123!'}, format='json'
        )
        self.assertIn(response.status_code, [status.HTTP_200_OK, status.HTTP_201_CREATED])
        self.assertIn('tokens', response.data)

    def test_login_wrong_password(self):
        response = self.client.post(
            self.url, {'email': 'login@example.com', 'password': 'WrongPass!'}, format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_login_nonexistent_user(self):
        response = self.client.post(
            self.url, {'email': 'ghost@example.com', 'password': 'Pass123!'}, format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
