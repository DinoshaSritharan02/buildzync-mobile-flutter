import '../../../core/errors/problem_details.dart';
import '../domain/auth_state.dart';

/// Prepared Google OAuth attempt metadata for Flutter Web GIS rendered button sign-in.
class GoogleWebAttempt {
  final String clientId;
  final String attemptId;
  final String state;
  final String nonce;

  const GoogleWebAttempt({
    required this.clientId,
    required this.attemptId,
    required this.state,
    required this.nonce,
  });
}

class GoogleWebAttemptResult {
  final GoogleWebAttempt? attempt;
  final String? error;

  const GoogleWebAttemptResult({this.attempt, this.error});
}

/// Repository contract for Owner authentication and session management
/// adhering to BZ-CONTRACT-AUTH-001 and API v2.4.
abstract interface class AuthRepository {
  /// Initiates Google OpenID Connect flow.
  /// If existing user, resolves to [AuthAuthenticated].
  /// If new user, resolves to [AuthOnboardingRequired] with ticket.
  /// If cancelled or network failure, resolves to [AuthError].
  Future<AuthState> initiateGoogleAuth({
    String? returnRoute,
    bool replaceOldestSession = false,
  });

  /// Prepares a Google OAuth attempt for Flutter Web rendered GIS button.
  Future<GoogleWebAttemptResult> prepareGoogleWebAttempt({String? returnRoute});

  /// Exchanges a Web GIS `idToken` against a prepared attempt.
  Future<AuthState> completeGoogleWebProof({
    required String attemptId,
    required String state,
    required String idToken,
    bool replaceOldestSession = false,
  });

  /// Signs in using existing email & password credentials.
  Future<AuthState> signInWithEmail(
    String email,
    String password, {
    bool replaceOldestSession = false,
  });

  /// Registers a new Project Owner account with email & password and sends a 6-digit OTP.
  Future<AuthState> registerOwnerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? district,
  });

  /// Verifies the 6-digit email OTP for a pending Project Owner registration.
  Future<AuthState> verifyOwnerOtp({
    required String email,
    required String code,
  });

  /// Re-issues a 6-digit email OTP for a pending Project Owner registration.
  Future<ProblemDetails?> resendOwnerOtp({required String email});

  /// Initiates password recovery by sending a 6-digit OTP to the account email.
  Future<ProblemDetails?> startPasswordRecovery({required String email});

  /// Verifies the recovery OTP without consuming it (unlocks password step).
  Future<ProblemDetails?> verifyPasswordRecovery({
    required String email,
    required String code,
  });

  /// Completes password recovery with the 6-digit OTP and new password.
  Future<ProblemDetails?> completePasswordRecovery({
    required String email,
    required String code,
    required String newPassword,
  });

  /// Completes mandatory onboarding for a new Google-verified identity.
  Future<AuthState> completeOnboarding({
    required String ticketId,
    required String fullName,
    required String phoneNumber,
    required String district,
    required String consentVersion,
    String preferredLanguage = 'en',
    String? password,
  });

  /// Restores session from secure storage and validates expiry/refresh.
  Future<AuthState> restoreSession();

  /// Explicitly refreshes the current session using the stored refresh token.
  Future<AuthState> refreshSession();

  /// Logs out of BuildZync, revoking the session token and clearing storage.
  Future<void> signOut();
}
