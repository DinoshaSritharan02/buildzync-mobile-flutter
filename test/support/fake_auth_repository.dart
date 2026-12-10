import 'dart:async';

import 'package:buildzync_mobile_flutter/core/errors/problem_details.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/auth_repository.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/onboarding_ticket.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';

/// Test double / Fake adapter for [AuthRepository].
/// Used strictly in automated unit and widget tests (`test/`) without live network.
class FakeAuthRepository implements AuthRepository {
  bool simulateExistingUser = true;
  bool simulateNewUser = false;
  bool simulateCancel = false;
  bool simulateNetworkError = false;
  bool simulateInvalidCredentials = false;
  bool simulateSignOutFailure = false;

  Completer<AuthState>? pendingAuthCompleter;
  UserSession? currentSession;

  FakeAuthRepository({
    this.simulateExistingUser = true,
    this.simulateNewUser = false,
    this.simulateCancel = false,
    this.simulateNetworkError = false,
    this.currentSession,
  });

  @override
  Future<GoogleWebAttemptResult> prepareGoogleWebAttempt({
    String? returnRoute,
  }) async =>
      const GoogleWebAttemptResult(
        attempt: GoogleWebAttempt(
          clientId: 'fake-client-id',
          attemptId: 'fake-attempt-id',
          state: 'fake-state',
          nonce: 'fake-nonce',
        ),
      );

  @override
  Future<AuthState> completeGoogleWebProof({
    required String attemptId,
    required String state,
    required String idToken,
    bool replaceOldestSession = false,
  }) =>
      initiateGoogleAuth(replaceOldestSession: replaceOldestSession);

