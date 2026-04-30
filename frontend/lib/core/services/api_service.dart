import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class ApiService {
  static const String baseUrl = AppConfig.baseUrl;
  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('access_token');
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          final refreshed = await _refreshToken();
          if (refreshed) {
            final prefs = await SharedPreferences.getInstance();
            final token = prefs.getString('access_token');
            error.requestOptions.headers['Authorization'] = 'Bearer $token';
            final response = await _dio.fetch(error.requestOptions);
            handler.resolve(response);
            return;
          }
          // Refresh failed — session was kicked on another device
          await logout();
        }
        handler.next(error);
      },
    ));
  }

  Future<bool> _refreshToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString('refresh_token');
      if (refreshToken == null) return false;
      final response = await _dio.post('/auth/token/refresh/', data: {'refresh': refreshToken});
      await prefs.setString('access_token', response.data['access']);
      return true;
    } catch (_) {
      await logout();
      return false;
    }
  }

  // ── Auth ──────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post('/auth/login/', data: {'email': email, 'password': password});
    final tokens = response.data['tokens'] as Map<String, dynamic>;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', tokens['access']);
    await prefs.setString('refresh_token', tokens['refresh']);
    return response.data;
  }

  Future<Map<String, dynamic>> register(String email, String password,
      String firstName, String lastName,
      {String role = 'tenant', String phone = '', String passwordConfirm = ''}) async {
    final response = await _dio.post('/auth/register/', data: {
      'email': email,
      'password': password,
      'password_confirm': passwordConfirm,
      'first_name': firstName,
      'last_name': lastName,
      'role': role,
      'phone': phone,
    });
    final tokens = response.data['tokens'] as Map<String, dynamic>;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', tokens['access']);
    await prefs.setString('refresh_token', tokens['refresh']);
    return response.data;
  }

  Future<Map<String, dynamic>> getMe() async {
    final response = await _dio.get('/auth/me/');
    return response.data;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response = await _dio.patch('/auth/me/', data: data);
    return response.data;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token') != null;
  }

  // ── Analytics ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDashboardStats() async {
    final response = await _dio.get('/analytics/dashboard/');
    return response.data as Map<String, dynamic>;
  }

  // ── Properties ────────────────────────────────────────────────────────────

  Future<List<dynamic>> getProperties() async {
    final response = await _dio.get('/properties/properties/');
    final data = response.data;
    return data is Map ? (data['results'] ?? []) : data;
  }

  Future<Map<String, dynamic>> createProperty(Map<String, dynamic> data) async {
    final response = await _dio.post('/properties/properties/', data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> updateProperty(String id, Map<String, dynamic> data) async {
    final response = await _dio.patch('/properties/properties/$id/', data: data);
    return response.data;
  }

  Future<void> deleteProperty(String id) async {
    await _dio.delete('/properties/properties/$id/');
  }

  Future<List<dynamic>> getUnits({String? propertyId}) async {
    final params = propertyId != null ? {'property': propertyId} : null;
    final response = await _dio.get('/properties/units/', queryParameters: params);
    final data = response.data;
    return data is Map ? (data['results'] ?? []) : data;
  }

  Future<Map<String, dynamic>> createUnit(Map<String, dynamic> data) async {
    final response = await _dio.post('/properties/units/', data: data);
    return response.data;
  }

  // ── Tenants ───────────────────────────────────────────────────────────────

  Future<List<dynamic>> getTenants() async {
    final response = await _dio.get('/tenants/tenants/');
    final data = response.data;
    return data is Map ? (data['results'] ?? []) : data;
  }

  Future<Map<String, dynamic>> assignTenant(Map<String, dynamic> data) async {
    final response = await _dio.post('/tenants/tenants/assign/', data: data);
    return response.data;
  }

  Future<void> deleteTenant(String id) async {
    await _dio.delete('/tenants/tenants/$id/');
  }

  Future<Map<String, dynamic>> updateTenant(String id, Map<String, dynamic> data) async {
    final response = await _dio.patch('/tenants/tenants/$id/', data: data);
    return response.data;
  }

  Future<List<dynamic>> getLeases() async {
    final response = await _dio.get('/tenants/leases/');
    final data = response.data;
    return data is Map ? (data['results'] ?? []) : data;
  }

  Future<Map<String, dynamic>> createLease(Map<String, dynamic> data) async {
    final response = await _dio.post('/tenants/leases/', data: data);
    return response.data;
  }

  // ── Billing ───────────────────────────────────────────────────────────────

  Future<List<dynamic>> getInvoices() async {
    final response = await _dio.get('/billing/invoices/');
    final data = response.data;
    return data is Map ? (data['results'] ?? []) : data;
  }

  Future<List<dynamic>> getPayments() async {
    final response = await _dio.get('/payments/');
    final data = response.data;
    return data is Map ? (data['results'] ?? []) : data;
  }

  Future<Map<String, dynamic>> createPayment(Map<String, dynamic> data) async {
    final response = await _dio.post('/payments/', data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> createInvoice(Map<String, dynamic> data) async {
    final response = await _dio.post('/billing/invoices/', data: data);
    return response.data;
  }

  Future<Map<String, dynamic>> markInvoicePaid(int id) async {
    final response = await _dio.patch('/billing/invoices/$id/', data: {'status': 'paid'});
    return response.data;
  }

  Future<Map<String, dynamic>> triggerInvoices() async {
    final response = await _dio.post('/billing/trigger-invoices/');
    return response.data;
  }

  // ── Notifications ─────────────────────────────────────────────────────────

  Future<List<dynamic>> getNotifications() async {
    final response = await _dio.get('/notifications/notifications/');
    final data = response.data;
    return data is Map ? (data['results'] ?? []) : data;
  }

  Future<void> markNotificationRead(int id) async {
    await _dio.post('/notifications/notifications/$id/mark_read/');
  }

  Future<void> markAllNotificationsRead() async {
    await _dio.post('/notifications/notifications/mark_all_read/');
  }

  Future<int> getUnreadNotificationCount() async {
    final response = await _dio.get('/notifications/notifications/unread_count/');
    return response.data['count'] as int;
  }

  // ── Maintenance ───────────────────────────────────────────────────────────

  Future<List<dynamic>> getMaintenanceRequests() async {
    final response = await _dio.get('/maintenance/requests/');
    final data = response.data;
    return data is Map ? (data['results'] ?? []) : data;
  }

  Future<Map<String, dynamic>> createMaintenanceRequest(Map<String, dynamic> data) async {
    final response = await _dio.post('/maintenance/requests/', data: data);
    return response.data;
  }

  Future<void> resolveMaintenanceRequest(int id) async {
    await _dio.post('/maintenance/requests/$id/resolve/');
  }

  Future<Map<String, dynamic>> updateMaintenanceRequest(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch('/maintenance/requests/$id/', data: data);
    return response.data;
  }

  Future<void> deleteMaintenanceRequest(int id) async {
    await _dio.delete('/maintenance/requests/$id/');
  }

  // ── Mobile Money ──────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> payWithMTNMoMo(String phone, double amount,
      {int? invoiceId, String? leaseId}) async {
    final response = await _dio.post('/payments/mtn-momo/', data: {
      'phone_number': phone,
      'amount': amount,
      if (invoiceId != null) 'invoice_id': invoiceId,
      if (leaseId != null) 'lease_id': leaseId,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> payWithAirtelMoney(String phone, double amount,
      {int? invoiceId, String? leaseId}) async {
    final response = await _dio.post('/payments/airtel-money/', data: {
      'phone_number': phone,
      'amount': amount,
      if (invoiceId != null) 'invoice_id': invoiceId,
      if (leaseId != null) 'lease_id': leaseId,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> checkPaymentStatus(String referenceId) async {
    final response = await _dio.get('/payments/status/$referenceId/');
    return response.data;
  }
}
