import 'package:buildzync_mobile_flutter/features/profile/data/profile_repository.dart';
import 'package:buildzync_mobile_flutter/features/profile/domain/user_profile.dart';

class FakeProfileRepository implements ProfileRepository {
  UserProfile _profile;

  FakeProfileRepository({UserProfile? initialProfile})
      : _profile = initialProfile ??
            const UserProfile(
              userId: 'user-owner-colombo-001',
              email: 'owner@buildzync.lk',
              name: 'Project Owner',
              phone: '+94771234567',
              district: 'Colombo',
              preferredLocale: 'en',
            );

  @override
  Future<UserProfile> getProfile() async => _profile;

  @override
  Future<UserProfile> updateProfile({
    required String name,
    String? phone,
    String? district,
    String? preferredLocale,
    String? avatarAssetId,
  }) async {
    _profile = _profile.copyWith(
      name: name,
      phone: phone,
      district: district,
      preferredLocale: preferredLocale,
      avatarUrl: avatarAssetId != null ? 'https://r2.example.test/$avatarAssetId.jpg' : null,
    );
    return _profile;
  }

  @override
  Future<void> changePassword({
    String? currentPassword,
    required String newPassword,
  }) async {}

  @override
  Future<void> deactivateAccount({
    String? currentPassword,
    String? confirmationText,
  }) async {}
}
