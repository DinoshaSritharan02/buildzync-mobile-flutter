import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/problem_details.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../data/auth_remote_data_source.dart';
import '../../data/auth_repository.dart';
import '../../data/auth_repository_impl.dart';
import '../../data/google_sign_in_adapter.dart';
import '../../domain/auth_state.dart';

/// Provider for the remote data source
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final dio = ref.watch(dioProvider);
  return AuthRemoteDataSource(dio);
});

/// Provider for the production [AuthRepository] backed by BuildZync Identity API + Google Sign-In SDK.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remoteSource = ref.watch(authRemoteDataSourceProvider);
  final storageService = ref.watch(secureStorageProvider);
  return AuthRepositoryImpl(
    remoteSource,
    storageService,
    googleSignInAdapter: GoogleSignInSdkAdapter(),
  );
});

/// Notifier managing reactive authentication session states for BuildZync Owner App.
class AuthNotifier extends Notifier<AuthState> {
  Future<void>? _restoreFuture;

  @override
  AuthState build() {
    ref.listen<int>(sessionExpiredSignalProvider, (previous, next) {
      if (previous != null && next != previous && state is AuthAuthenticated) {
        ref.invalidate(profileNotifierProvider);
        state = const AuthUnauthenticated();
      }
    });
    return const AuthUnauthenticated();
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  /// Attempts to restore previously persisted session.
  Future<void> restoreSession() {
    final active = _restoreFuture;
    if (active != null) return active;

    final future = _runRestoreSession();
    _restoreFuture = future;
    return future.whenComplete(() {
      if (identical(_restoreFuture, future)) {
        _restoreFuture = null;
      }
    });
  }

  Future<void> _runRestoreSession() async {
    state = const AuthAuthenticating(message: 'Restoring session...');
    try {
      final result = await _repository.restoreSession();
      state = result;
    } catch (_) {
      state = const AuthUnauthenticated();
    }
  }

  /// Initiates Google OIDC Authentication flow.
  Future<void> signInWithGoogle({
    String? returnRoute,
    bool replaceOldestSession = false,
  }) async {
    state = const AuthAuthenticating(message: 'Connecting to Google...');
    final result = await _repository.initiateGoogleAuth(
      returnRoute: returnRoute,
      replaceOldestSession: replaceOldestSession,
    );
    state = result;
  }

  /// Prepares a Google OAuth attempt for Flutter Web GIS rendered button.
  Future<GoogleWebAttemptResult> prepareGoogleWebAttempt({
    String? returnRoute,
  }) =>
      _repository.prepareGoogleWebAttempt(returnRoute: returnRoute);

  /// Completes Google sign-in on Flutter Web using an ID token returned by GIS.
  Future<void> completeGoogleWebSignIn({
    required String attemptId,
    required String state,
    required String idToken,
    bool replaceOldestSession = false,
  }) async {
    this.state = const AuthAuthenticating(message: 'Verifying Google account...');
    final result = await _repository.completeGoogleWebProof(
      attemptId: attemptId,
      state: state,
      idToken: idToken,
      replaceOldestSession: replaceOldestSession,
    );
    this.state = result;
  }

  /// Signs in using registered email & password credentials.
  Future<void> signInWithEmail(
    String email,
    String password, {
    bool replaceOldestSession = false,
  }) async {
    state = AuthAuthenticating(
      message: replaceOldestSession
          ? 'Signing out oldest device...'
          : 'Verifying credentials...',
    );
    final result = await _repository.signInWithEmail(
      email,
      password,
      replaceOldestSession: replaceOldestSession,
    );
    state = result;
  }

  /// Registers a new Project Owner account and triggers 6-digit email OTP verification.
  Future<void> registerOwnerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? district,
  }) async {
    state = const AuthAuthenticating(message: 'Creating Owner account...');
    final result = await _repository.registerOwnerWithEmail(
      fullName: fullName,
      email: email,
      password: password,
      phone: phone,
      district: district,
    );
    state = result;
  }

  /// Verifies 6-digit registration OTP and activates the Project Owner session.
  Future<void> verifyOwnerOtp({
    required String email,
    required String code,
  }) async {
    state = const AuthAuthenticating(message: 'Verifying OTP code...');
    final result = await _repository.verifyOwnerOtp(email: email, code: code);
    state = result;
  }

  /// Re-issues a 6-digit verification OTP to the Owner email.
  Future<ProblemDetails?> resendOwnerOtp({required String email}) =>
      _repository.resendOwnerOtp(email: email);

  /// Sends a 6-digit password recovery code to the Owner email.
  Future<ProblemDetails?> startPasswordRecovery({required String email}) =>
      _repository.startPasswordRecovery(email: email);

  /// Verifies the recovery OTP without consuming it (unlocks password step).
  Future<ProblemDetails?> verifyPasswordRecovery({
    required String email,
    required String code,
  }) =>
      _repository.verifyPasswordRecovery(email: email, code: code);

  /// Completes password recovery with the 6-digit OTP and new password.
  Future<ProblemDetails?> completePasswordRecovery({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _repository.completePasswordRecovery(
        email: email,
        code: code,
        newPassword: newPassword,
      );

  /// Submits first-time Owner onboarding profile details.
  Future<void> submitOnboarding({
    required String ticketId,
    required String fullName,
    required String phoneNumber,
    required String district,
    required String consentVersion,
    String preferredLanguage = 'en',
    String? password,
  }) async {
    state = const AuthAuthenticating(message: 'Creating Owner account...');
    final result = await _repository.completeOnboarding(
      ticketId: ticketId,
      fullName: fullName,
      phoneNumber: phoneNumber,
      district: district,
      consentVersion: consentVersion,
      preferredLanguage: preferredLanguage,
      password: password,
    );
    state = result;
  }

  /// Signs out and clears credentials immediately.
  Future<void> signOut() async {
    try {
      await _repository.signOut().timeout(const Duration(seconds: 2));
    } catch (_) {
      // Always leave the authenticated UI, even if cleanup fails or times out.
    } finally {
      ref.invalidate(profileNotifierProvider);
      state = const AuthUnauthenticated();
    }
  }

  /// Clears error state back to unauthenticated.
  void clearError() {
    if (state is AuthError) {
      state = const AuthUnauthenticated();
    }
  }
}

/// Main Riverpod provider exposing the authentication state to the entire application.
final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
