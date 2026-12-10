import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/constants/api_endpoints.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/core/network/dio_client.dart';
import 'package:buildzync_mobile_flutter/core/network/error_interceptor.dart';
import 'package:buildzync_mobile_flutter/core/storage/secure_storage_service.dart';

void main() {
  group('Dio Client & Error Interceptor Tests', () {
    test('dioProvider configures BaseOptions and interceptors', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final dio = container.read(dioProvider);

      final expectedBaseUrl = container.read(apiBaseUrlProvider);
      expect(dio.options.baseUrl, expectedBaseUrl);
      expect(dio.options.connectTimeout, const Duration(seconds: 30));
      expect(dio.options.headers['Accept'], 'application/json');
      expect(dio.options.headers['Content-Type'], 'application/json');
      expect(dio.interceptors.any((i) => i is ErrorInterceptor), isTrue);
    });

    test('Android debug builds target the host machine local API', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(apiBaseUrlProvider), 'http://10.0.2.2:5090');
    });

    test('dioProvider honors explicit API base URL override', () {
      final container = ProviderContainer(
        overrides: [
          apiBaseUrlProvider.overrideWithValue(ApiEndpoints.defaultBaseUrl),
        ],
      );
      addTearDown(container.dispose);
      final dio = container.read(dioProvider);

      expect(dio.options.baseUrl, ApiEndpoints.defaultBaseUrl);
    });

    test('ErrorInterceptor maps 401 response to UnauthorizedException', () {
      final interceptor = ErrorInterceptor();
      final requestOptions = RequestOptions(path: '/test');
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 401,
          data: {
            'title': 'Unauthorized',
            'status': 401,
            'detail': 'Invalid or expired JWT token',
          },
        ),
      );

      bool intercepted = false;

      interceptor.onError(
        error,
        ErrorInterceptorHandlerWrapper((e) {
          intercepted = true;
          expect(e.error, isA<UnauthorizedException>());
          expect((e.error as UnauthorizedException).message, 'Invalid or expired JWT token');
        }),
      );

      expect(intercepted, isTrue);
    });

    test('ErrorInterceptor maps 403 response to ForbiddenException', () {
      final interceptor = ErrorInterceptor();
      final requestOptions = RequestOptions(path: '/test');
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 403,
          data: {
            'title': 'Forbidden',
            'status': 403,
            'detail': 'Access denied to this project',
          },
        ),
      );

      bool intercepted = false;
      interceptor.onError(
        error,
        ErrorInterceptorHandlerWrapper((e) {
          intercepted = true;
          expect(e.error, isA<ForbiddenException>());
        }),
      );

      expect(intercepted, isTrue);
    });

    test('AuthTokenInterceptor injects Bearer token onto authenticated API calls and skips public auth endpoints', () async {
      final storage = InMemorySecureStorageService();
      await storage.write(
        'buildzync_owner_session',
        jsonEncode({'accessToken': 'jwt-access-xyz'}),
      );
      final interceptor = AuthTokenInterceptor(storage);

      final meOptions = RequestOptions(path: ApiEndpoints.me);
      await interceptor.onRequest(meOptions, _RequestInterceptorHandlerWrapper());
      expect(meOptions.headers['Authorization'], 'Bearer jwt-access-xyz');

      final signInOptions = RequestOptions(path: ApiEndpoints.authSignIn);
      await interceptor.onRequest(signInOptions, _RequestInterceptorHandlerWrapper());
      expect(signInOptions.headers['Authorization'], isNull);
    });

    test('ErrorInterceptor maps empty-body 401 response to UnauthorizedException', () {
      final interceptor = ErrorInterceptor();
      final requestOptions = RequestOptions(path: '/v1/owner/projects');
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 401,
          data: null,
        ),
      );

      bool intercepted = false;
      interceptor.onError(
        error,
        ErrorInterceptorHandlerWrapper((e) {
          intercepted = true;
          expect(e.error, isA<UnauthorizedException>());
        }),
      );
      expect(intercepted, isTrue);
    });

    test('AuthTokenInterceptor purges dead session and signals invalidation on unrecoverable 401', () async {
      final storage = InMemorySecureStorageService();
      await storage.write(
        'buildzync_owner_session',
        jsonEncode({'accessToken': 'stale-jwt-token'}),
      );

      int invalidatedCount = 0;
      final interceptor = AuthTokenInterceptor(
        storage,
        onSessionInvalidated: () {
          invalidatedCount++;
        },
      );

      final requestOptions = RequestOptions(path: ApiEndpoints.ownerProjects);
      final error = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: requestOptions,
          statusCode: 401,
        ),
      );

      bool forwarded = false;
      await interceptor.onError(
        error,
        ErrorInterceptorHandlerWrapper((_) {
          forwarded = true;
        }),
      );

      expect(forwarded, isTrue);
      expect(invalidatedCount, 1);
      expect(await storage.read('buildzync_owner_session'), isNull);
    });
  });
}

class _RequestInterceptorHandlerWrapper extends RequestInterceptorHandler {
  @override
  void next(RequestOptions requestOptions) {}
}

class ErrorInterceptorHandlerWrapper extends ErrorInterceptorHandler {
  final void Function(DioException error) onNextCallback;

  ErrorInterceptorHandlerWrapper(this.onNextCallback);

  @override
  void next(DioException err) {
    onNextCallback(err);
  }
}
