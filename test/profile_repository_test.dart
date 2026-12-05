import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/core/network/error_interceptor.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/auth_remote_data_source.dart';
import 'package:buildzync_mobile_flutter/features/profile/data/profile_repository.dart';

class _StatusThrowingAdapter implements HttpClientAdapter {
  _StatusThrowingAdapter(this.statusCode, {this.onFetch});

  final int statusCode;
  final void Function(RequestOptions options)? onFetch;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    onFetch?.call(options);
    return ResponseBody.fromString(
      '',
      statusCode,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

void main() {
  group('ProfileRepositoryImpl & Sign-Out Regression Tests', () {
    test(
      'getProfile preserves UnauthorizedException instead of leaking raw Dio 401 text',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:5090'));
        dio.httpClientAdapter = _StatusThrowingAdapter(401);
        dio.interceptors.add(ErrorInterceptor());

        final repo = ProfileRepositoryImpl(dio);

        await expectLater(
          repo.getProfile(),
          throwsA(
            isA<UnauthorizedException>().having(
              formatBuildZyncErrorMessage,
              'formatted message',
              'Session expired or unauthorized. Please sign in again.',
            ),
          ),
        );
      },
    );

    test(
      'AuthRemoteDataSource.signOut marks __bz_retried_401 extra to avoid 401 refresh loops',
      () async {
        RequestOptions? capturedOptions;
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:5090'));
        dio.httpClientAdapter = _StatusThrowingAdapter(
          204,
          onFetch: (options) => capturedOptions = options,
        );

        final dataSource = AuthRemoteDataSource(dio);
        await dataSource.signOut(accessToken: 'expired-token');

        expect(capturedOptions, isNotNull);
        expect(capturedOptions!.extra['__bz_retried_401'], isTrue);
        expect(
          capturedOptions!.headers['Authorization'],
          equals('Bearer expired-token'),
        );
      },
    );
  });
}
