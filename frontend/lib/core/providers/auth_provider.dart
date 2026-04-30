import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../di/providers.dart';

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(apiServiceProvider));
});

class AuthState {
  final User? user;
  final String role; // 'tenant' | 'landlord' | 'admin'
  final bool isLoading;
  final String? error;

  AuthState({
    this.user,
    this.role = 'tenant',
    this.isLoading = false,
    this.error,
  });

  static const _keep = Object();

  AuthState copyWith({
    User? user,
    String? role,
    bool? isLoading,
    Object? error = _keep,
  }) {
    return AuthState(
      user: user ?? this.user,
      role: role ?? this.role,
      isLoading: isLoading ?? this.isLoading,
      error: error == _keep ? this.error : error as String?,
    );
  }

  bool get isLoggedIn => user != null;
  bool get isAuthenticated => user != null;
  bool get isAdmin => role == 'admin';
  bool get isLandlord => role == 'landlord' || role == 'admin';
  bool get isTenant => role == 'tenant';
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _apiService;

  AuthNotifier(this._apiService) : super(AuthState()) {
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    try {
      final isLoggedIn = await _apiService.isLoggedIn();
      if (isLoggedIn) {
        final response = await _apiService.getMe();
        // me_view returns { success, data: {...} }
        final userData = (response['data'] ?? response) as Map<String, dynamic>;
        state = state.copyWith(
          user: User.fromJson(userData),
          role: (userData['role'] as String?) ?? 'tenant',
        );
      }
    } catch (_) {
      await _apiService.logout();
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiService.login(email, password);
      final userData = response['user'] as Map<String, dynamic>;
      state = state.copyWith(
        user: User.fromJson(userData),
        role: (userData['role'] as String?) ?? 'tenant',
        isLoading: false,
      );
      return true;
    } catch (e) {
      final msg = e.toString();
      String friendly;
      if (msg.contains('401')) friendly = 'Invalid email or password.';
      else if (msg.contains('429')) friendly = 'Too many attempts. Try again in 5 minutes.';
      else if (msg.contains('SocketException') || msg.contains('connection')) friendly = 'Cannot connect to server. Make sure the backend is running.';
      else friendly = 'Login failed. Please try again.';
      state = state.copyWith(isLoading: false, error: friendly);
      return false;
    }
  }

  Future<bool> register(String email, String password, String firstName, String lastName, String role, {String phone = '', String passwordConfirm = ''}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiService.register(email, password, firstName, lastName,
          role: role, phone: phone, passwordConfirm: passwordConfirm);
      final userData = response['user'] as Map<String, dynamic>;
      state = state.copyWith(
        user: User.fromJson(userData),
        role: (userData['role'] as String?) ?? 'tenant',
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    await _apiService.logout();
    state = AuthState();
  }

  void clearError() {
    state = AuthState(
      user: state.user,
      role: state.role,
      isLoading: state.isLoading,
      error: null,
    );
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiService.updateProfile(data);
      // me_view returns { success, data: {...} }
      final userData = (response['data'] ?? response) as Map<String, dynamic>;
      state = state.copyWith(user: User.fromJson(userData), isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}