  @override
  Future<AuthState> initiateGoogleAuth({
    String? returnRoute,
    bool replaceOldestSession = false,
  }) async {
    if (pendingAuthCompleter != null) {
      return pendingAuthCompleter!.future;
    }
    await Future<void>.value();

    if (simulateCancel) {
      return const AuthError(
        ProblemDetails(
          type: 'urn:buildzync:auth:google-cancelled',
          title: 'Google Sign-In Cancelled',
          status: 400,
          detail: 'User closed the Google account selection dialog.',
        ),
      );
    }

    if (simulateNetworkError) {
      return const AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:network',
          title: 'Network Communication Error',
          status: 503,
          detail: 'Failed to reach Google OIDC verification endpoint.',
        ),
      );
    }

    if (simulateNewUser) {
      return const AuthOnboardingRequired(
        OnboardingTicket(
          ticketId: 'ticket-new-owner-colombo-42',
          email: 'new.owner@example.com',
          suggestedName: 'Sunil Perera',
        ),
      );
    }

    final session = currentSession ??
        UserSession(
          userId: 'user-owner-colombo-001',
          email: 'sunil.perera@buildzync.lk',
          fullName: 'Sunil Perera',
          phoneNumber: '+94771234567',
          district: 'Colombo',
          preferredLanguage: 'en',
          accessToken: 'bz_test_jwt_access_token_mock',
          refreshToken: 'bz_test_jwt_refresh_token_mock',
          expiresAt: DateTime.now().add(const Duration(hours: 8)),
          userCategory: 'OWNER',
        );

    currentSession = session;
    return AuthAuthenticated(session);
  }

  @override
  Future<AuthState> signInWithEmail(
    String email,
    String password, {
    bool replaceOldestSession = false,
  }) async {
    await Future<void>.value();

    if (simulateInvalidCredentials) {
      return const AuthError(
        ProblemDetails(
          type: 'urn:buildzync:auth:invalid-credentials',
          title: 'Invalid Credentials',
          status: 401,
          detail: 'Invalid email or password provided.',
        ),
      );
    }

    final session = UserSession(
      userId: 'user-owner-email-002',
      email: email,
      fullName: 'Sunil Perera',
      phoneNumber: '+94771234567',
      district: 'Colombo',
      preferredLanguage: 'en',
      accessToken: 'bz_email_auth_token_mock',
      expiresAt: DateTime.now().add(const Duration(hours: 8)),
      userCategory: 'OWNER',
    );

    currentSession = session;
    return AuthAuthenticated(session);
  }

  @override
  Future<AuthState> completeOnboarding({
    required String ticketId,
    required String fullName,
    required String phoneNumber,
    required String district,
    required String consentVersion,
    String preferredLanguage = 'en',
    String? password,
  }) async {
    await Future<void>.value();

    if (simulateNetworkError) {
      return const AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:network',
          title: 'Network Error',
          status: 503,
          detail: 'Could not submit onboarding details.',
        ),
      );
    }

    final session = UserSession(
      userId: 'user-new-owner-verified-001',
      email: 'new.owner@example.com',
      fullName: fullName,
      phoneNumber: phoneNumber,
      district: district,
      preferredLanguage: preferredLanguage,
      accessToken: 'bz_onboarded_session_jwt_mock',
      refreshToken: 'bz_onboarded_refresh_token_mock',
      expiresAt: DateTime.now().add(const Duration(hours: 12)),
      userCategory: 'OWNER',
    );

    currentSession = session;
    return AuthAuthenticated(session);
  }

  @override
  Future<AuthState> registerOwnerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? district,
  }) async {
    await Future<void>.value();
    return AuthOtpVerificationRequired(
      email: email.trim().toLowerCase(),
      message: 'A 6-digit verification code has been sent to ${email.trim().toLowerCase()}.',
    );
  }

  @override
  Future<AuthState> verifyOwnerOtp({
    required String email,
    required String code,
  }) async {
    await Future<void>.value();
    if (code.trim().length != 6) {
      return const AuthError(
        ProblemDetails(
          type: 'urn:buildzync:auth:invalid-otp',
          title: 'Invalid OTP',
          status: 400,
          detail: 'Enter a valid 6-digit verification code.',
        ),
      );
    }
    final session = UserSession(
      userId: 'user-owner-verified-001',
      email: email.trim().toLowerCase(),
      fullName: 'Verified Owner',
      accessToken: 'bz_otp_verified_token_mock',
      refreshToken: 'bz_otp_verified_refresh_mock',
      expiresAt: DateTime.now().add(const Duration(hours: 8)),
      userCategory: 'OWNER',
    );
    currentSession = session;
    return AuthAuthenticated(session);
  }

  @override
  Future<ProblemDetails?> resendOwnerOtp({required String email}) async {
    await Future<void>.value();
    return null;
  }

  @override
  Future<ProblemDetails?> startPasswordRecovery({required String email}) async {
    await Future<void>.value();
    return null;
  }

  @override
  Future<ProblemDetails?> verifyPasswordRecovery({
    required String email,
    required String code,
  }) async {
    await Future<void>.value();
    return null;
  }

  @override
  Future<ProblemDetails?> completePasswordRecovery({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await Future<void>.value();
    return null;
  }

  @override
  Future<AuthState> restoreSession() async {
    await Future<void>.value();
    if (currentSession != null && !currentSession!.isExpired) {
      return AuthAuthenticated(currentSession!);
    }
    return const AuthUnauthenticated();
  }

  @override
  Future<AuthState> refreshSession() async {
    await Future<void>.value();
    if (currentSession != null) {
      final refreshed = currentSession!.copyWith(
        accessToken: 'bz_refreshed_access_token_mock',
        refreshToken: 'bz_refreshed_refresh_token_mock',
        expiresAt: DateTime.now().add(const Duration(minutes: 15)),
      );
      currentSession = refreshed;
      return AuthAuthenticated(refreshed);
    }
    return const AuthUnauthenticated();
  }

  @override
  Future<void> signOut() async {
    await Future<void>.value();
    if (simulateSignOutFailure) throw StateError('Remote sign-out unavailable');
    currentSession = null;
  }
}
