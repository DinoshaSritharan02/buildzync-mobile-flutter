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

/// Fake implementation of [ProfileRepository] for unit/widget testing.
class FakeProfileRepository implements ProfileRepository {
  UserProfile _profile;

  FakeProfileRepository({UserProfile? initialProfile})
      : _profile = initialProfile ??
            const UserProfile(
              userId: 'user-owner-colombo-001',
              email: 'sunil.perera@buildzync.lk',
              name: 'Sunil Perera',
              phone: '+94771234567',
              district: 'Colombo',
              preferredLocale: 'en',
            );

  @override
  Future<UserProfile> getProfile() async {
    await Future<void>.value();
    return _profile;
  }

  @override
  Future<UserProfile> updateProfile({
    required String name,
    String? phone,
    String? district,
    String? preferredLocale,
  }) async {
    await Future<void>.value();
    _profile = _profile.copyWith(
      name: name,
      phone: phone,
      district: district,
      preferredLocale: preferredLocale,
    );
    return _profile;
  }
}
