import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/auth_remote_data_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'HTTP 401 sign in hides Dio diagnostics and uses a short error',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                response: Response(
                  requestOptions: options,
                  statusCode: 401,
                  data: const {
                    'title': 'Authentication rejected',
                    'detail': 'Invalid email address or password.',
                  },
                ),
                type: DioExceptionType.badResponse,
                message: 'RequestOptions.validateStatus threw for HTTP 401',
              ),
            );
          },
        ),
      );

      await expectLater(
        AuthRemoteDataSource(dio).signInWithCredentials(
          email: 'owner@example.com',
          password: 'wrong-password',
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'status', 401)
              .having(
                (error) => error.problemDetails.title,
                'title',
                'Email or password is incorrect.',
              )
              .having((error) => error.problemDetails.detail, 'detail', isNull),
        ),
      );
    },
  );
}
