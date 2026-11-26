import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/problem_details.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/auth_remote_data_source.dart';
import '../../data/auth_repository.dart';
import '../../data/auth_repository_impl.dart';
import '../../data/fake_auth_repository.dart';
import '../../domain/auth_state.dart';

/// Provider for the remote data source
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final dio = ref.watch(dioProvider);
  return AuthRemoteDataSource(dio);
});

/// Mock auth is disabled at runtime across all builds; only unit tests override
/// this provider explicitly when injecting test doubles.
final isMockAuthEnabledProvider = Provider<bool>((ref) => false);

/// Configures FakeAuthRepository instance for development testing.
/// Supports `--dart-define=MOCK_NEW_USER=true` to test the first-time Owner onboarding flow.
final fakeAuthRepositoryProvider = Provider<FakeAuthRepository>((ref) {
  const isNewUser = bool.fromEnvironment('MOCK_NEW_USER', defaultValue: false);
  return FakeAuthRepository(simulateNewUser: isNewUser);
});

/// Provider for AuthRepository.
///
/// In explicit mock development mode (and NOT release mode), injects [FakeAuthRepository].
/// By default and in release builds, injects [AuthRepositoryImpl] for real Dev1 backend integration (M1-09).
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final isMock = ref.watch(isMockAuthEnabledProvider);
  if (isMock && !kReleaseMode) {
    return ref.watch(fakeAuthRepositoryProvider);
  }
  final remoteSource = ref.watch(authRemoteDataSourceProvider);
  final storageService = ref.watch(secureStorageProvider);
  return AuthRepositoryImpl(remoteSource, storageService);
});

/// Notifier managing reactive authentication session states for BuildZync Owner App.
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthUnauthenticated();
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  /// Attempts to restore previously persisted session.
  Future<void> restoreSession() async {
    state = const AuthAuthenticating(message: 'Restoring session...');
    final result = await _repository.restoreSession();
    state = result;
  }

  /// Initiates Google OIDC Authentication flow.
  Future<void> signInWithGoogle({String? returnRoute}) async {
    state = const AuthAuthenticating(message: 'Connecting to Google...');
    final result = await _repository.initiateGoogleAuth(returnRoute: returnRoute);
    state = result;
  }

  /// Signs in using registered email & password credentials.
  Future<void> signInWithEmail(String email, String password) async {
    state = const AuthAuthenticating(message: 'Verifying credentials...');
    final result = await _repository.signInWithEmail(email, password);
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
  }) async {
    state = const AuthAuthenticating(message: 'Creating Owner account...');
    final result = await _repository.completeOnboarding(
      ticketId: ticketId,
      fullName: fullName,
      phoneNumber: phoneNumber,
      district: district,
      consentVersion: consentVersion,
      preferredLanguage: preferredLanguage,
    );
    state = result;
  }

  /// Signs out and clears credentials.
  Future<void> signOut() async {
    state = const AuthAuthenticating(message: 'Signing out...');
    await _repository.signOut();
    state = const AuthUnauthenticated();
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
