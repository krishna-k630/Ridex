import 'package:dio/dio.dart';

import '../config/env_config.dart';

/// Dio-based REST client for RideX backend integration.
class ApiClient {
  ApiClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: _normalizeBase(EnvConfig.apiBaseUrl),
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 20),
                headers: {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                  if (EnvConfig.isNgrokHost)
                    EnvConfig.ngrokSkipBrowserWarningHeader: 'true',
                },
              ),
            );

  final Dio _dio;

  Dio get dio => _dio;

  static String _normalizeBase(String url) {
    final String trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  void setAuthToken(String? token) {
    if (token == null || token.isEmpty) {
      _dio.options.headers.remove('Authorization');
      return;
    }
    _dio.options.headers['Authorization'] = 'Bearer $token';
  }
}
