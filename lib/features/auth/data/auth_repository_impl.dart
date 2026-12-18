import 'dart:convert';

import '../../../core/errors/exceptions.dart';
import '../../../core/errors/problem_details.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../domain/auth_state.dart';
import '../domain/onboarding_ticket.dart';
import '../domain/user_session.dart';
import 'auth_remote_data_source.dart';
import 'auth_repository.dart';
import 'google_sign_in_adapter.dart';

/// Production implementation of [AuthRepository] integrating with Dev1 endpoints (API v2.4).
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SecureStorageService _storageService;
  final GoogleSignInAdapter? _googleSignInAdapter;

  static const String _sessionStorageKey = 'buildzync_owner_session';
  Future<AuthState>? _restoreInFlight;
  Future<AuthState>? _refreshCoordinatorInFlight;
  int _sessionGeneration = 0;

  AuthRepositoryImpl(
    this._remoteDataSource,
    this._storageService, {
    GoogleSignInAdapter? googleSignInAdapter,
    // ignore: prefer_initializing_formals
  }) : _googleSignInAdapter = googleSignInAdapter;

  @override
  Future<AuthState> initiateGoogleAuth({
    String? returnRoute,
    bool replaceOldestSession = false,
  }) async {
    final adapter = _googleSignInAdapter;
    if (adapter == null) {
      // Fail closed in direct/test instantiations without an approved Google provider adapter.
      return const AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:google-provider-not-configured',
          title: 'Google Sign-In is not configured',
          status: 501,
          detail:
              'No authentication request was sent. Configure the approved Google provider adapter first.',
        ),
      );
    }

    try {
      final config = await _remoteDataSource.fetchGoogleClientConfig();
      final enabled = config['enabled'] == true;
      final ownerClientId = (config['ownerClientId'] as String?)?.trim() ?? '';
      if (!enabled || ownerClientId.isEmpty) {
        return const AuthError(
          ProblemDetails(
            type: 'urn:buildzync:error:google-provider-not-configured',
            title: 'Google Sign-In is not configured',
            status: 501,
            detail:
                'Google Sign-In is not enabled on the server. Configure Google OAuth Client IDs first.',
          ),
        );
      }

      final attempt = await _remoteDataSource.createGoogleAttempt(
        clientPlatform: 'FlutterOwner',
        returnRoute: returnRoute,
        requestedCategory: 'OWNER',
      );
      final attemptId = (attempt['attemptId'] as String?)?.trim() ?? '';
      final state = (attempt['state'] as String?)?.trim() ?? '';
      final nonce = (attempt['nonce'] as String?)?.trim() ?? '';
      if (attemptId.isEmpty || state.isEmpty || nonce.isEmpty) {
        return const AuthError(
          ProblemDetails(
            type: 'urn:buildzync:error:google-invalid-attempt',
            title: 'Google Authentication Error',
            status: 502,
            detail: 'Identity service returned an incomplete Google authentication challenge.',
          ),
        );
      }

      final credential = await adapter.authenticate(
        clientId: ownerClientId,
        nonce: nonce,
      );

      return await _exchangeGoogleProofAndBuildState(
        attemptId: attemptId,
        state: state,
        idToken: credential.idToken,
        fallbackEmail: credential.email,
        fallbackDisplayName: credential.displayName,
        replaceOldestSession: replaceOldestSession,
      );
    } on ApiException catch (e) {
      return AuthError(e.problemDetails);
    } catch (e) {
      return AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:google-auth-failed',
          title: 'Google Sign-In Failed',
          status: 400,
          detail: e.toString(),
        ),
      );
    }
  }

  @override
  Future<GoogleWebAttemptResult> prepareGoogleWebAttempt({
    String? returnRoute,
  }) async {
    try {
      final config = await _remoteDataSource.fetchGoogleClientConfig();
      final enabled = config['enabled'] == true;
      final ownerClientId = (config['ownerClientId'] as String?)?.trim() ?? '';
      if (!enabled || ownerClientId.isEmpty) {
        return const GoogleWebAttemptResult(
          error:
              'Google Sign-In is not configured on the server yet. Use email sign-in.',
        );
      }

      final attempt = await _remoteDataSource.createGoogleAttempt(
        clientPlatform: 'FlutterOwner',
        returnRoute: returnRoute,
        requestedCategory: 'OWNER',
      );
      final attemptId = (attempt['attemptId'] as String?)?.trim() ?? '';
      final state = (attempt['state'] as String?)?.trim() ?? '';
      final nonce = (attempt['nonce'] as String?)?.trim() ?? '';
      if (attemptId.isEmpty || state.isEmpty || nonce.isEmpty) {
        return const GoogleWebAttemptResult(
          error:
              'Identity service returned an incomplete Google authentication challenge.',
        );
      }

      return GoogleWebAttemptResult(
        attempt: GoogleWebAttempt(
          clientId: ownerClientId,
          attemptId: attemptId,
          state: state,
          nonce: nonce,
        ),
      );
    } on ApiException catch (e) {
      return GoogleWebAttemptResult(
        error: e.problemDetails.detail ?? e.problemDetails.title,
      );
    } catch (_) {
      return const GoogleWebAttemptResult(
        error: 'Could not initialize Google Sign-In. Check your connection.',
      );
    }
  }

  @override
  Future<AuthState> completeGoogleWebProof({
    required String attemptId,
    required String state,
    required String idToken,
    bool replaceOldestSession = false,
  }) async {
    try {
      return await _exchangeGoogleProofAndBuildState(
        attemptId: attemptId,
        state: state,
        idToken: idToken,
        replaceOldestSession: replaceOldestSession,
      );
    } on ApiException catch (e) {
      return AuthError(e.problemDetails);
    } catch (e) {
      return AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:google-auth-failed',
          title: 'Google Sign-In Failed',
          status: 400,
          detail: e.toString(),
        ),
      );
    }
  }

  Future<AuthState> _exchangeGoogleProofAndBuildState({
    required String attemptId,
    required String state,
    required String idToken,
    String? fallbackEmail,
    String? fallbackDisplayName,
    bool replaceOldestSession = false,
  }) async {
    final exchange = await _remoteDataSource.exchangeGoogleProof(
      attemptId: attemptId,
      state: state,
      clientPlatform: 'FlutterOwner',
      proof: {'idToken': idToken},
      replaceOldestSession: replaceOldestSession,
    );

    final outcome = (exchange['outcome'] as String?)?.trim() ?? '';
    if (outcome == 'OnboardingRequired') {
      final ticketId = (exchange['onboardingTicket'] as String?)?.trim() ?? '';
      if (ticketId.isEmpty) {
        return const AuthError(
          ProblemDetails(
            type: 'urn:buildzync:error:google-missing-onboarding-ticket',
            title: 'Onboarding Ticket Missing',
            status: 502,
            detail:
                'Google proof verification did not include an onboarding ticket.',
          ),
        );
      }
      final responseEmail = (exchange['email'] as String?)?.trim();
      final responseName = (exchange['fullName'] as String?)?.trim();
      final expiresAtRaw = exchange['expiresAt'];
      return AuthOnboardingRequired(
        OnboardingTicket(
          ticketId: ticketId,
          email: (responseEmail != null && responseEmail.isNotEmpty)
              ? responseEmail
              : (fallbackEmail ?? ''),
          suggestedName: (responseName != null && responseName.isNotEmpty)
              ? responseName
              : fallbackDisplayName,
          expiresAt:
              expiresAtRaw is String ? DateTime.tryParse(expiresAtRaw) : null,
        ),
      );
    }

    if (outcome == 'AccountLinkRequired') {
      final reason = (exchange['reason'] as String?)?.trim();
      return AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:google-account-link-required',
          title: 'Account Linking Required',
          status: 409,
          detail: (reason != null && reason.isNotEmpty)
              ? reason
              : 'Sign in with your existing BuildZync email & password to link your Google account.',
        ),
      );
    }

    if (outcome != 'Authenticated') {
      final reason = (exchange['reason'] as String?)?.trim();
      return AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:google-auth-failed',
          title: 'Google Sign-In Failed',
          status: 401,
          detail: (reason != null && reason.isNotEmpty)
              ? reason
              : 'Google sign-in could not be verified.',
        ),
      );
    }

    final rawSession = exchange['session'];
    final sessionJson =
        rawSession is Map<String, dynamic> ? rawSession : exchange;
    final session = _requireSession(sessionJson);
    await _persistSession(session);
    return AuthAuthenticated(session);
  }

  @override
  Future<AuthState> signInWithEmail(
    String email,
    String password, {
    bool replaceOldestSession = false,
  }) async {
    try {
      final result = await _remoteDataSource.signInWithCredentials(
        email: email,
        password: password,
        replaceOldestSession: replaceOldestSession,
      );

      if (result['requiresOtp'] == true) {
        return AuthOtpVerificationRequired(
          email: email.trim().toLowerCase(),
          message: result['error'] as String? ??
              'Email verification is required before signing in.',
        );
      }

      final session = _requireSession(result);
      await _persistSession(session);
      return AuthAuthenticated(session);
    } on ApiException catch (e) {
      return AuthError(e.problemDetails);
    } catch (e) {
      return AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:auth-failed',
          title: 'Authentication Error',
          status: 400,
          detail: e.toString(),
        ),
      );
    }
  }

  @override
  Future<AuthState> registerOwnerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? district,
  }) async {
    try {
      final result = await _remoteDataSource.registerOwnerWithEmail(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
        district: district,
      );

      final resolvedEmail =
          (result['email'] as String?)?.trim().toLowerCase() ??
          email.trim().toLowerCase();
      if (result['requiresOtp'] == true || result['verificationRequired'] == true) {
        return AuthOtpVerificationRequired(
          email: resolvedEmail,
          message: 'A 6-digit verification code has been sent to $resolvedEmail.',
        );
      }

      final session = _requireSession(result);
      await _persistSession(session);
      return AuthAuthenticated(session);
    } on ApiException catch (e) {
      return AuthError(e.problemDetails);
    } catch (e) {
      return AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:registration-failed',
          title: 'Registration Failed',
          status: 400,
          detail: e.toString(),
        ),
      );
    }
  }

  @override
  Future<AuthState> verifyOwnerOtp({
    required String email,
    required String code,
  }) async {
    try {
      final result = await _remoteDataSource.verifyOwnerOtp(
        email: email,
        code: code,
      );

      final session = _requireSession(result);
      await _persistSession(session);
      return AuthAuthenticated(session);
    } on ApiException catch (e) {
      return AuthError(e.problemDetails);
    } catch (e) {
      return AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:otp-failed',
          title: 'Verification Failed',
          status: 400,
          detail: e.toString(),
        ),
      );
    }
  }

  @override
  Future<ProblemDetails?> resendOwnerOtp({required String email}) =>
      _executeAction(
        () => _remoteDataSource.resendOwnerOtp(email: email),
        fallbackTitle: 'Resend OTP Failed',
        fallbackType: 'urn:buildzync:error:otp-resend-failed',
      );

  @override
  Future<ProblemDetails?> startPasswordRecovery({required String email}) =>
      _executeAction(
        () => _remoteDataSource.startPasswordRecovery(email: email),
        fallbackTitle: 'Recovery Request Failed',
        fallbackType: 'urn:buildzync:error:recovery-start-failed',
      );

  @override
  Future<ProblemDetails?> verifyPasswordRecovery({
    required String email,
    required String code,
  }) =>
      _executeAction(
        () => _remoteDataSource.verifyPasswordRecovery(
          email: email,
          code: code,
        ),
        fallbackTitle: 'Recovery Verification Failed',
        fallbackType: 'urn:buildzync:error:recovery-verify-failed',
      );

  @override
  Future<ProblemDetails?> completePasswordRecovery({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _executeAction(
        () => _remoteDataSource.completePasswordRecovery(
          email: email,
          code: code,
          newPassword: newPassword,
        ),
        fallbackTitle: 'Password Reset Failed',
        fallbackType: 'urn:buildzync:error:recovery-complete-failed',
      );

  Future<ProblemDetails?> _executeAction(
    Future<Map<String, dynamic>> Function() action, {
    required String fallbackTitle,
    required String fallbackType,
  }) async {
    try {
      await action();
      return null;
    } on ApiException catch (e) {
      return e.problemDetails;
    } catch (e) {
      return ProblemDetails(
        type: fallbackType,
        title: fallbackTitle,
        status: 400,
        detail: e.toString(),
      );
    }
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
    try {
      final receipt = await _remoteDataSource.completeGoogleOnboarding(
        onboardingTicket: ticketId,
        userCategory: 'OWNER',
        profile: {
          'fullName': fullName,
          'phoneNumber': phoneNumber,
          'district': district,
          'preferredLanguage': preferredLanguage,
        },
        consentVersion: consentVersion,
        password: password,
      );

      final rawSession = receipt['session'];
      final sessionData = rawSession is Map<String, dynamic>
          ? rawSession
          : receipt;
      final sessionPayload = <String, dynamic>{...sessionData};
      if (sessionPayload['userId'] == null && receipt['userId'] != null) {
        sessionPayload['userId'] = receipt['userId'];
      }
      sessionPayload['fullName'] ??= fullName;
      sessionPayload['phoneNumber'] ??= phoneNumber;
      sessionPayload['district'] ??= district;
      sessionPayload['preferredLanguage'] ??= preferredLanguage;
      sessionPayload['userCategory'] ??= 'OWNER';
      final session = _requireSession(sessionPayload);

      await _persistSession(session);
      return AuthAuthenticated(session);
    } on ApiException catch (e) {
      return AuthError(e.problemDetails);
    } catch (e) {
      return AuthError(
        ProblemDetails(
          type: 'urn:buildzync:error:onboarding-failed',
          title: 'Onboarding Failed',
          status: 400,
          detail: e.toString(),
        ),
      );
    }
  }

  @override
  Future<AuthState> restoreSession() {
    final activeRefresh = _refreshCoordinatorInFlight;
    if (activeRefresh != null) {
      return activeRefresh;
    }

    final activeRestore = _restoreInFlight;
    if (activeRestore != null) {
      return activeRestore;
    }

    final restore = _restoreSessionFromStorage();
    _restoreInFlight = restore;
    return restore.whenComplete(() {
      if (identical(_restoreInFlight, restore)) {
        _restoreInFlight = null;
      }
    });
  }

  Future<AuthState> _restoreSessionFromStorage() async {
    final generation = _sessionGeneration;
    try {
      final raw = await _storageService.read(_sessionStorageKey);
      if (raw == null || generation != _sessionGeneration) {
        return const AuthUnauthenticated();
      }

      final json = jsonDecode(raw) as Map<String, dynamic>;
      final session = _requireSession(json, requireFutureExpiry: false);

      if (session.isExpired) {
        return await _executeRefresh(session, expectedGeneration: generation);
      }

      // Verify with the backend that this stored token is actually accepted
      // (protects against backend signing-key rotation, revoked sessions, or DB resets).
      final bool isAcceptedByServer;
      try {
        isAcceptedByServer = await _remoteDataSource.verifyActiveSession(
          accessToken: session.accessToken,
        );
      } catch (_) {
        // Transient network / cold-start timeout: preserve the valid unexpired
        // stored session instead of unexpectedly logging the user out.
        if (generation != _sessionGeneration) {
          return const AuthUnauthenticated();
        }
        return AuthAuthenticated(session);
      }

      if (!isAcceptedByServer) {
        return await _executeRefresh(session, expectedGeneration: generation);
      }

      if (generation != _sessionGeneration) {
        return const AuthUnauthenticated();
      }

      return AuthAuthenticated(session);
    } on UnauthorizedException {
      await _storageService.delete(_sessionStorageKey);
      return const AuthUnauthenticated();
    } on ApiException catch (e) {
      final status = e.problemDetails.status;
      if (status == 401 || status == 403) {
        await _storageService.delete(_sessionStorageKey);
        return const AuthUnauthenticated();
      }
      // Transient 5xx / server cold-start error: preserve stored credentials so
      // the user is not forced to re-enter their password once the server recovers.
      return const AuthUnauthenticated();
    } catch (_) {
      // Transient network / timeout failure: do NOT wipe stored refresh token.
      return const AuthUnauthenticated();
    }
  }

  @override
  Future<AuthState> refreshSession() async {
    final generation = _sessionGeneration;
    final activeRefresh = _refreshCoordinatorInFlight;
    if (activeRefresh != null) {
      return activeRefresh;
    }

    final activeRestore = _restoreInFlight;
    if (activeRestore != null) {
      return activeRestore;
    }

    try {
      final raw = await _storageService.read(_sessionStorageKey);
      if (raw == null || generation != _sessionGeneration) {
        return const AuthUnauthenticated();
      }

      final json = jsonDecode(raw) as Map<String, dynamic>;
      final session = _requireSession(json, requireFutureExpiry: false);

      return await _executeRefresh(session, expectedGeneration: generation);
    } on UnauthorizedException {
      await _storageService.delete(_sessionStorageKey);
      return const AuthUnauthenticated();
    } on ApiException catch (e) {
      final status = e.problemDetails.status;
      if (status == 401 || status == 403) {
        await _storageService.delete(_sessionStorageKey);
        return const AuthUnauthenticated();
      }
      // Transient 5xx / server cold-start error: preserve stored credentials so
      // the user is not forced to re-enter their password once the server recovers.
      return const AuthUnauthenticated();
    } catch (_) {
      // Transient network / timeout failure: do NOT wipe stored refresh token.
      return const AuthUnauthenticated();
    }
  }

  Future<AuthState> _executeRefresh(
    UserSession session, {
    int? expectedGeneration,
  }) {
    final active = _refreshCoordinatorInFlight;
    if (active != null) {
      return active;
    }

    final operation = _performRefresh(
      session,
      expectedGeneration: expectedGeneration ?? _sessionGeneration,
    );
    _refreshCoordinatorInFlight = operation;
    return operation.whenComplete(() {
      if (identical(_refreshCoordinatorInFlight, operation)) {
        _refreshCoordinatorInFlight = null;
      }
    });
  }

  Future<AuthState> _performRefresh(
    UserSession session, {
    required int expectedGeneration,
  }) async {
    try {
      if (expectedGeneration != _sessionGeneration) {
        return const AuthUnauthenticated();
      }
      if (session.refreshToken == null || session.refreshToken!.trim().isEmpty) {
        await _storageService.delete(_sessionStorageKey);
        return const AuthUnauthenticated();
      }

      final refreshed = await _remoteDataSource.refreshSession(
        refreshToken: session.refreshToken!,
      );

      // SECURITY SAFEGUARD: If signOut was called while refresh was in-flight,
      // drop the late result and ensure the session is not resurrected.
      if (expectedGeneration != _sessionGeneration) {
        return const AuthUnauthenticated();
      }

      // Require the refresh endpoint itself to return a fresh accessToken and expiresAt
      // so an empty/invalid refresh payload never falls back to stale session fields.
      final freshToken = (refreshed['accessToken'] as String?)?.trim() ?? '';
      final freshExpiryRaw = refreshed['expiresAt'];
      final freshExpiry = freshExpiryRaw is String
          ? DateTime.tryParse(freshExpiryRaw)
          : null;
      if (freshToken.isEmpty ||
          freshExpiry == null ||
          !freshExpiry.isAfter(DateTime.now())) {
        throw const FormatException(
          'Refresh response did not contain a valid rotated BuildZync access token.',
        );
      }

      final merged = <String, dynamic>{
        ...session.toJson(),
        ...refreshed,
      };
      final newSession = _requireSession(merged);
      await _persistSession(newSession);
      return AuthAuthenticated(newSession);
    } on UnauthorizedException {
      await _storageService.delete(_sessionStorageKey);
      return const AuthUnauthenticated();
    } on ApiException catch (e) {
      final status = e.problemDetails.status;
      if (status == 401 || status == 403) {
        await _storageService.delete(_sessionStorageKey);
        return const AuthUnauthenticated();
      }
      // Transient 5xx / server cold-start error: preserve stored credentials so
      // the user is not forced to re-enter their password once the server recovers.
      return const AuthUnauthenticated();
    } catch (_) {
      // Transient network / timeout failure: do NOT wipe stored refresh token.
      return const AuthUnauthenticated();
    }
  }

  @override
  Future<void> signOut() async {
    _sessionGeneration++;
    _restoreInFlight = null;
    _refreshCoordinatorInFlight = null;
    String? accessToken;
    try {
      final raw = await _storageService.read(_sessionStorageKey);
      if (raw != null) {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        accessToken = json['accessToken'] as String?;
      }
    } catch (_) {
      // Ignore storage read errors; proceed to delete local credentials
    } finally {
      await _storageService.delete(_sessionStorageKey);
    }

    // Revoke server & Google sessions in the background so local sign-out
    // completes immediately without stalling the UI on network timeouts.
    _revokeRemoteAndGoogleSession(accessToken).ignore();
  }

  Future<void> _revokeRemoteAndGoogleSession(String? accessToken) async {
    if (accessToken != null && accessToken.trim().isNotEmpty) {
      try {
        await _remoteDataSource
            .signOut(accessToken: accessToken)
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        // Best-effort server revocation; local session is already purged
      }
    }

    try {
      final googleAdapter = _googleSignInAdapter;
      if (googleAdapter != null) {
        await googleAdapter.signOut().timeout(const Duration(seconds: 2));
      }
    } catch (_) {
      // Best-effort Google SDK session reset
    }
  }

  Future<void> _persistSession(UserSession session) async {
    await _storageService.write(
      _sessionStorageKey,
      jsonEncode(session.toJson()),
    );
  }

  UserSession _requireSession(
    Map<String, dynamic> json, {
    bool requireFutureExpiry = true,
  }) {
    final session = UserSession.fromJson(json);
    final expiresAtRaw = json['expiresAt'];
    final expiresAt = expiresAtRaw is String
        ? DateTime.tryParse(expiresAtRaw)
        : null;
    if (session.userId.trim().isEmpty ||
        session.accessToken.trim().isEmpty ||
        expiresAt == null ||
        (requireFutureExpiry && !expiresAt.isAfter(DateTime.now()))) {
      throw const FormatException(
        'The authentication response did not contain a valid active BuildZync session.',
      );
    }
    return session.copyWith(expiresAt: expiresAt);
  }
}
