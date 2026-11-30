import '../../../core/errors/problem_details.dart';
import 'onboarding_ticket.dart';
import 'user_session.dart';

/// Sealed class representing the reactive authentication state of the Owner app.
sealed class AuthState {
  const AuthState();

  bool get isAuthenticated => this is AuthAuthenticated;
  bool get isAuthenticating => this is AuthAuthenticating;
  bool get isOnboardingRequired => this is AuthOnboardingRequired;
  bool get isOtpVerificationRequired => this is AuthOtpVerificationRequired;
  bool get isUnauthenticated => this is AuthUnauthenticated;
  bool get isError => this is AuthError;
  bool get isGuest => !isAuthenticated;

  UserSession? get sessionOrNull => switch (this) {
        AuthAuthenticated(:final session) => session,
        _ => null,
      };
}

/// User is not signed in and has no active or stored session.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// An authentication or onboarding operation is currently in flight.
final class AuthAuthenticating extends AuthState {
  final String? message;
  const AuthAuthenticating({this.message});
}

/// The user is successfully authenticated with a valid BuildZync session.
final class AuthAuthenticated extends AuthState {
  final UserSession session;
  const AuthAuthenticated(this.session);
}

/// The user signed in via Google OIDC for the first time; mandatory onboarding is required.
final class AuthOnboardingRequired extends AuthState {
  final OnboardingTicket ticket;
  const AuthOnboardingRequired(this.ticket);
}

/// The user registered (or signed into a pending account) and must verify a 6-digit email OTP.
final class AuthOtpVerificationRequired extends AuthState {
  final String email;
  final String? message;
  const AuthOtpVerificationRequired({
    required this.email,
    this.message,
  });
}

/// An authentication attempt failed or was cancelled by user.
final class AuthError extends AuthState {
  final ProblemDetails error;
  const AuthError(this.error);
}
