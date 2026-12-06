import 'package:dio/dio.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/errors/problem_details.dart';
import '../domain/user_profile.dart';

/// Repository interface for Owner Profile operations (OWN-SCR-033, /v1/me).
abstract interface class ProfileRepository {
  Future<UserProfile> getProfile();
  Future<UserProfile> updateProfile({
    required String name,
    String? phone,
    String? district,
    String? preferredLocale,
  });
}

/// Remote implementation of [ProfileRepository] calling BuildZync backend API v2.4.
class ProfileRepositoryImpl implements ProfileRepository {
  final Dio _dio;

  ProfileRepositoryImpl(this._dio);

  @override
  Future<UserProfile> getProfile() async {
    try {
      final response = await _dio.get(
        ApiEndpoints.me,
        options: Options(
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      return UserProfile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<UserProfile> updateProfile({
    required String name,
    String? phone,
    String? district,
    String? preferredLocale,
  }) async {
    try {
      final response = await _dio.patch(
        ApiEndpoints.me,
        data: {
          'name': name,
          'phone': ?phone,
          'district': ?district,
          'preferredLocale': ?preferredLocale,
        },
      );
      return UserProfile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  BuildZyncException _mapDioError(DioException e) {
    final unwrapped = unwrapBuildZyncError(e);
    if (unwrapped is BuildZyncException) {
      return unwrapped;
    }

    final status = e.response?.statusCode;
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      return ApiException(
        ProblemDetails.fromJson(data, fallbackStatusCode: status),
      );
    }

    if (status == 401) {
      return const UnauthorizedException();
    }

    return ApiException(
      ProblemDetails(
        type: 'urn:buildzync:error:profile',
        title: 'Profile Error',
        status: status ?? 500,
        detail: status != null && status >= 500
            ? 'The service is temporarily unavailable. Please try again shortly.'
            : 'Unable to load your profile right now. Please try again.',
      ),
    );
  }
}
