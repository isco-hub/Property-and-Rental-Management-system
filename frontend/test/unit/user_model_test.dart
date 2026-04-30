import 'package:flutter_test/flutter_test.dart';
import 'package:nyumbahub/core/models/user.dart';

void main() {
  group('User.fromJson', () {
    final fullJson = {
      'id': 'abc-123',
      'email': 'john@example.com',
      'phone': '+256700000001',
      'first_name': 'John',
      'last_name': 'Doe',
      'full_name': 'John Doe',
      'role': 'landlord',
      'is_phone_verified': true,
      'is_email_verified': false,
    };

    test('parses all fields correctly', () {
      final user = User.fromJson(fullJson);
      expect(user.id, 'abc-123');
      expect(user.email, 'john@example.com');
      expect(user.phone, '+256700000001');
      expect(user.firstName, 'John');
      expect(user.lastName, 'Doe');
      expect(user.fullName, 'John Doe');
      expect(user.role, 'landlord');
      expect(user.isPhoneVerified, true);
      expect(user.isEmailVerified, false);
    });

    test('defaults role to tenant when missing', () {
      final user = User.fromJson({...fullJson, 'role': null});
      expect(user.role, 'tenant');
    });

    test('defaults booleans to false when missing', () {
      final json = Map<String, dynamic>.from(fullJson)
        ..remove('is_phone_verified')
        ..remove('is_email_verified');
      final user = User.fromJson(json);
      expect(user.isPhoneVerified, false);
      expect(user.isEmailVerified, false);
    });

    test('converts numeric id to string', () {
      final user = User.fromJson({...fullJson, 'id': 42});
      expect(user.id, '42');
    });

    test('defaults empty string for missing email', () {
      final json = Map<String, dynamic>.from(fullJson)..remove('email');
      final user = User.fromJson(json);
      expect(user.email, '');
    });
  });
}
