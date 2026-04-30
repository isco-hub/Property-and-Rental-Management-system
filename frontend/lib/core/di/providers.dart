import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';

// Single source of truth for ApiService — used by both auth and app providers
final apiServiceProvider = Provider<ApiService>((ref) => ApiService());
