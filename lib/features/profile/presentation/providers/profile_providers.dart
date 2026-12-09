import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/file_storage_repository.dart';
import '../../data/profile_repository.dart';
import '../../domain/user_profile.dart';

/// Production HTTP Profile Repository Provider.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return ProfileRepositoryImpl(dio);
});

/// Async notifier managing Owner User Profile state.
class ProfileNotifier extends AsyncNotifier<UserProfile> {
  @override
  Future<UserProfile> build() async {
    final repo = ref.read(profileRepositoryProvider);
    return repo.getProfile();
  }

  Future<void> loadProfile() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(profileRepositoryProvider);
      return repo.getProfile();
    });
  }

  Future<bool> updateProfile({
    required String name,
    String? phone,
    String? district,
    String? preferredLocale,
  }) async {
    try {
      final repo = ref.read(profileRepositoryProvider);
      final updated = await repo.updateProfile(
        name: name,
        phone: phone,
        district: district,
        preferredLocale: preferredLocale,
      );
      if (!ref.mounted) return true;
      state = AsyncValue.data(updated);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> uploadAvatar({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    final current = state.asData?.value;
    if (current == null) {
      return 'Profile is still loading. Please try again.';
    }
    try {
      final storageRepo = ref.read(fileStorageRepositoryProvider);
      final uploaded = await storageRepo.uploadBytes(
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
        category: 'ProfileAvatar',
        accessClass: 'ProfileAvatar',
      );
      final repo = ref.read(profileRepositoryProvider);
      final updated = await repo.updateProfile(
        name: current.name,
        phone: current.phone,
        district: current.district,
        preferredLocale: current.preferredLocale,
        avatarAssetId: uploaded.fileAssetId,
      );
      if (!ref.mounted) return null;
      state = AsyncValue.data(updated);
      return null;
    } catch (e) {
      return 'Could not upload profile photo. Please try again.';
    }
  }

  Future<String?> changePassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    try {
      final repo = ref.read(profileRepositoryProvider);
      await repo.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return null;
    } catch (e) {
      return _extractError(e, 'Could not update password.');
    }
  }

  Future<String?> deactivateAccount({
    String? currentPassword,
    String? confirmationText,
  }) async {
    try {
      final repo = ref.read(profileRepositoryProvider);
      await repo.deactivateAccount(
        currentPassword: currentPassword,
        confirmationText: confirmationText,
      );
      return null;
    } catch (e) {
      return _extractError(e, 'Could not deactivate account right now.');
    }
  }

  String _extractError(Object error, String fallback) {
    if (error is BuildZyncException) {
      return error.message;
    }
    return fallback;
  }
}

/// Riverpod provider for profile state
final profileNotifierProvider =
    AsyncNotifierProvider<ProfileNotifier, UserProfile>(ProfileNotifier.new);
