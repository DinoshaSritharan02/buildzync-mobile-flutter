import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/storage/secure_storage_service.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/auth_remote_data_source.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/auth_repository_impl.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';

class _RecordingAuthRemoteDataSource extends AuthRemoteDataSource {
  _RecordingAuthRemoteDataSource() : super(Dio());

  int attemptCalls = 0;
  int exchangeCalls = 0;
  Map<String, dynamic> onboardingResult = {};
  Map<String, dynamic> refreshResult = {};
  int refreshCalls = 0;
  Duration refreshDelay = Duration.zero;

  @override
  Future<Map<String, dynamic>> createGoogleAttempt({
    required String clientPlatform,
    String? returnRoute,
    String requestedCategory = 'OWNER',
  }) async {
    attemptCalls++;
    return {'attemptId': 'attempt-test', 'state': 'state-test'};
  }

  @override
  Future<Map<String, dynamic>> exchangeGoogleProof({
    required String attemptId,
    required String state,
    required String clientPlatform,
    required Map<String, dynamic> proof,
  }) async {
    exchangeCalls++;
    return {};
  }

  @override
  Future<Map<String, dynamic>> completeGoogleOnboarding({
    required String onboardingTicket,
    required String userCategory,
    required Map<String, dynamic> profile,
    required String consentVersion,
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
  });
}
