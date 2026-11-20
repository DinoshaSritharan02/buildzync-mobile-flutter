import 'package:dio/dio.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/errors/problem_details.dart';

/// Remote data source communicating with Dev1 backend authentication endpoints (API v2.4).
class AuthRemoteDataSource {
  final Dio _dio;

  AuthRemoteDataSource(this._dio);

  /// POST /v1/auth/google/attempts
  Future<Map<String, dynamic>> createGoogleAttempt({
    required String clientPlatform,
    String? returnRoute,
    String requestedCategory = 'OWNER',
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authGoogleAttempts,
        data: {
          'clientPlatform': clientPlatform,
          'returnRoute': ?returnRoute,
          'requestedCategory': requestedCategory,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/google/exchange
  Future<Map<String, dynamic>> exchangeGoogleProof({
    required String attemptId,
    required String state,
    required String clientPlatform,
    required Map<String, dynamic> proof,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authGoogleExchange,
        data: {
          'attemptId': attemptId,
          'state': state,
          'clientPlatform': clientPlatform,
          'proof': proof,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/google/onboarding/complete
  Future<Map<String, dynamic>> completeGoogleOnboarding({
    required String onboardingTicket,
    required String userCategory,
    required Map<String, dynamic> profile,
    required String consentVersion,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authGoogleOnboarding,
        data: {
          'onboardingTicket': onboardingTicket,
          'userCategory': userCategory,
          'profile': profile,
          'consentVersion': consentVersion,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/sign-in
  Future<Map<String, dynamic>> signInWithCredentials({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authSignIn,
        data: {
          'email': email,
          'password': password,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/session/refresh
  Future<Map<String, dynamic>> refreshSession({
    required String refreshToken,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authSessionRefresh,
        data: {
          'refreshToken': refreshToken,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/sign-out
  Future<void> signOut({required String accessToken}) async {
    try {
      await _dio.post(
        ApiEndpoints.authSignOut,
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      // Best-effort sign-out; log and allow local purge
      throw _mapDioError(e);
    }
  }

  ApiException _mapDioError(DioException e) {
    if (e.error is ApiException) {
      return e.error as ApiException;
    }
    return ApiException(
      ProblemDetails(
        type: 'urn:buildzync:error:network',
        title: 'Network Communication Error',
        status: e.response?.statusCode ?? 503,
        detail: e.message ?? 'Failed to reach BuildZync identity service.',
      ),
    );
  }
}
