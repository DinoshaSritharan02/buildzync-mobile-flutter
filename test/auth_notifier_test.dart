import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/fake_auth_repository.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';

void main() {
  group('AuthNotifier & Session Management Unit Tests (M1-06 / M1-09)', () {
    late FakeAuthRepository fakeRepo;
    late ProviderContainer container;

    setUp(() {
      fakeRepo = FakeAuthRepository();
      container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('initial state resolves to AuthUnauthenticated', () {
      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
      expect(container.read(authNotifierProvider).isAuthenticated, isFalse);
    });

    test('restores previously stored active session successfully', () async {
      final savedSession = UserSession(
        userId: 'user-owner-saved-01',
        email: 'saved.owner@buildzync.lk',
        fullName: 'Saved Owner',
        accessToken: 'mock_saved_token',
        expiresAt: DateTime.now().add(const Duration(hours: 4)),
      );
      fakeRepo.currentSession = savedSession;

      await container.read(authNotifierProvider.notifier).restoreSession();

      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
      final auth = container.read(authNotifierProvider) as AuthAuthenticated;
      expect(auth.session.userId, equals('user-owner-saved-01'));
      expect(auth.session.email, equals('saved.owner@buildzync.lk'));
    });

    test('signInWithGoogle completes successfully for existing Owner', () async {
      final notifier = container.read(authNotifierProvider.notifier);

      final future = notifier.signInWithGoogle();
      expect(container.read(authNotifierProvider), isA<AuthAuthenticating>());

      await future;

      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
      final auth = container.read(authNotifierProvider) as AuthAuthenticated;
      expect(auth.session.fullName, equals('Sunil Perera'));
      expect(auth.session.userCategory, equals('OWNER'));
    });

    test('signInWithGoogle transitions to AuthOnboardingRequired for new Owner identity', () async {
      fakeRepo.simulateNewUser = true;
      final notifier = container.read(authNotifierProvider.notifier);

      await notifier.signInWithGoogle();

      expect(container.read(authNotifierProvider), isA<AuthOnboardingRequired>());
      final onboarding = container.read(authNotifierProvider) as AuthOnboardingRequired;
      expect(onboarding.ticket.ticketId, equals('ticket-new-owner-colombo-42'));
      expect(onboarding.ticket.email, equals('new.owner@example.com'));
      expect(onboarding.ticket.suggestedName, equals('Sunil Perera'));
    });

    test('signInWithGoogle transitions to AuthError when user cancels account selection', () async {
      fakeRepo.simulateCancel = true;
      final notifier = container.read(authNotifierProvider.notifier);

      await notifier.signInWithGoogle();

      expect(container.read(authNotifierProvider), isA<AuthError>());
      final err = container.read(authNotifierProvider) as AuthError;
      expect(err.error.type, equals('urn:buildzync:auth:google-cancelled'));
      expect(err.error.status, equals(400));
    });

    test('signInWithGoogle transitions to AuthError on network failure', () async {
      fakeRepo.simulateNetworkError = true;
      final notifier = container.read(authNotifierProvider.notifier);

      await notifier.signInWithGoogle();

      expect(container.read(authNotifierProvider), isA<AuthError>());
      final err = container.read(authNotifierProvider) as AuthError;
      expect(err.error.status, equals(503));
    });

    test('submitOnboarding transitions from AuthOnboardingRequired to AuthAuthenticated', () async {
      fakeRepo.simulateNewUser = true;
      final notifier = container.read(authNotifierProvider.notifier);

      await notifier.signInWithGoogle();
      expect(container.read(authNotifierProvider), isA<AuthOnboardingRequired>());

      await notifier.submitOnboarding(
        ticketId: 'ticket-new-owner-colombo-42',
        fullName: 'Kamal Silva',
        phoneNumber: '+94779876543',
        district: 'Gampaha',
        consentVersion: 'v1.0',
        preferredLanguage: 'ta',
      );

      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
      final auth = container.read(authNotifierProvider) as AuthAuthenticated;
      expect(auth.session.fullName, equals('Kamal Silva'));
      expect(auth.session.phoneNumber, equals('+94779876543'));
      expect(auth.session.district, equals('Gampaha'));
      expect(auth.session.preferredLanguage, equals('ta'));
    });

    test('signInWithEmail authenticates valid user', () async {
      final notifier = container.read(authNotifierProvider.notifier);

      await notifier.signInWithEmail('sunil@test.com', 'Secret123!');

      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
      final auth = container.read(authNotifierProvider) as AuthAuthenticated;
      expect(auth.session.email, equals('sunil@test.com'));
    });

    test('signOut revokes session and resets state to AuthUnauthenticated', () async {
      final notifier = container.read(authNotifierProvider.notifier);

      await notifier.signInWithGoogle();
      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());

      await notifier.signOut();
      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
      expect(fakeRepo.currentSession, isNull);
    });

    test('signOut exits authenticated UI even if server sign-out fails', () async {
      final notifier = container.read(authNotifierProvider.notifier);
      await notifier.signInWithGoogle();
      fakeRepo.simulateSignOutFailure = true;

      await notifier.signOut();

      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
    });

    test('clearError resets AuthError to AuthUnauthenticated', () async {
      fakeRepo.simulateCancel = true;
      final notifier = container.read(authNotifierProvider.notifier);

      await notifier.signInWithGoogle();
      expect(container.read(authNotifierProvider), isA<AuthError>());

      notifier.clearError();
      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
    });
  });
}
