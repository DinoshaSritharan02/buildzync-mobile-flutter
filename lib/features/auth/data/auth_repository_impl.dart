import 'dart:convert';

import '../../../core/errors/exceptions.dart';
import '../../../core/errors/problem_details.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../domain/auth_state.dart';
import '../domain/user_session.dart';
import 'auth_remote_data_source.dart';
import 'auth_repository.dart';

/// Production implementation of [AuthRepository] integrating with Dev1 endpoints (API v2.4).
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;
  final SecureStorageService _storageService;

  static const String _sessionStorageKey = 'buildzync_owner_session';
  Future<AuthState>? _restoreInFlight;

  AuthRepositoryImpl(this._remoteDataSource, this._storageService);

  @override
  Future<AuthState> initiateGoogleAuth({String? returnRoute}) async {
    // The real Google Sign-In SDK/proof adapter is not present in this app yet.
    // Fail closed instead of sending a fabricated ID token to the identity API.
    // `returnRoute` remains part of the repository interface for the future provider flow.
    return AuthError(
      const ProblemDetails(
        type: 'urn:buildzync:error:google-provider-not-configured',
        title: 'Google Sign-In is not configured',
        status: 501,
        detail: 'No authentication request was sent. Configure the approved Google provider adapter first.',
      ),
    );
  }

  @override
  Future<AuthState> signInWithEmail(String email, String password) async {
    try {
      final result = await _remoteDataSource.signInWithCredentials(
        email: email,
        password: password,
      );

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
  Future<AuthState> completeOnboarding({
    required String ticketId,
    required String fullName,
    required String phoneNumber,
    required String district,
    required String consentVersion,
    String preferredLanguage = 'en',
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
    try {
      final raw = await _storageService.read(_sessionStorageKey);
      if (raw == null) {
        return const AuthUnauthenticated();
      }

      final json = jsonDecode(raw) as Map<String, dynamic>;
      final session = _requireSession(json, requireFutureExpiry: false);

      if (session.isExpired) {
        if (session.refreshToken != null) {
          final refreshed = await _remoteDataSource.refreshSession(
            refreshToken: session.refreshToken!,
          );
          final newSession = _requireSession(refreshed);
          await _persistSession(newSession);
          return AuthAuthenticated(newSession);
        } else {
          await _storageService.delete(_sessionStorageKey);
          return const AuthUnauthenticated();
        }
      }

      return AuthAuthenticated(session);
    } catch (_) {
      await _storageService.delete(_sessionStorageKey);
      return const AuthUnauthenticated();
    }
  }

  @override
  Future<void> signOut() async {
    try {
      final raw = await _storageService.read(_sessionStorageKey);
      if (raw != null) {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final token = json['accessToken'] as String?;
        if (token != null) {
          await _remoteDataSource.signOut(accessToken: token);
        }
      }
    } catch (_) {
      // Ignore network errors on sign out; local purge is guaranteed
    } finally {
      await _storageService.delete(_sessionStorageKey);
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
