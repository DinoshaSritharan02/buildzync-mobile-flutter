import '../domain/auth_state.dart';

/// Repository contract for Owner authentication and session management
/// adhering to BZ-CONTRACT-AUTH-001 and API v2.4.
abstract interface class AuthRepository {
  /// Initiates Google OpenID Connect flow.
  /// If existing user, resolves to [AuthAuthenticated].
  /// If new user, resolves to [AuthOnboardingRequired] with ticket.
  /// If cancelled or network failure, resolves to [AuthError].
  Future<AuthState> initiateGoogleAuth({String? returnRoute});

  /// Signs in using existing email & password credentials.
  Future<AuthState> signInWithEmail(String email, String password);

  /// Completes mandatory onboarding for a new Google-verified identity.
  Future<AuthState> completeOnboarding({
    required String ticketId,
    required String fullName,
    required String phoneNumber,
    required String district,
    required String consentVersion,
    String preferredLanguage = 'en',
  });

  /// Restores session from secure storage and validates expiry/refresh.
  Future<AuthState> restoreSession();

  /// Explicitly refreshes the current session using the stored refresh token.
  Future<AuthState> refreshSession();

  /// Logs out of BuildZync, revoking the session token and clearing storage.
  Future<void> signOut();
}
