import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_endpoints.dart';
import 'error_interceptor.dart';

/// Base URL provider for BuildZync API. Override locally via `--dart-define=API_BASE_URL=http://10.0.2.2:5090`.
final apiBaseUrlProvider = Provider<String>((ref) {
  return const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: ApiEndpoints.defaultBaseUrl,
  );
});

/// Riverpod provider for configuring the shared Dio HTTP Client
final dioProvider = Provider<Dio>((ref) {
  final rawBaseUrl = ref.watch(apiBaseUrlProvider);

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
    ErrorInterceptor(),
  ]);

  return dio;
});
