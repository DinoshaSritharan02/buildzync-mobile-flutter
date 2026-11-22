import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/constants/api_endpoints.dart';
import 'package:buildzync_mobile_flutter/core/network/dio_client.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/auth_repository_impl.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/fake_auth_repository.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/profile/data/profile_repository.dart';
import 'package:buildzync_mobile_flutter/features/profile/presentation/providers/profile_providers.dart';

void main() {
  group('Mock Authentication Mode & Security Guard Tests (M1-06 / M1-09)', () {
    test('isMockAuthEnabledProvider defaults to false when not explicitly enabled', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final isMock = container.read(isMockAuthEnabledProvider);
      expect(isMock, isFalse);
    });

    test('authRepositoryProvider injects AuthRepositoryImpl by default outside mock mode', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final repository = container.read(authRepositoryProvider);
      expect(repository, isA<AuthRepositoryImpl>());
    });

    test('profileRepositoryProvider injects ProfileRepositoryImpl by default outside mock mode', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final profileRepo = container.read(profileRepositoryProvider);
      expect(profileRepo, isA<ProfileRepositoryImpl>());
    });

    test('authRepositoryProvider injects FakeAuthRepository when mock mode is enabled', () {
      final container = ProviderContainer(
        overrides: [
          isMockAuthEnabledProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      final repository = container.read(authRepositoryProvider);
      expect(repository, isA<FakeAuthRepository>());
    });

    test('profileRepositoryProvider injects FakeProfileRepository when mock mode is enabled', () {
      final container = ProviderContainer(
        overrides: [
          isMockAuthEnabledProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      final profileRepo = container.read(profileRepositoryProvider);
      expect(profileRepo, isA<FakeProfileRepository>());
    });

    test('Mock Google Sign-In completes with AuthAuthenticated without HTTP calls', () async {
      final container = ProviderContainer(
        overrides: [
          isMockAuthEnabledProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await notifier.signInWithGoogle();

      final state = container.read(authNotifierProvider);
      expect(state, isA<AuthAuthenticated>());
      final auth = state as AuthAuthenticated;
      expect(auth.session.fullName, equals('Sunil Perera'));
      expect(auth.session.userCategory, equals('OWNER'));
      expect(auth.session.accessToken, equals('bz_test_jwt_access_token_mock'));
    });

    test('Mock Email Sign-In completes with AuthAuthenticated for provided email', () async {
      final container = ProviderContainer(
        overrides: [
          isMockAuthEnabledProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await notifier.signInWithEmail('test.owner@buildzync.com', 'ValidPass123!');

      final state = container.read(authNotifierProvider);
      expect(state, isA<AuthAuthenticated>());
      final auth = state as AuthAuthenticated;
      expect(auth.session.email, equals('test.owner@buildzync.com'));
      expect(auth.session.userCategory, equals('OWNER'));
    });

    test('Mock Sign-Out revokes session and resets state to AuthUnauthenticated', () async {
      final container = ProviderContainer(
        overrides: [
          isMockAuthEnabledProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await notifier.signInWithGoogle();
      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());

      await notifier.signOut();
      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
    });

    test('Mock Onboarding flow works when new user simulation is enabled', () async {
      final fakeRepo = FakeAuthRepository(simulateNewUser: true);
      final container = ProviderContainer(
        overrides: [
          isMockAuthEnabledProvider.overrideWithValue(true),
          fakeAuthRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await notifier.signInWithGoogle();

      final stateAfterGoogle = container.read(authNotifierProvider);
      expect(stateAfterGoogle, isA<AuthOnboardingRequired>());
      final onboardingState = stateAfterGoogle as AuthOnboardingRequired;
      expect(onboardingState.ticket.ticketId, equals('ticket-new-owner-colombo-42'));

      // Complete onboarding
      await notifier.submitOnboarding(
        ticketId: onboardingState.ticket.ticketId,
        fullName: 'Kamal Perera',
        phoneNumber: '+94771234567',
        district: 'Gampaha',
        consentVersion: 'v1.0',
        preferredLanguage: 'si',
      );

      final stateAfterSubmit = container.read(authNotifierProvider);
      expect(stateAfterSubmit, isA<AuthAuthenticated>());
      final completedAuth = stateAfterSubmit as AuthAuthenticated;
      expect(completedAuth.session.fullName, equals('Kamal Perera'));
      expect(completedAuth.session.district, equals('Gampaha'));
      expect(completedAuth.session.preferredLanguage, equals('si'));
    });

    test('ProfileNotifier loads and updates profile seamlessly in mock mode', () async {
      final container = ProviderContainer(
        overrides: [
          isMockAuthEnabledProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      final profileAsync = await container.read(profileNotifierProvider.future);
      expect(profileAsync.name, equals('Sunil Perera'));
      expect(profileAsync.district, equals('Colombo'));

      final success = await container.read(profileNotifierProvider.notifier).updateProfile(
            name: 'Sunil Perera (Updated)',
            phone: '+94779876543',
            district: 'Kalutara',
          );
      expect(success, isTrue);

      final updatedProfile = container.read(profileNotifierProvider).value;
      expect(updatedProfile?.name, equals('Sunil Perera (Updated)'));
      expect(updatedProfile?.district, equals('Kalutara'));
    });

    test('ApiEndpoints base URL and endpoint paths do not produce duplicate /v1/v1', () {
      expect(ApiEndpoints.defaultBaseUrl, equals('https://api.buildzync.com'));
      expect(ApiEndpoints.authGoogleAttempts, equals('/v1/auth/google/attempts'));

      final container = ProviderContainer();
      addTearDown(container.dispose);

      final dio = container.read(dioProvider);
      expect(dio.options.baseUrl, equals('https://api.buildzync.com'));

      final combinedUri = Uri.parse(dio.options.baseUrl).resolve(ApiEndpoints.authGoogleAttempts);
      expect(combinedUri.toString(), equals('https://api.buildzync.com/v1/auth/google/attempts'));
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
