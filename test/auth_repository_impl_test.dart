import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/storage/secure_storage_service.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/auth_remote_data_source.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/auth_repository_impl.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/google_sign_in_adapter.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';

class _FakeGoogleSignInAdapter implements GoogleSignInAdapter {
  int authenticateCalls = 0;
  int signOutCalls = 0;
  String? lastClientId;
  String? lastNonce;
  GoogleProofCredential credential = const GoogleProofCredential(
    idToken: 'synthetic-google-id-token',
    email: 'owner.google@example.test',
    displayName: 'Google Owner',
  );

  @override
  Future<GoogleProofCredential> authenticate({
    required String clientId,
    required String nonce,
  }) async {
    authenticateCalls++;
    lastClientId = clientId;
    lastNonce = nonce;
    return credential;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

class _RecordingAuthRemoteDataSource extends AuthRemoteDataSource {
  _RecordingAuthRemoteDataSource() : super(Dio());

  int configCalls = 0;
  int attemptCalls = 0;
  int exchangeCalls = 0;
  Map<String, dynamic> googleConfigResult = {
    'enabled': true,
    'contractorClientId': 'contractor-web.apps.googleusercontent.com',
    'ownerClientId': 'owner-mobile.apps.googleusercontent.com',
  };
  Map<String, dynamic> exchangeResult = {};
  Map<String, dynamic> onboardingResult = {};
  Map<String, dynamic> refreshResult = {};
  int refreshCalls = 0;
  Duration refreshDelay = Duration.zero;
  bool verifyActiveSessionResult = true;
  int verifyActiveSessionCalls = 0;

  @override
  Future<Map<String, dynamic>> fetchGoogleClientConfig() async {
    configCalls++;
    return googleConfigResult;
  }

  @override
  Future<Map<String, dynamic>> createGoogleAttempt({
    required String clientPlatform,
    String? returnRoute,
    String requestedCategory = 'OWNER',
  }) async {
    attemptCalls++;
    return {
      'attemptId': 'attempt-test',
      'state': 'state-test',
      'nonce': 'nonce-test',
    };
  }

  @override
  Future<Map<String, dynamic>> exchangeGoogleProof({
    required String attemptId,
    required String state,
    required String clientPlatform,
    required Map<String, dynamic> proof,
    bool replaceOldestSession = false,
  }) async {
    exchangeCalls++;
    return exchangeResult;
  }

  @override
  Future<Map<String, dynamic>> completeGoogleOnboarding({
    required String onboardingTicket,
    required String userCategory,
    required Map<String, dynamic> profile,
    required String consentVersion,
    String? password,
  }) async => onboardingResult;

  @override
  Future<Map<String, dynamic>> refreshSession({
    required String refreshToken,
  }) async {
    refreshCalls++;
    if (refreshDelay > Duration.zero) {
      await Future<void>.delayed(refreshDelay);
    }
    return refreshResult;
  }

  @override
  Future<bool> verifyActiveSession({required String accessToken}) async {
    verifyActiveSessionCalls++;
    return verifyActiveSessionResult;
  }
}

void main() {
  group('AuthRepositoryImpl fail-closed session boundary', () {
    late _RecordingAuthRemoteDataSource remote;
    late InMemorySecureStorageService storage;
    late AuthRepositoryImpl repository;

    setUp(() {
      remote = _RecordingAuthRemoteDataSource();
      storage = InMemorySecureStorageService();
      repository = AuthRepositoryImpl(remote, storage);
    });

    test('Google sign-in sends no placeholder proof before a real provider adapter exists', () async {
      final result = await repository.initiateGoogleAuth();

      expect(result, isA<AuthError>());
      expect((result as AuthError).error.status, 501);
      expect(remote.attemptCalls, 0);
      expect(remote.exchangeCalls, 0);
    });

    test('onboarding does not create a local session from a receipt without a BuildZync token', () async {
      remote.onboardingResult = {
        'userId': 'usr_test',
        'email': 'owner@example.test',
      };

      final result = await repository.completeOnboarding(
        ticketId: 'ticket-test',
        fullName: 'Synthetic Owner',
        phoneNumber: '+94000000000',
        district: 'Test District',
        consentVersion: 'test-v1',
      );

      expect(result, isA<AuthError>());
      expect(await storage.read('buildzync_owner_session'), isNull);
    });

    final invalidSessionResponses = <String, Map<String, dynamic>>{
      'missing user ID': {
        'email': 'owner@example.test',
        'accessToken': 'server-access-token',
        'expiresAt': DateTime.now()
            .add(const Duration(minutes: 10))
            .toUtc()
            .toIso8601String(),
      },
      'blank user ID': {
        'userId': '   ',
        'email': 'owner@example.test',
        'accessToken': 'server-access-token',
        'expiresAt': DateTime.now()
            .add(const Duration(minutes: 10))
            .toUtc()
            .toIso8601String(),
      },
      'blank access token': {
        'userId': 'usr_test',
        'email': 'owner@example.test',
        'accessToken': '  ',
        'expiresAt': DateTime.now()
            .add(const Duration(minutes: 10))
            .toUtc()
            .toIso8601String(),
      },
      'expired server expiry': {
        'userId': 'usr_test',
        'email': 'owner@example.test',
        'accessToken': 'server-access-token',
        'expiresAt': DateTime.now()
            .subtract(const Duration(minutes: 1))
            .toUtc()
            .toIso8601String(),
      },
      'malformed server expiry': {
        'userId': 'usr_test',
        'email': 'owner@example.test',
        'accessToken': 'server-access-token',
        'expiresAt': 'not-a-date',
      },
    };

    for (final entry in invalidSessionResponses.entries) {
      test('rejects onboarding response with ${entry.key}', () async {
        remote.onboardingResult = entry.value;

        final result = await repository.completeOnboarding(
          ticketId: 'ticket-test',
          fullName: 'Synthetic Owner',
          phoneNumber: '+94000000000',
          district: 'Test District',
          consentVersion: 'test-v1',
        );

        expect(result, isA<AuthError>());
        expect(await storage.read('buildzync_owner_session'), isNull);
      });
    }

    test(
      'refreshes an expired stored session using its refresh credential',
      () async {
        await storage.write(
          'buildzync_owner_session',
          jsonEncode({
            'userId': 'usr_test',
            'email': 'owner@example.test',
            'accessToken': 'expired-access-token',
            'refreshToken': 'stored-refresh-credential',
            'expiresAt': DateTime.now()
                .subtract(const Duration(minutes: 1))
                .toUtc()
                .toIso8601String(),
          }),
        );
        remote.refreshResult = {
          'userId': 'usr_test',
          'email': 'owner@example.test',
          'accessToken': 'rotated-access-token',
          'refreshToken': 'rotated-refresh-credential',
          'expiresAt': DateTime.now()
              .add(const Duration(minutes: 10))
              .toUtc()
              .toIso8601String(),
        };

        final result = await repository.restoreSession();

        expect(result, isA<AuthAuthenticated>());
        expect(remote.refreshCalls, 1);
        expect(
          await storage.read('buildzync_owner_session'),
          contains('rotated-access-token'),
        );
      },
    );

    test(
      'serializes concurrent refresh attempts for a single stored credential',
      () async {
        await storage.write(
          'buildzync_owner_session',
          jsonEncode({
            'userId': 'usr_test',
            'email': 'owner@example.test',
            'accessToken': 'expired-access-token',
            'refreshToken': 'single-use-refresh-credential',
            'expiresAt': DateTime.now()
                .subtract(const Duration(minutes: 1))
                .toUtc()
                .toIso8601String(),
          }),
        );
        remote.refreshDelay = const Duration(milliseconds: 20);
        remote.refreshResult = {
          'userId': 'usr_test',
          'email': 'owner@example.test',
          'accessToken': 'rotated-access-token',
          'refreshToken': 'rotated-refresh-credential',
          'expiresAt': DateTime.now()
              .add(const Duration(minutes: 10))
              .toUtc()
              .toIso8601String(),
        };

        final results = await Future.wait([
          repository.restoreSession(),
          repository.restoreSession(),
        ]);

        expect(remote.refreshCalls, 1);
        expect(results, everyElement(isA<AuthAuthenticated>()));
      },
    );

    test(
      'serializes two simultaneous refreshSession() calls to a single remote refresh request and preserves profile fields',
      () async {
        await storage.write(
          'buildzync_owner_session',
          jsonEncode({
            'userId': 'usr_test_direct',
            'email': 'owner.direct@example.test',
            'fullName': 'Sunil Perera',
            'phoneNumber': '+94771234567',
            'district': 'Colombo',
            'userCategory': 'OWNER',
            'accessToken': 'active-access-token',
            'refreshToken': 'single-use-refresh-credential',
            'expiresAt': DateTime.now()
                .add(const Duration(minutes: 5))
                .toUtc()
                .toIso8601String(),
          }),
        );
        remote.refreshDelay = const Duration(milliseconds: 25);
        remote.refreshResult = {
          'accessToken': 'rotated-access-token-direct',
          'refreshToken': 'rotated-refresh-credential-direct',
          'expiresAt': DateTime.now()
              .add(const Duration(minutes: 15))
              .toUtc()
              .toIso8601String(),
        };

        final results = await Future.wait([
          repository.refreshSession(),
          repository.refreshSession(),
        ]);

        expect(remote.refreshCalls, 1);
        expect(results, everyElement(isA<AuthAuthenticated>()));
        final first = results.first as AuthAuthenticated;
        expect(first.session.userId, 'usr_test_direct');
        expect(first.session.fullName, 'Sunil Perera');
        expect(first.session.accessToken, 'rotated-access-token-direct');
        expect(first.session.refreshToken, 'rotated-refresh-credential-direct');

        final stored = await storage.read('buildzync_owner_session');
        expect(stored, isNotNull);
        final storedJson = jsonDecode(stored!) as Map<String, dynamic>;
        expect(storedJson['accessToken'], 'rotated-access-token-direct');
        expect(storedJson['fullName'], 'Sunil Perera');
      },
    );

    test(
      'serializes concurrent restoreSession() and refreshSession() to a single remote refresh request',
      () async {
        await storage.write(
          'buildzync_owner_session',
          jsonEncode({
            'userId': 'usr_test_mixed',
            'email': 'owner.mixed@example.test',
            'fullName': 'Mixed Test Owner',
            'accessToken': 'expired-access-token',
            'refreshToken': 'mixed-refresh-credential',
            'expiresAt': DateTime.now()
                .subtract(const Duration(minutes: 2))
                .toUtc()
                .toIso8601String(),
          }),
        );
        remote.refreshDelay = const Duration(milliseconds: 25);
        remote.refreshResult = {
          'accessToken': 'rotated-access-token-mixed',
          'refreshToken': 'rotated-refresh-credential-mixed',
          'expiresAt': DateTime.now()
              .add(const Duration(minutes: 15))
              .toUtc()
              .toIso8601String(),
        };

        final results = await Future.wait([
          repository.restoreSession(),
          repository.refreshSession(),
        ]);

        expect(remote.refreshCalls, 1);
        expect(results, everyElement(isA<AuthAuthenticated>()));
        final session = (results.first as AuthAuthenticated).session;
        expect(session.userId, 'usr_test_mixed');
        expect(session.accessToken, 'rotated-access-token-mixed');
      },
    );

    test(
      'failed refreshSession cleans up storage and returns AuthUnauthenticated',
      () async {
        await storage.write(
          'buildzync_owner_session',
          jsonEncode({
            'userId': 'usr_test_fail',
            'email': 'owner.fail@example.test',
            'accessToken': 'bad-token',
            'refreshToken': 'bad-refresh-token',
            'expiresAt': DateTime.now()
                .subtract(const Duration(minutes: 10))
                .toUtc()
                .toIso8601String(),
          }),
        );
        remote.refreshResult = {}; // Empty payload throws FormatException in _requireSession

        final result = await repository.refreshSession();

        expect(result, isA<AuthUnauthenticated>());
        expect(await storage.read('buildzync_owner_session'), isNull);
      },
    );

    test(
      'signOut clears storage and ensures subsequent calls return unauthenticated',
      () async {
        await storage.write(
          'buildzync_owner_session',
          jsonEncode({
            'userId': 'usr_test_signout',
            'email': 'owner.signout@example.test',
            'accessToken': 'valid-token',
            'expiresAt': DateTime.now()
                .add(const Duration(hours: 1))
                .toUtc()
                .toIso8601String(),
          }),
        );

        await repository.signOut();

        expect(await storage.read('buildzync_owner_session'), isNull);
        final restore = await repository.restoreSession();
        expect(restore, isA<AuthUnauthenticated>());
      },
    );

    test(
      'signOut() invalidates an in-flight refresh so late network return does not persist or restore session',
      () async {
        await storage.write(
          'buildzync_owner_session',
          jsonEncode({
            'userId': 'usr_test_signout_race',
            'email': 'owner.race@example.test',
            'fullName': 'Sunil Perera',
            'phoneNumber': '+94771234567',
            'district': 'Colombo',
            'userCategory': 'OWNER',
            'accessToken': 'old-access-token',
            'refreshToken': 'old-refresh-token',
            'expiresAt': DateTime.now()
                .subtract(const Duration(minutes: 5))
                .toUtc()
                .toIso8601String(),
          }),
        );
        remote.refreshDelay = const Duration(milliseconds: 50);
        remote.refreshResult = {
          'accessToken': 'late-access-token',
          'refreshToken': 'late-refresh-token',
          'expiresAt': DateTime.now()
              .add(const Duration(minutes: 15))
              .toUtc()
              .toIso8601String(),
        };

        // Start refresh in flight
        final refreshFuture = repository.restoreSession();

        // Immediately sign out while refresh is in-flight
        await repository.signOut();

        final refreshResult = await refreshFuture;

        // Verify the late refresh was discarded
        expect(refreshResult, isA<AuthUnauthenticated>());
        expect(await storage.read('buildzync_owner_session'), isNull);

        // Next restore remains unauthenticated
        final nextRestore = await repository.restoreSession();
        expect(nextRestore, isA<AuthUnauthenticated>());
      },
    );

    test(
      'onboarding accepts a complete server-issued session response',
      () async {
        remote.onboardingResult = {
          'userId': 'usr_test',
          'email': 'owner@example.test',
          'fullName': 'Synthetic Owner',
          'accessToken': 'synthetic-test-access-token',
          'refreshToken': 'synthetic-test-refresh-token',
          'expiresAt': DateTime.now()
              .add(const Duration(minutes: 10))
              .toUtc()
              .toIso8601String(),
        };

        final result = await repository.completeOnboarding(
          ticketId: 'ticket-test',
          fullName: 'Synthetic Owner',
          phoneNumber: '+94000000000',
          district: 'Test District',
          consentVersion: 'test-v1',
        );

        expect(result, isA<AuthAuthenticated>());
        expect((result as AuthAuthenticated).session.userId, 'usr_test');
        expect(
          await storage.read('buildzync_owner_session'),
          contains('synthetic-test-access-token'),
        );
      },
    );

    test(
      'Google sign-in fails closed before attempt creation when server reports disabled config',
      () async {
        final adapter = _FakeGoogleSignInAdapter();
        remote.googleConfigResult = {
          'enabled': false,
          'ownerClientId': null,
        };
        final repoWithAdapter = AuthRepositoryImpl(
          remote,
          storage,
          googleSignInAdapter: adapter,
        );

        final result = await repoWithAdapter.initiateGoogleAuth();

        expect(result, isA<AuthError>());
        expect((result as AuthError).error.status, 501);
        expect(remote.configCalls, 1);
        expect(remote.attemptCalls, 0);
        expect(adapter.authenticateCalls, 0);
      },
    );

    test(
      'Google sign-in transitions to AuthOnboardingRequired for new owner accounts',
      () async {
        final adapter = _FakeGoogleSignInAdapter();
        remote.exchangeResult = {
          'outcome': 'OnboardingRequired',
          'onboardingTicket': 'onb-ticket-123',
          'email': 'owner.google@example.test',
          'fullName': 'Google Owner',
        };
        final repoWithAdapter = AuthRepositoryImpl(
          remote,
          storage,
          googleSignInAdapter: adapter,
        );

        final result = await repoWithAdapter.initiateGoogleAuth();

        expect(result, isA<AuthOnboardingRequired>());
        final ticket = (result as AuthOnboardingRequired).ticket;
        expect(ticket.ticketId, 'onb-ticket-123');
        expect(ticket.email, 'owner.google@example.test');
        expect(ticket.suggestedName, 'Google Owner');
        expect(adapter.lastClientId, 'owner-mobile.apps.googleusercontent.com');
        expect(adapter.lastNonce, 'nonce-test');
      },
    );

    test(
      'Google sign-in persists session on Authenticated outcome',
      () async {
        final adapter = _FakeGoogleSignInAdapter();
        remote.exchangeResult = {
          'outcome': 'Authenticated',
          'session': {
            'userId': 'usr_google_1',
            'email': 'owner.google@example.test',
            'fullName': 'Google Owner',
            'accessToken': 'google-session-access',
            'refreshToken': 'google-session-refresh',
            'expiresAt': DateTime.now()
                .add(const Duration(minutes: 10))
                .toUtc()
                .toIso8601String(),
          },
        };
        final repoWithAdapter = AuthRepositoryImpl(
          remote,
          storage,
          googleSignInAdapter: adapter,
        );

        final result = await repoWithAdapter.initiateGoogleAuth();

        expect(result, isA<AuthAuthenticated>());
        expect((result as AuthAuthenticated).session.userId, 'usr_google_1');
        expect(
          await storage.read('buildzync_owner_session'),
          contains('google-session-access'),
        );
      },
    );

    test(
      'restoreSession purges locally unexpired session and falls back to Guest (AuthUnauthenticated) when server rejects token and refresh fails',
      () async {
        await storage.write(
          'buildzync_owner_session',
          jsonEncode({
            'userId': 'usr_stale',
            'email': 'stale@example.test',
            'fullName': 'Stale Cached Owner',
            'accessToken': 'stale-key-rotated-token',
            'refreshToken': 'revoked-refresh-token',
            'expiresAt': DateTime.now()
                .add(const Duration(hours: 2))
                .toUtc()
                .toIso8601String(),
          }),
        );
        remote.verifyActiveSessionResult = false;
        remote.refreshResult = {}; // Refresh fails

        final result = await repository.restoreSession();

        expect(remote.verifyActiveSessionCalls, 1);
        expect(remote.refreshCalls, 1);
        expect(result, isA<AuthUnauthenticated>());
        expect(await storage.read('buildzync_owner_session'), isNull);
      },
    );
    test(
      'signOut purges local storage immediately without waiting on hung remote revocation',
      () async {
        await storage.write(
          'buildzync_owner_session',
          jsonEncode({
            'userId': 'usr_hung_signout',
            'email': 'owner.hung@example.test',
            'accessToken': 'expired-access-token',
            'expiresAt': DateTime.now()
                .add(const Duration(hours: 1))
                .toUtc()
                .toIso8601String(),
          }),
        );

        final stopwatch = Stopwatch()..start();
        await repository.signOut();
        stopwatch.stop();

        expect(await storage.read('buildzync_owner_session'), isNull);
        expect(stopwatch.elapsedMilliseconds, lessThan(500));
      },
    );
  });
}
