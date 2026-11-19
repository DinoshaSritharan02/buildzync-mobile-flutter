import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/api_endpoints.dart';
import 'error_interceptor.dart';

/// Base URL provider for BuildZync API
final apiBaseUrlProvider = Provider<String>((ref) {
  return ApiEndpoints.defaultBaseUrl;
});

/// Riverpod provider for configuring the shared Dio HTTP Client
final dioProvider = Provider<Dio>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);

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
