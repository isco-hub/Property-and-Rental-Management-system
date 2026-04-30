import 'package:flutter_test/flutter_test.dart';
import 'package:nyumbahub/core/models/user.dart';
import 'package:nyumbahub/core/providers/auth_provider.dart';

User _makeUser({String role = 'tenant'}) => User.fromJson({
      'id': '1',
      'email': 'u@example.com',
      'phone': '+256700000001',
      'first_name': 'A',
      'last_name': 'B',
      'full_name': 'A B',
      'role': role,
      'is_phone_verified': false,
      'is_email_verified': false,
    });

void main() {
  group('AuthState', () {
    test('initial state is unauthenticated', () {
      final state = AuthState();
      expect(state.isLoggedIn, false);
      expect(state.isAuthenticated, false);
      expect(state.user, isNull);
      expect(state.isLoading, false);
      expect(state.error, isNull);
    });

    test('isLoggedIn true when user is set', () {
      final state = AuthState(user: _makeUser(), role: 'tenant');
      expect(state.isLoggedIn, true);
    });

    test('isTenant true for tenant role', () {
      final state = AuthState(user: _makeUser(), role: 'tenant');
      expect(state.isTenant, true);
      expect(state.isLandlord, false);
      expect(state.isAdmin, false);
    });

    test('isLandlord true for landlord role', () {
      final state = AuthState(user: _makeUser(role: 'landlord'), role: 'landlord');
      expect(state.isLandlord, true);
      expect(state.isTenant, false);
      expect(state.isAdmin, false);
    });

    test('isAdmin true for admin role', () {
      final state = AuthState(user: _makeUser(role: 'admin'), role: 'admin');
      expect(state.isAdmin, true);
      expect(state.isLandlord, true); // admin is also landlord
    });

    test('copyWith preserves unchanged fields', () {
      final original = AuthState(user: _makeUser(), role: 'tenant', isLoading: false);
      final updated = original.copyWith(isLoading: true);
      expect(updated.isLoading, true);
      expect(updated.user, original.user);
      expect(updated.role, original.role);
    });

    test('copyWith can clear error with null', () {
      final state = AuthState(error: 'some error');
      final cleared = state.copyWith(error: null);
      expect(cleared.error, isNull);
    });

    test('copyWith preserves error when not specified', () {
      final state = AuthState(error: 'some error');
      final updated = state.copyWith(isLoading: true);
      expect(updated.error, 'some error');
    });
  });
}
