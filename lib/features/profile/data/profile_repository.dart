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
      final response = await _dio.get(ApiEndpoints.me);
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

  ApiException _mapDioError(DioException e) {
    if (e.error is ApiException) {
      return e.error as ApiException;
    }
    return ApiException(
      ProblemDetails(
        type: 'urn:buildzync:error:profile',
        title: 'Profile Error',
        status: e.response?.statusCode ?? 500,
        detail: e.message ?? 'Failed to complete profile request.',
      ),
    );
  }
}
