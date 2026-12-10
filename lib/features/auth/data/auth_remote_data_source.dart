import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/errors/problem_details.dart';

/// Remote data source communicating with Dev1 backend authentication endpoints (API v2.4).
class AuthRemoteDataSource {
  final Dio _dio;

  AuthRemoteDataSource(this._dio);

  /// GET /v1/auth/google/config
  Future<Map<String, dynamic>> fetchGoogleClientConfig() async {
    try {
      final response = await _dio.get(ApiEndpoints.authGoogleConfig);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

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
    bool replaceOldestSession = false,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authGoogleExchange,
        data: {
          'attemptId': attemptId,
          'state': state,
          'clientPlatform': clientPlatform,
          'proof': proof,
          if (replaceOldestSession) 'replaceOldestSession': true,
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
    String? password,
  }) async {
    try {
      final trimmedPassword = password?.trim();
      final response = await _dio.post(
        ApiEndpoints.authGoogleOnboarding,
        data: {
          'onboardingTicket': onboardingTicket,
          'userCategory': userCategory,
          'profile': profile,
          'consentVersion': consentVersion,
          if (trimmedPassword != null && trimmedPassword.isNotEmpty)
            'password': trimmedPassword,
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
    bool replaceOldestSession = false,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authSignIn,
        data: {
          'email': email,
          'password': password,
          'clientPlatform': 'FlutterOwner',
          if (replaceOldestSession) 'replaceOldestSession': true,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        final raw = e.response?.data;
        String? googleGuidance;
        if (raw is Map<String, dynamic>) {
          final candidate = raw['detail'] ?? raw['error'] ?? raw['message'];
          if (candidate is String &&
              candidate.toLowerCase().contains('google')) {
            googleGuidance = candidate.trim();
          }
        }
        throw ApiException(
          googleGuidance != null
              ? ProblemDetails(
                  title: googleGuidance,
                  detail: googleGuidance,
                  status: 401,
                )
              : const ProblemDetails(
                  title: 'Email or password is incorrect.',
                  status: 401,
                ),
        );
      }
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/owner/register
  Future<Map<String, dynamic>> registerOwnerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? district,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authOwnerRegister,
        data: {
          'fullName': fullName,
          'email': email,
          'password': password,
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          if (district != null && district.trim().isNotEmpty)
            'district': district.trim(),
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/owner/resend-otp
  Future<Map<String, dynamic>> resendOwnerOtp({required String email}) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authOwnerResendOtp,
        data: {'email': email},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/mfa/verify
  Future<Map<String, dynamic>> verifyOwnerOtp({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authMfaVerify,
        data: {'email': email, 'code': code, 'clientPlatform': 'FlutterOwner'},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/recovery/start
  Future<Map<String, dynamic>> startPasswordRecovery({
    required String email,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authRecoveryStart,
        data: {'email': email},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/recovery/verify
  Future<Map<String, dynamic>> verifyPasswordRecovery({
    required String email,
    required String code,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authRecoveryVerify,
        data: {'email': email, 'code': code},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// POST /v1/auth/recovery/complete
  Future<Map<String, dynamic>> completePasswordRecovery({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.authRecoveryComplete,
        data: {'email': email, 'code': code, 'newPassword': newPassword},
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
        data: {'refreshToken': refreshToken},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  /// GET /v1/me/sessions — lightweight server check confirming the stored
  /// Bearer token is still accepted by the active backend instance.
  Future<bool> verifyActiveSession({required String accessToken}) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.meSessions,
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
          extra: const {'__bz_retried_401': true},
        ),
      );
      return (response.statusCode ?? 200) < 400;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 401 || code == 403 || e.error is UnauthorizedException) {
        return false;
      }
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
          sendTimeout: const Duration(seconds: 3),
          receiveTimeout: const Duration(seconds: 3),
          // Never enter a 401 refresh-retry loop while revoking a session.
          extra: const {'__bz_retried_401': true},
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
    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      return ApiException(
        ProblemDetails.fromJson(data, fallbackStatusCode: status),
      );
    }
    if (status != null) {
      return ApiException(
        ProblemDetails(
          title: status >= 500
              ? 'Service unavailable'
              : 'Request could not be completed',
          status: status,
          detail: status >= 500
              ? 'Please try again shortly.'
              : 'Please check your details and try again.',
        ),
      );
    }
    return ApiException(
      const ProblemDetails(
        type: 'urn:buildzync:error:network',
        title: 'Connection problem',
        status: 503,
        detail: 'Check your connection and try again.',
      ),
    );
  }
}
