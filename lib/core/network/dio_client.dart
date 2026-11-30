import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_endpoints.dart';
import '../storage/secure_storage_service.dart';
import 'error_interceptor.dart';

const String _configuredApiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Base URL provider for BuildZync API.
/// Defaults directly to the local dev backend in debug builds (`10.0.2.2:5090`
/// on Android, `localhost:5090` elsewhere) and `https://api.buildzync.com`
/// in release builds unless `--dart-define=API_BASE_URL=...` is passed.
final apiBaseUrlProvider = Provider<String>((ref) {
  if (_configuredApiBaseUrl.trim().isNotEmpty) {
    return _configuredApiBaseUrl.trim();
  }
  if (!kReleaseMode) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5090';
    }
    return 'http://localhost:5090';
  }
  return ApiEndpoints.defaultBaseUrl;
});

/// Automatically injects the stored BuildZync Bearer access token onto
/// authenticated API requests without creating a circular provider dependency.
class AuthTokenInterceptor extends Interceptor {
  final SecureStorageService _storageService;

  static const String _sessionStorageKey = 'buildzync_owner_session';

  AuthTokenInterceptor(this._storageService);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final hasAuthHeader = options.headers.keys.any(
      (k) => k.toLowerCase() == 'authorization',
    );
    final path = options.path;
    final isPublicAuthPath =
        path.contains('/auth/') && !path.endsWith('/auth/sign-out');

    if (!hasAuthHeader && !isPublicAuthPath) {
      try {
        final raw = await _storageService.read(_sessionStorageKey);
        if (raw != null && raw.isNotEmpty) {
          final json = jsonDecode(raw);
          if (json is Map<String, dynamic>) {
            final token = (json['accessToken'] as String?)?.trim();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
        }
      } catch (_) {
        // Ignore storage errors (e.g. headless unit tests without platform plugin)
      }
    }

    handler.next(options);
  }
}

/// Riverpod provider for configuring the shared Dio HTTP Client
final dioProvider = Provider<Dio>((ref) {
  final rawBaseUrl = ref.watch(apiBaseUrlProvider);
  final storageService = ref.watch(secureStorageProvider);

  // Normalize baseUrl: if it ends with /v1 or /v1/, trim it so that paths starting with /v1 don't duplicate to /v1/v1
  String baseUrl = rawBaseUrl;
  if (baseUrl.endsWith('/v1')) {
    baseUrl = baseUrl.substring(0, baseUrl.length - 3);
  } else if (baseUrl.endsWith('/v1/')) {
    baseUrl = baseUrl.substring(0, baseUrl.length - 4);
  }

  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.addAll([
    AuthTokenInterceptor(storageService),
    ErrorInterceptor(),
  ]);

  return dio;
});
