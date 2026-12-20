import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_endpoints.dart';
import '../storage/secure_storage_service.dart';
import 'error_interceptor.dart';

const String _configuredApiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Base URL provider for BuildZync API.
/// Use `--dart-define=API_BASE_URL=...` to point a device at a reachable API.
/// Android emulators reach the host machine through 10.0.2.2; other platforms
/// use localhost for local development.
final apiBaseUrlProvider = Provider<String>((ref) {
  if (_configuredApiBaseUrl.trim().isNotEmpty) {
    return _configuredApiBaseUrl.trim();
  }
  if (kDebugMode && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:5090';
  }
  return ApiEndpoints.defaultBaseUrl;
});

/// Monotonic signal incremented whenever an authenticated API request receives
/// an unrecoverable 401 Unauthorized, allowing [AuthNotifier] to immediately
/// transition the UI back to Guest ([AuthUnauthenticated]) without circular imports.
class SessionExpiredSignalNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void notifySessionExpired() {
    state = state + 1;
  }
}

final sessionExpiredSignalProvider =
    NotifierProvider<SessionExpiredSignalNotifier, int>(
  SessionExpiredSignalNotifier.new,
);

/// Automatically injects the stored BuildZync Bearer access token onto
/// authenticated API requests, attempts a single silent refresh on 401, and
/// purges dead credentials if refresh fails so the app never stays stuck in a
/// fake logged-in state without backend access.
class AuthTokenInterceptor extends Interceptor {
  final SecureStorageService _storageService;
  final String? baseUrl;
  final VoidCallback? onSessionInvalidated;
  final Dio? refreshDioOverride;

  static const String _sessionStorageKey = 'buildzync_owner_session';
  static const String _retriedExtraKey = '__bz_retried_401';

  Future<({Map<String, dynamic>? session, bool definitiveAuthFailure})>?
      _refreshInFlight;

  AuthTokenInterceptor(
    this._storageService, {
    this.baseUrl,
    this.onSessionInvalidated,
    this.refreshDioOverride,
  });

  bool _isPublicAuthPath(String path) =>
      path.contains('/auth/') && !path.endsWith('/auth/sign-out');

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final hasAuthHeader = options.headers.keys.any(
      (k) => k.toLowerCase() == 'authorization',
    );
    final path = options.path;

    if (!hasAuthHeader && !_isPublicAuthPath(path)) {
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

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final options = err.requestOptions;

    if (statusCode != 401 || _isPublicAuthPath(options.path)) {
      handler.next(err);
      return;
    }

    final alreadyRetried = options.extra[_retriedExtraKey] == true;
    var definitiveAuthFailure = alreadyRetried;
    if (!alreadyRetried) {
      final refreshOutcome = await _tryRefreshStoredSession();
      final newToken =
          (refreshOutcome.session?['accessToken'] as String?)?.trim();
      if (newToken != null && newToken.isNotEmpty) {
        try {
          final retryDio = refreshDioOverride ??
              Dio(
                BaseOptions(
                  baseUrl: baseUrl ?? options.baseUrl,
                  connectTimeout: options.connectTimeout,
                  receiveTimeout: options.receiveTimeout,
                  sendTimeout: options.sendTimeout,
                ),
              );
          final retryHeaders = Map<String, dynamic>.from(options.headers)
            ..['Authorization'] = 'Bearer $newToken';
          final retryResponse = await retryDio.request<dynamic>(
            options.path,
            data: options.data,
            queryParameters: options.queryParameters,
            cancelToken: options.cancelToken,
            onReceiveProgress: options.onReceiveProgress,
            onSendProgress: options.onSendProgress,
            options: Options(
              method: options.method,
              headers: retryHeaders,
              responseType: options.responseType,
              contentType: options.contentType,
              extra: <String, dynamic>{
                ...options.extra,
                _retriedExtraKey: true,
              },
            ),
          );
          handler.resolve(retryResponse);
          return;
        } on DioException catch (retryErr) {
          if (retryErr.response?.statusCode != 401) {
            handler.next(retryErr);
            return;
          }
          definitiveAuthFailure = true;
        } catch (_) {
          // Transient error retrying request — keep stored session intact
          handler.next(err);
          return;
        }
      } else {
        definitiveAuthFailure = refreshOutcome.definitiveAuthFailure;
      }
    }

    // Only purge stored credentials and sign out on definitive 401/403 auth rejection.
    // Transient timeouts / Render cold starts / 5xx errors must NOT log the user out.
    if (definitiveAuthFailure) {
      try {
        await _storageService.delete(_sessionStorageKey);
      } catch (_) {}
      onSessionInvalidated?.call();
    }
    handler.next(err);
  }

  Future<({Map<String, dynamic>? session, bool definitiveAuthFailure})>
      _tryRefreshStoredSession() {
    final active = _refreshInFlight;
    if (active != null) return active;

    final future = _performStoredRefresh();
    _refreshInFlight = future;
    return future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
  }

  Future<({Map<String, dynamic>? session, bool definitiveAuthFailure})>
      _performStoredRefresh() async {
    try {
      final raw = await _storageService.read(_sessionStorageKey);
      if (raw == null || raw.isEmpty) {
        return (session: null, definitiveAuthFailure: true);
      }
      final existing = jsonDecode(raw);
      if (existing is! Map<String, dynamic>) {
        return (session: null, definitiveAuthFailure: true);
      }

      final refreshToken = (existing['refreshToken'] as String?)?.trim();
      if (refreshToken == null || refreshToken.isEmpty) {
        return (session: null, definitiveAuthFailure: true);
      }

      final client = refreshDioOverride ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl ?? ApiEndpoints.defaultBaseUrl,
              connectTimeout: const Duration(seconds: 45),
              receiveTimeout: const Duration(seconds: 45),
              sendTimeout: const Duration(seconds: 45),
              headers: const {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
            ),
          );

      final response = await client.post<dynamic>(
        ApiEndpoints.authSessionRefresh,
        data: {'refreshToken': refreshToken},
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        return (session: null, definitiveAuthFailure: false);
      }

      final newAccess = (body['accessToken'] as String?)?.trim();
      final newExpires = (body['expiresAt'] as String?)?.trim();
      if (newAccess == null ||
          newAccess.isEmpty ||
          newExpires == null ||
          DateTime.tryParse(newExpires) == null) {
        return (session: null, definitiveAuthFailure: false);
      }

      final merged = <String, dynamic>{
        ...existing,
        ...body,
      };
      await _storageService.write(_sessionStorageKey, jsonEncode(merged));
      return (session: merged, definitiveAuthFailure: false);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final isAuthRejected = code == 401 || code == 403;
      return (session: null, definitiveAuthFailure: isAuthRejected);
    } catch (_) {
      return (session: null, definitiveAuthFailure: false);
    }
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
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.addAll([
    AuthTokenInterceptor(
      storageService,
      baseUrl: baseUrl,
      onSessionInvalidated: () {
        ref.read(sessionExpiredSignalProvider.notifier).notifySessionExpired();
      },
    ),
    ErrorInterceptor(),
  ]);

  return dio;
});
