import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/profile_repository.dart';
import '../../domain/user_profile.dart';

/// Provider for FakeProfileRepository used in mock development and testing.
final fakeProfileRepositoryProvider = Provider<FakeProfileRepository>((ref) {
  return FakeProfileRepository();
});

/// Provider for ProfileRepository.
///
/// In explicit mock development mode (and NOT release mode), injects [FakeProfileRepository].
/// By default and in release builds, injects [ProfileRepositoryImpl] for real Dev1 backend integration.
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final isMock = ref.watch(isMockAuthEnabledProvider);
  if (isMock && !kReleaseMode) {
    return ref.watch(fakeProfileRepositoryProvider);
  }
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
      state = AsyncValue.data(updated);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

/// Riverpod provider for profile state
final profileNotifierProvider =
    AsyncNotifierProvider<ProfileNotifier, UserProfile>(ProfileNotifier.new);
