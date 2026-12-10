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
    String? avatarAssetId,
  });
  Future<void> changePassword({
    String? currentPassword,
    required String newPassword,
  });
  Future<void> deactivateAccount({
    String? currentPassword,
    String? confirmationText,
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
      final profile = UserProfile.fromJson(response.data as Map<String, dynamic>);
      return await _resolveAvatarUrl(profile);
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
    String? avatarAssetId,
  }) async {
    try {
      final response = await _dio.patch(
        ApiEndpoints.me,
        data: {
          'name': name,
          'phone': ?phone,
          'district': ?district,
          'preferredLocale': ?preferredLocale,
          'avatarAssetId': ?avatarAssetId,
        },
      );
      final profile = UserProfile.fromJson(response.data as Map<String, dynamic>);
      return await _resolveAvatarUrl(profile);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<void> changePassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.post(
        ApiEndpoints.meChangePassword,
        data: {
          if (currentPassword != null && currentPassword.isNotEmpty)
            'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  @override
  Future<void> deactivateAccount({
    String? currentPassword,
    String? confirmationText,
  }) async {
    try {
      await _dio.post(
        ApiEndpoints.meDeactivateAccount,
        data: {
          if (currentPassword != null && currentPassword.isNotEmpty)
            'currentPassword': currentPassword,
          if (confirmationText != null && confirmationText.trim().isNotEmpty)
            'confirmationText': confirmationText.trim(),
        },
      );
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<UserProfile> _resolveAvatarUrl(UserProfile profile) async {
    final raw = profile.avatarUrl?.trim();
    if (raw == null || raw.isEmpty) return profile;
    if (raw.startsWith('/v1/files/') && raw.endsWith('/download-url')) {
      try {
        final res = await _dio.get(raw);
        final data = res.data;
        if (data is Map && data['downloadUrl'] != null) {
          final resolved = data['downloadUrl'].toString().trim();
          if (resolved.isNotEmpty) {
            return profile.copyWith(avatarUrl: resolved);
          }
        }
      } catch (_) {
        // Non-fatal: keep profile loaded even if avatar URL resolution fails
      }
    }
    return profile;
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
