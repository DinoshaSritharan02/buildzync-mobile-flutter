import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/constants/api_endpoints.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/core/network/dio_client.dart';
import 'package:buildzync_mobile_flutter/core/network/error_interceptor.dart';

void main() {
  group('Dio Client & Error Interceptor Tests', () {
    test('dioProvider configures BaseOptions and interceptors', () {
      final container = ProviderContainer();
      final dio = container.read(dioProvider);

      expect(dio.options.baseUrl, ApiEndpoints.defaultBaseUrl);
      expect(dio.options.connectTimeout, const Duration(seconds: 15));
      expect(dio.options.headers['Accept'], 'application/json');
      expect(dio.options.headers['Content-Type'], 'application/json');
      expect(dio.interceptors.any((i) => i is ErrorInterceptor), isTrue);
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
  });
}

class ErrorInterceptorHandlerWrapper extends ErrorInterceptorHandler {
  final void Function(DioException error) onNextCallback;

  ErrorInterceptorHandlerWrapper(this.onNextCallback);

  @override
  void next(DioException err) {
    onNextCallback(err);
  }
}
