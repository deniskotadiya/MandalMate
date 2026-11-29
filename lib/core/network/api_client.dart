import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_endpoints.dart';

class ApiClient {
  ApiClient({String? baseUrl})
      : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? ApiEndpoints.baseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        ) {
    _initInterceptors();
  }

  final Dio dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  void _initInterceptors() {
    _storage.read(key: 'custom_base_url').then((custom) {
      if (custom != null && custom.isNotEmpty) {
        dio.options.baseUrl = custom;
      }
    });

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final customUrl = await _storage.read(key: 'custom_base_url');
          if (customUrl != null && customUrl.isNotEmpty && options.baseUrl != customUrl) {
            options.baseUrl = customUrl;
            dio.options.baseUrl = customUrl;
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

          if (isConnError && !alreadyRetried) {
            final currentBase = dio.options.baseUrl;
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
      dio.options.baseUrl = clean;
      await _storage.write(key: 'custom_base_url', value: clean);
    }
  }

  String get currentBaseUrl => dio.options.baseUrl;
}
