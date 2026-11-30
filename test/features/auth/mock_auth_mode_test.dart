import '../../support/fake_profile_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/constants/api_endpoints.dart';
import 'package:buildzync_mobile_flutter/core/network/dio_client.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/auth_repository_impl.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/profile/data/profile_repository.dart';
import 'package:buildzync_mobile_flutter/features/profile/presentation/providers/profile_providers.dart';

void main() {
  group('Real Backend Auth & Base URL Tests', () {
    test('authRepositoryProvider always injects production AuthRepositoryImpl', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final repository = container.read(authRepositoryProvider);
      expect(repository, isA<AuthRepositoryImpl>());
    });

    test('profileRepositoryProvider injects ProfileRepositoryImpl by default', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final profileRepo = container.read(profileRepositoryProvider);
      expect(profileRepo, isA<ProfileRepositoryImpl>());
    });

    test('ProfileNotifier loads and updates profile when stubbed in tests', () async {
      final container = ProviderContainer(
        overrides: [
          profileRepositoryProvider.overrideWith((_) => FakeProfileRepository()),
        ],
      );
      addTearDown(container.dispose);

      final profileAsync = await container.read(profileNotifierProvider.future);
      expect(profileAsync.name, equals('Project Owner'));
      expect(profileAsync.district, equals('Colombo'));

      final success = await container.read(profileNotifierProvider.notifier).updateProfile(
            name: 'Project Owner (Updated)',
            phone: '+94779876543',
            district: 'Kalutara',
          );
      expect(success, isTrue);

      final updatedProfile = container.read(profileNotifierProvider).value;
      expect(updatedProfile?.name, equals('Project Owner (Updated)'));
      expect(updatedProfile?.district, equals('Kalutara'));
    });

    test('dioProvider resolves local dev backend URL cleanly without duplicate /v1/v1', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final dio = container.read(dioProvider);
      final expectedBaseUrl =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android
              ? 'http://10.0.2.2:5090'
              : 'http://localhost:5090';
      expect(dio.options.baseUrl, equals(expectedBaseUrl));

      final combinedUri = Uri.parse(dio.options.baseUrl).resolve(ApiEndpoints.authGoogleAttempts);
      expect(combinedUri.toString(), equals('$expectedBaseUrl/v1/auth/google/attempts'));
      expect(combinedUri.toString().contains('/v1/v1'), isFalse);
    });

    test('Dio provider normalizes base URLs ending with /v1 to prevent duplicate paths', () {
      final container = ProviderContainer(
        overrides: [
          apiBaseUrlProvider.overrideWithValue('https://api.buildzync.com/v1'),
        ],
      );
      addTearDown(container.dispose);

      final dio = container.read(dioProvider);
      expect(dio.options.baseUrl, equals('https://api.buildzync.com'));

      final combinedUri = Uri.parse(dio.options.baseUrl).resolve(ApiEndpoints.authGoogleAttempts);
      expect(combinedUri.toString(), equals('https://api.buildzync.com/v1/auth/google/attempts'));
      expect(combinedUri.toString().contains('/v1/v1'), isFalse);
    });
  });
}
