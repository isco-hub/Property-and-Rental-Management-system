import '../services/api_service.dart';

class MobileMoneyService {
  final ApiService _apiService;
  MobileMoneyService(this._apiService);

  Future<Map<String, dynamic>> payWithMTNMoMo({required String phoneNumber, required double amount}) async {
    try {
      final data = await _apiService.payWithMTNMoMo(phoneNumber, amount);
      return {'success': true, 'data': data};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> payWithAirtelMoney({required String phoneNumber, required double amount}) async {
    try {
      final data = await _apiService.payWithAirtelMoney(phoneNumber, amount);
      return {'success': true, 'data': data};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}
