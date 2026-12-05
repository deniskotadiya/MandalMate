import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_endpoints.dart';

class ApiClient {
  final Dio dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final bool _hasExplicitBaseUrl;
  String? _sessionCandidateUrl;

  ApiClient({String? baseUrl})
      : _hasExplicitBaseUrl = baseUrl != null,
        dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? ApiEndpoints.baseUrl,
            connectTimeout: const Duration(seconds: 60),
            receiveTimeout: const Duration(seconds: 60),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        ) {
    _initInterceptors();
  }

  void _initInterceptors() {
    if (!_hasExplicitBaseUrl) {
      _storage.read(key: 'custom_base_url').then((custom) {
        if (_shouldUseCustomUrl(custom)) {
          dio.options.baseUrl = custom!;
        }
      });
    }

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (!_hasExplicitBaseUrl && _sessionCandidateUrl == null) {
            final customUrl = await _storage.read(key: 'custom_base_url');
            if (_shouldUseCustomUrl(customUrl) && options.baseUrl != customUrl) {
              options.baseUrl = customUrl!;
              dio.options.baseUrl = customUrl;
            }
          }
          final token = await _storage.read(key: 'auth_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          final isConnError = error.type == DioExceptionType.connectionError ||
              error.type == DioExceptionType.connectionTimeout ||
              error.error is SocketException ||
              error.message?.toLowerCase().contains('socketexception') == true ||
              error.message?.toLowerCase().contains('no route to host') == true ||
              error.message?.toLowerCase().contains('connection refused') == true;
          final alreadyRetried =
              error.requestOptions.extra['candidate_retried'] == true;
          final reqScheme =
              Uri.tryParse(error.requestOptions.baseUrl)?.scheme.toLowerCase();

          if (isConnError && !alreadyRetried && reqScheme != 'https') {
            final currentBase = error.requestOptions.baseUrl;
            for (final candidate in ApiEndpoints.candidateBaseUrls) {
              if (candidate == currentBase) continue;
              try {
                final retryDio = Dio(
                  BaseOptions(
                    baseUrl: candidate,
                    connectTimeout: const Duration(seconds: 3),
                    receiveTimeout: const Duration(seconds: 4),
                    headers: error.requestOptions.headers,
                  ),
                );

                final response = await retryDio.request(
                  error.requestOptions.path,
                  data: error.requestOptions.data,
                  queryParameters: error.requestOptions.queryParameters,
                  options: Options(
                    method: error.requestOptions.method,
                    extra: {
                      ...error.requestOptions.extra,
                      'candidate_retried': true,
                    },
                  ),
                );

                // Succeeded! Lock in candidate as current baseUrl for future calls
                _sessionCandidateUrl = candidate;
                dio.options.baseUrl = candidate;
                return handler.resolve(response);
              } catch (_) {
                // Try next candidate URL
              }
            }
          }

          return handler.next(error);
        },
      ),
    );
  }

  bool _shouldUseCustomUrl(String? customUrl) {
    if (customUrl == null || customUrl.isEmpty) return false;
    final defaultIsHttps =
        Uri.tryParse(ApiEndpoints.baseUrl)?.scheme.toLowerCase() == 'https';
    final customScheme = Uri.tryParse(customUrl)?.scheme.toLowerCase();
    // Ignore stale local http:// overrides when the app is configured for production HTTPS
    if (defaultIsHttps && customScheme != 'https') {
      return false;
    }
    return true;
  }

  Future<void> resetBaseUrl() async {
    _sessionCandidateUrl = null;
    dio.options.baseUrl = ApiEndpoints.baseUrl;
    await _storage.delete(key: 'custom_base_url');
  }

  Future<void> saveAuthToken(String token) async {
    await _storage.write(key: 'auth_token', value: token);
  }

  Future<void> clearAuthToken() async {
    await _storage.delete(key: 'auth_token');
  }

  Future<String?> getAuthToken() async {
    return await _storage.read(key: 'auth_token');
  }

  Future<void> setBaseUrl(String url) async {
    final clean = url.trim();
    if (clean.isNotEmpty) {
      _sessionCandidateUrl = clean;
      dio.options.baseUrl = clean;
      await _storage.write(key: 'custom_base_url', value: clean);
    }
  }

  String get currentBaseUrl => dio.options.baseUrl;
}
