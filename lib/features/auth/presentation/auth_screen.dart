import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../core/utils/gmail_validator.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/buildzync_button.dart';
import '../../../shared/widgets/google_sign_in_button.dart';
import '../data/auth_repository.dart';
import '../domain/auth_state.dart';
import 'providers/auth_providers.dart';
import 'widgets/web_google_sign_in_button.dart';

/// OWN-SCR-004: Authentication Workspace (AuthWorkspaceScreen)
/// Authentic BuildZync Project Owner Prototype layout:
/// - Dark Navy AppBar with centered BuildZync logo & title
/// - AppBackground with architectural blueprint watermark
/// - Segmented mode switcher ('Sign In' vs 'Create Account')
/// - Card container with 'PROJECT OWNER PORTAL' pill
/// - Authentic GoogleSignInButton with multi-colored logo
/// - Email/Password form with responsive keyboard-safe layout
/// - 256-bit SSL encrypted security footer
class AuthScreen extends ConsumerStatefulWidget {
  final String initialMode;

  const AuthScreen({super.key, this.initialMode = 'login'});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _districtController = TextEditingController();
  final _otpController = TextEditingController();
  final _recoveryEmailController = TextEditingController();
  final _recoveryCodeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late String _currentMode;
  String _otpEmail = '';
  String? _infoMessage;
  String? _localError;
  bool _recoveryCodeSent = false;
  bool _recoveryOtpVerified = false;
  bool _actionBusy = false;
  bool _obscurePassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  String _lastSignInMethod = 'email';
  GoogleWebAttempt? _webGoogleAttempt;
  String? _webGoogleInitError;
  bool _webGoogleLoading = false;
  String? _lastWebIdToken;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.initialMode;
    if (kIsWeb) {
      Future.microtask(_loadWebGoogleAttempt);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _districtController.dispose();
    _otpController.dispose();
    _recoveryEmailController.dispose();
    _recoveryCodeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');
  static final RegExp _slPhoneRegex = RegExp(r'^(\+94|0)?7[0-9]{8}$');

  String? _validateEmail(
    String? value, {
    String emptyMessage = 'Please enter your email',
    bool gmailOnly = false,
  }) {
    if (gmailOnly) {
      return validateStrictGmailAddress(value, emptyMessage: emptyMessage);
    }
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return emptyMessage;
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  void _onSignInWithEmail({bool replaceOldestSession = false}) {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _localError = null;
      _infoMessage = null;
      _lastSignInMethod = 'email';
    });
    if (_currentMode == 'register') {
      ref
          .read(authNotifierProvider.notifier)
          .registerOwnerWithEmail(
            fullName: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
            phone: _phoneController.text.trim(),
            district: _districtController.text.trim(),
          );
      return;
    }

    ref
        .read(authNotifierProvider.notifier)
        .signInWithEmail(
          _emailController.text.trim(),
          _passwordController.text,
          replaceOldestSession: replaceOldestSession,
        );
  }

  Future<void> _onVerifyOtp() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _localError = null;
      _infoMessage = null;
    });
    await ref
        .read(authNotifierProvider.notifier)
        .verifyOwnerOtp(
          email: _otpEmail.trim(),
          code: _otpController.text.trim(),
        );
  }

  Future<void> _onResendOtp() async {
    if (_otpEmail.trim().isEmpty) return;
    setState(() {
      _actionBusy = true;
      _localError = null;
      _infoMessage = null;
    });
    try {
      final err = await ref
          .read(authNotifierProvider.notifier)
          .resendOwnerOtp(email: _otpEmail.trim());
      if (!mounted) return;
      if (err != null) {
        setState(() => _localError = err.detail ?? err.title);
      } else {
        setState(
          () => _infoMessage =
              'Fresh 6-digit verification code sent to $_otpEmail.',
        );
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _onSendRecoveryCode() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final targetEmail = _recoveryEmailController.text.trim().toLowerCase();
    setState(() {
      _actionBusy = true;
      _localError = null;
      _infoMessage = null;
    });
    try {
      final err = await ref
          .read(authNotifierProvider.notifier)
          .startPasswordRecovery(email: targetEmail);
      if (!mounted) return;
      if (err != null) {
        setState(() => _localError = err.detail ?? err.title);
      } else {
        setState(() {
          _recoveryCodeSent = true;
          _recoveryOtpVerified = false;
          _recoveryCodeController.clear();
          _newPasswordController.clear();
          _confirmPasswordController.clear();
          _infoMessage =
              '6-digit recovery verification code sent to $targetEmail.';
        });
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _onVerifyRecoveryCode() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final targetEmail = _recoveryEmailController.text.trim().toLowerCase();
    setState(() {
      _actionBusy = true;
      _localError = null;
      _infoMessage = null;
    });
    try {
      final err = await ref
          .read(authNotifierProvider.notifier)
          .verifyPasswordRecovery(
            email: targetEmail,
            code: _recoveryCodeController.text.trim(),
          );
      if (!mounted) return;
      if (err != null) {
        setState(() => _localError = err.detail ?? err.title);
      } else {
        setState(() {
          _recoveryOtpVerified = true;
          _infoMessage =
              'Recovery code verified. Set a new password different from your current one.';
        });
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _onCompleteRecovery() async {
    if (!_recoveryOtpVerified) {
      setState(
        () => _localError =
            'Verify your 6-digit recovery code before setting a new password.',
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final targetEmail = _recoveryEmailController.text.trim().toLowerCase();
    setState(() {
      _actionBusy = true;
      _localError = null;
      _infoMessage = null;
    });
    try {
      final err = await ref
          .read(authNotifierProvider.notifier)
          .completePasswordRecovery(
            email: targetEmail,
            code: _recoveryCodeController.text.trim(),
            newPassword: _newPasswordController.text,
          );
      if (!mounted) return;
      if (err != null) {
        setState(() => _localError = err.detail ?? err.title);
      } else {
        setState(() {
          _currentMode = 'login';
          _emailController.text = targetEmail;
          _passwordController.clear();
          _recoveryCodeSent = false;
          _recoveryOtpVerified = false;
          _infoMessage =
              'Password updated successfully. Sign in with your new password.';
        });
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _loadWebGoogleAttempt() async {
    if (!kIsWeb || _webGoogleLoading) return;
    setState(() {
      _webGoogleLoading = true;
      _webGoogleInitError = null;
    });
    String? intendedRoute;
    try {
      intendedRoute = GoRouterState.of(context).uri.queryParameters['intendedRoute'];
    } catch (_) {}

    final result = await ref
        .read(authNotifierProvider.notifier)
        .prepareGoogleWebAttempt(returnRoute: intendedRoute);
    if (!mounted) return;
    setState(() {
      _webGoogleLoading = false;
      _webGoogleAttempt = result.attempt;
      _webGoogleInitError = result.error;
    });
  }

  void _onWebGoogleCredential(String idToken, {bool replaceOldestSession = false}) {
    final attempt = _webGoogleAttempt;
    if (attempt == null) return;
    setState(() {
      _localError = null;
      _infoMessage = null;
      _lastSignInMethod = 'google';
      _lastWebIdToken = idToken;
    });
    ref.read(authNotifierProvider.notifier).completeGoogleWebSignIn(
          attemptId: attempt.attemptId,
          state: attempt.state,
          idToken: idToken,
          replaceOldestSession: replaceOldestSession,
        );
  }

  void _onSignInWithGoogle({bool replaceOldestSession = false}) {
    _lastSignInMethod = 'google';
    String? intendedRoute;
    try {
      intendedRoute = GoRouterState.of(context)
          .uri
          .queryParameters['intendedRoute'];
    } catch (_) {
      // Safe fallback when not mounted under GoRouter (e.g. isolated widget tests)
    }
    ref.read(authNotifierProvider.notifier).signInWithGoogle(
          returnRoute: intendedRoute,
          replaceOldestSession: replaceOldestSession,
        );
  }

  void _onReplaceOldestSessionAndSignIn() {
    if (_lastSignInMethod == 'google') {
      if (kIsWeb && _lastWebIdToken != null && _webGoogleAttempt != null) {
        _onWebGoogleCredential(_lastWebIdToken!, replaceOldestSession: true);
      } else {
        _onSignInWithGoogle(replaceOldestSession: true);
      }
    } else {
      _onSignInWithEmail(replaceOldestSession: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isAuthenticating || _actionBusy;
    final isLogin = _currentMode == 'login';
    final isRegister = _currentMode == 'register';
    final isOtp = _currentMode == 'otp';
    final isForgot = _currentMode == 'forgot';

    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (next is AuthAuthenticated) {
        String? intendedRoute;
        try {
          intendedRoute = GoRouterState.of(context)
              .uri
              .queryParameters['intendedRoute'];
        } catch (_) {}

        final destination =
            (intendedRoute != null &&
                intendedRoute.isNotEmpty &&
                intendedRoute.startsWith('/'))
            ? intendedRoute
            : RoutePaths.home;

        if (context.mounted) {
          GoRouter.maybeOf(context)?.go(destination);
        }
      } else if (next is AuthOnboardingRequired) {
        if (context.mounted) {
          GoRouter.maybeOf(context)?.go(RoutePaths.onboarding);
        }
      } else if (next is AuthOtpVerificationRequired) {
        if (mounted) {
          setState(() {
            _otpEmail = next.email;
            _currentMode = 'otp';
            _otpController.clear();
            _localError = null;
            _infoMessage =
                next.message ??
                'Enter the 6-digit verification code sent to ${next.email}.';
          });
        }
      } else if (next is AuthError &&
          kIsWeb &&
          _lastSignInMethod == 'google' &&
          next.error.status != 409) {
        _loadWebGoogleAttempt();
      }
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(RoutePaths.welcome);
              }
            },
          ),
          title: Row(
            children: [
              Image.asset(
                'assets/brand/buildzync_logo.png',
                height: 28,
                cacheHeight: 84,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Text(
                  'BuildZync',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Sign In / Register',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: AppTypography.fontSizeButton,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          centerTitle: false,
          titleSpacing: 0,
        ),
        body: AppBackground(
          blueprintOpacity: 0.08,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Segmented Mode Switcher (Sign In / Register)
                      if (isLogin || isRegister) ...[
                        _buildModeSwitcher(isLogin),
                        const SizedBox(height: 16),
                      ],

                      // Card Container
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.cardBorder,
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0C000000),
                              blurRadius: 18,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Portal Badge
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isOtp
                                        ? 'EMAIL VERIFICATION'
                                        : isForgot
                                        ? 'PASSWORD RECOVERY'
                                        : isLogin
                                        ? 'PROJECT OWNER PORTAL'
                                        : 'NEW PROJECT OWNER',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: AppTypography.fontSizeBadge,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Heading & Subhead
                              Text(
                                isOtp
                                    ? 'Verify Your Email'
                                    : isForgot
                                    ? 'Reset Password'
                                    : 'Welcome to BuildZync',
                                style: const TextStyle(
                                  fontSize: AppTypography.fontSizeMainHeading,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isOtp
                                    ? 'Enter the 6-digit verification code dispatched to $_otpEmail.'
                                    : isForgot
                                    ? 'We will email a 6-digit verification code so you can set a new password.'
                                    : isLogin
                                    ? 'Sign in to oversee your construction milestones, contracts, and financial payments.'
                                    : 'Start managing your home building project with full transparency.',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: AppTypography.fontSizeSecondaryBody,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 22),

                              if (_infoMessage != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    _infoMessage!,
                                    style: const TextStyle(
                                      color: AppColors.primaryDark,
                                      fontSize: AppTypography.fontSizeCaption,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Authenticating indicator
                              if (isLoading) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          authState is AuthAuthenticating
                                              ? (authState.message ??
                                                    'Processing request...')
                                              : 'Processing request...',
                                          style: const TextStyle(
                                            color: AppColors.primaryDark,
                                            fontWeight: FontWeight.w600,
                                            fontSize:
                                                AppTypography.fontSizeCaption,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],

                              if (isLogin || isRegister) ...[
                                // Primary: Authentic Google Sign In Button (GIS rendered button on Web, native SDK on Android/iOS)
                                if (kIsWeb) ...[
                                  if (_webGoogleAttempt != null)
                                    WebGoogleSignInButton(
                                      key: ValueKey(
                                        'web_gis_${_webGoogleAttempt!.nonce}',
                                      ),
                                      clientId: _webGoogleAttempt!.clientId,
                                      nonce: _webGoogleAttempt!.nonce,
                                      onCredential: _onWebGoogleCredential,
                                      onError: (msg) {
                                        if (mounted) {
                                          setState(() => _localError = msg);
                                        }
                                      },
                                    )
                                  else if (_webGoogleLoading)
                                    Container(
                                      height: 48,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.cardBorder,
                                        ),
                                      ),
                                      child: const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    )
                                  else
                                    GoogleSignInButton(
                                      key: const Key('btn_google_signin'),
                                      text: _webGoogleInitError != null
                                          ? 'Retry Google Sign-In'
                                          : 'Continue with Google',
                                      isLoading: isLoading,
                                      onPressed: () {
                                        if (_webGoogleInitError != null) {
                                          _loadWebGoogleAttempt();
                                        }
                                      },
                                    ),
                                  if (_webGoogleInitError != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      _webGoogleInitError!,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textMuted,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ] else
                                  GoogleSignInButton(
                                    key: const Key('btn_google_signin'),
                                    text: 'Continue with Google',
                                    isLoading: isLoading,
                                    onPressed: _onSignInWithGoogle,
                                  ),
                                const SizedBox(height: 18),

                                // Divider
                                const Row(
                                  children: [
                                    Expanded(
                                      flex: 1,
                                      child: Divider(
                                        color: AppColors.cardBorder,
                                        thickness: 1,
                                      ),
                                    ),
                                    Flexible(
                                      flex: 3,
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        child: Text(
                                          'or continue with email',
                                          style: TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize:
                                                AppTypography.fontSizeCaption,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 1,
                                      child: Divider(
                                        color: AppColors.cardBorder,
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                              ],

                              if (isOtp) ...[
                                TextFormField(
                                  key: const Key('input_auth_otp'),
                                  controller: _otpController,
                                  keyboardType: TextInputType.number,
                                  maxLength: 6,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: InputDecoration(
                                    labelText: '6-Digit Verification Code',
                                    hintText: '123456',
                                    prefixIcon: const Icon(
                                      Icons.verified_user_outlined,
                                      color: AppColors.textMuted,
                                      size: 20,
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFFAFAFA),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().length != 6) {
                                      return 'Enter the 6-digit verification code';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                BuildZyncButton(
                                  key: const Key('btn_verify_otp'),
                                  text: 'Verify & Activate Account',
                                  icon: Icons.check_circle_outline_rounded,
                                  isLoading: isLoading,
                                  onPressed: isLoading ? null : _onVerifyOtp,
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    TextButton(
                                      key: const Key('btn_resend_otp'),
                                      onPressed: isLoading
                                          ? null
                                          : _onResendOtp,
                                      child: const Text('Resend Code'),
                                    ),
                                    TextButton(
                                      onPressed: isLoading
                                          ? null
                                          : () => setState(() {
                                              _currentMode = 'login';
                                              _localError = null;
                                            }),
                                      child: const Text('Back to Sign In'),
                                    ),
                                  ],
                                ),
                              ] else if (isForgot) ...[
                                TextFormField(
                                  key: const Key('input_recovery_email'),
                                  controller: _recoveryEmailController,
                                  keyboardType: TextInputType.emailAddress,
                                  readOnly: _recoveryCodeSent,
                                  decoration: InputDecoration(
                                    labelText: 'Account Email Address',
                                    prefixIcon: const Icon(
                                      Icons.mail_outline_rounded,
                                      color: AppColors.textMuted,
                                      size: 20,
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFFAFAFA),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  validator: _validateEmail,
                                ),
                                if (_recoveryCodeSent) ...[
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    key: const Key('input_recovery_code'),
                                    controller: _recoveryCodeController,
                                    keyboardType: TextInputType.number,
                                    maxLength: 6,
                                    readOnly: _recoveryOtpVerified,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: '6-Digit Recovery Code',
                                      prefixIcon: const Icon(
                                        Icons.key_outlined,
                                        color: AppColors.textMuted,
                                        size: 20,
                                      ),
                                      filled: true,
                                      fillColor: const Color(0xFFFAFAFA),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null ||
                                          val.trim().length != 6) {
                                        return 'Enter the 6-digit recovery code';
                                      }
                                      return null;
                                    },
                                  ),
                                  if (_recoveryOtpVerified) ...[
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      key: const Key(
                                        'input_recovery_new_password',
                                      ),
                                      controller: _newPasswordController,
                                      obscureText: _obscureNewPassword,
                                      decoration: InputDecoration(
                                        labelText: 'New Password',
                                        prefixIcon: const Icon(
                                          Icons.lock_outline_rounded,
                                          color: AppColors.textMuted,
                                          size: 20,
                                        ),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscureNewPassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            color: AppColors.textMuted,
                                            size: 20,
                                          ),
                                          onPressed: () => setState(() {
                                            _obscureNewPassword =
                                                !_obscureNewPassword;
                                          }),
                                        ),
                                        filled: true,
                                        fillColor: const Color(0xFFFAFAFA),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      validator: (val) {
                                        if (val == null ||
                                            val.trim().length < 8) {
                                          return 'Password must be at least 8 characters';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _confirmPasswordController,
                                      obscureText: _obscureConfirmPassword,
                                      decoration: InputDecoration(
                                        labelText: 'Confirm New Password',
                                        prefixIcon: const Icon(
                                          Icons.lock_outline_rounded,
                                          color: AppColors.textMuted,
                                          size: 20,
                                        ),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscureConfirmPassword
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            color: AppColors.textMuted,
                                            size: 20,
                                          ),
                                          onPressed: () => setState(() {
                                            _obscureConfirmPassword =
                                                !_obscureConfirmPassword;
                                          }),
                                        ),
                                        filled: true,
                                        fillColor: const Color(0xFFFAFAFA),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      validator: (val) {
                                        if (val !=
                                            _newPasswordController.text) {
                                          return 'Passwords do not match';
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 16),
                                BuildZyncButton(
                                  key: Key(
                                    !_recoveryCodeSent
                                        ? 'btn_send_recovery_code'
                                        : (_recoveryOtpVerified
                                              ? 'btn_complete_recovery'
                                              : 'btn_verify_recovery_code'),
                                  ),
                                  text: !_recoveryCodeSent
                                      ? 'Send Verification Code'
                                      : (_recoveryOtpVerified
                                            ? 'Reset Password'
                                            : 'Verify Recovery Code'),
                                  icon: Icons.mark_email_read_outlined,
                                  isLoading: isLoading,
                                  onPressed: isLoading
                                      ? null
                                      : (!_recoveryCodeSent
                                            ? _onSendRecoveryCode
                                            : (_recoveryOtpVerified
                                                  ? _onCompleteRecovery
                                                  : _onVerifyRecoveryCode)),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    if (_recoveryCodeSent)
                                      TextButton(
                                        onPressed: isLoading
                                            ? null
                                            : _onSendRecoveryCode,
                                        child: const Text('Resend Code'),
                                      ),
                                    TextButton(
                                      onPressed: isLoading
                                          ? null
                                          : () => setState(() {
                                              _currentMode = 'login';
                                              _recoveryCodeSent = false;
                                              _recoveryOtpVerified = false;
                                              _localError = null;
                                            }),
                                      child: const Text('Back to Sign In'),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                // Full Name Field (Register Mode only)
                                if (!isLogin) ...[
                                  TextFormField(
                                    controller: _nameController,
                                    decoration: InputDecoration(
                                      labelText: 'Full Name',
                                      hintText: 'e.g. Charan Perera',
                                      prefixIcon: const Icon(
                                        Icons.person_outline_rounded,
                                        color: AppColors.textMuted,
                                        size: 20,
                                      ),
                                      filled: true,
                                      fillColor: const Color(0xFFFAFAFA),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: AppColors.cardBorder,
                                        ),
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null ||
                                          val.trim().length < 3) {
                                        return 'Please enter your full name (min 3 characters)';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    decoration: InputDecoration(
                                      labelText: 'Mobile Number (Optional)',
                                      hintText: 'e.g. +94 77 123 4567',
                                      prefixIcon: const Icon(
                                        Icons.phone_outlined,
                                        color: AppColors.textMuted,
                                        size: 20,
                                      ),
                                      filled: true,
                                      fillColor: const Color(0xFFFAFAFA),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: AppColors.cardBorder,
                                        ),
                                      ),
                                    ),
                                    validator: (val) {
                                      final clean = (val ?? '').replaceAll(
                                        RegExp(r'[\s\-]'),
                                        '',
                                      );
                                      if (clean.isEmpty) return null;
                                      if (!_slPhoneRegex.hasMatch(clean)) {
                                        return 'Enter valid Sri Lankan number (e.g. 0771234567)';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _districtController,
                                    decoration: InputDecoration(
                                      labelText: 'District (Optional)',
                                      hintText: 'e.g. Colombo',
                                      prefixIcon: const Icon(
                                        Icons.location_on_outlined,
                                        color: AppColors.textMuted,
                                        size: 20,
                                      ),
                                      filled: true,
                                      fillColor: const Color(0xFFFAFAFA),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: AppColors.cardBorder,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],

                                // Email Field
                                TextFormField(
                                  key: const Key('input_auth_email'),
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  autovalidateMode: isRegister
                                      ? AutovalidateMode.onUserInteraction
                                      : AutovalidateMode.disabled,
                                  decoration: InputDecoration(
                                    labelText: 'Email Address',
                                    hintText: isRegister
                                        ? 'e.g. charan.owner@gmail.com'
                                        : 'e.g. charan.owner@buildzync.com',
                                    prefixIcon: const Icon(
                                      Icons.mail_outline_rounded,
                                      color: AppColors.textMuted,
                                      size: 20,
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFFAFAFA),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: AppColors.primary,
                                        width: 1.8,
                                      ),
                                    ),
                                  ),
                                  validator: (value) => _validateEmail(
                                    value,
                                    gmailOnly: isRegister,
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Password Field
                                TextFormField(
                                  key: const Key('input_auth_password'),
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  decoration: InputDecoration(
                                    labelText: 'Password',
                                    prefixIcon: const Icon(
                                      Icons.lock_outline_rounded,
                                      color: AppColors.textMuted,
                                      size: 20,
                                    ),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: AppColors.textMuted,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        });
                                      },
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFFAFAFA),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: const BorderSide(
                                        color: AppColors.primary,
                                        width: 1.8,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter your password';
                                    }
                                    final minLen = isRegister ? 8 : 6;
                                    if (value.length < minLen) {
                                      return 'Password must be at least $minLen characters';
                                    }
                                    return null;
                                  },
                                ),

                                if (isLogin) ...[
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      key: const Key('btn_forgot_password'),
                                      onPressed: () {
                                        setState(() {
                                          _recoveryEmailController.text =
                                              _emailController.text.trim();
                                          _recoveryCodeSent = false;
                                          _localError = null;
                                          _infoMessage = null;
                                          _currentMode = 'forgot';
                                        });
                                      },
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        minimumSize: const Size(50, 30),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: const Text(
                                        'Forgot password?',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: AppTypography
                                              .fontSizeSecondaryBody,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                              ],

                              if (_localError != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.errorLight,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.error.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    _localError!,
                                    style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: AppTypography.fontSizeCaption,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Error Banner (e.g. Google Cancelled or Invalid Credentials)
                              if (authState is AuthError) ...[
                                Container(
                                  key: const Key('auth_error_container'),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.errorLight,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.error.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.error_outline,
                                        color: AppColors.error,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              isLogin &&
                                                      authState.error.status ==
                                                          401
                                                  ? 'Email or password is incorrect.'
                                                  : authState.error.title,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.error,
                                                fontSize: AppTypography
                                                    .fontSizeSecondaryBody,
                                              ),
                                            ),
                                            if (authState.error.detail !=
                                                    null &&
                                                !(isLogin &&
                                                    authState.error.status ==
                                                        401))
                                              Text(
                                                authState.error.detail!,
                                                style: const TextStyle(
                                                  color: AppColors.error,
                                                  fontSize: AppTypography
                                                      .fontSizeCaption,
                                                ),
                                              ),
                                            if (authState.error.isSessionLimitReached && isLogin) ...[
                                              const SizedBox(height: 10),
                                              ElevatedButton(
                                                key: const Key('btn_replace_oldest_session'),
                                                onPressed: isLoading
                                                    ? null
                                                    : _onReplaceOldestSessionAndSignIn,
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AppColors.navy,
                                                  foregroundColor: Colors.white,
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 8,
                                                  ),
                                                  textStyle: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                child: const Text(
                                                  'Sign out oldest device & sign in',
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.close,
                                          color: AppColors.error,
                                          size: 18,
                                        ),
                                        tooltip: 'Dismiss',
                                        onPressed: () => ref
                                            .read(authNotifierProvider.notifier)
                                            .clearError(),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Email Sign-In / Register Button
                              if (isLogin || isRegister)
                                BuildZyncButton(
                                  key: const Key('btn_email_signin'),
                                  text: isLogin
                                      ? 'Sign In with Email'
                                      : 'Create Account with Email',
                                  icon: Icons.login_rounded,
                                  isLoading: isLoading,
                                  isSecondary: true,
                                  onPressed: isLoading
                                      ? null
                                      : _onSignInWithEmail,
                                ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Guest Explore Shortcut
                      Center(
                        child: TextButton.icon(
                          key: const Key('btn_explore_guest'),
                          onPressed: () =>
                              context.go(RoutePaths.contractorDirectory),
                          icon: const Icon(
                            Icons.explore_outlined,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                          label: const Text(
                            'Explore Contractors as Guest',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: AppTypography.fontSizeSecondaryBody,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeSwitcher(bool isLogin) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                ref.read(authNotifierProvider.notifier).clearError();
                setState(() {
                  _currentMode = 'login';
                  _localError = null;
                  _infoMessage = null;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: isLogin ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isLogin
                      ? const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  'Sign In',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: AppTypography.fontSizeButton,
                    fontWeight: isLogin ? FontWeight.w700 : FontWeight.w500,
                    color: isLogin ? AppColors.navy : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                ref.read(authNotifierProvider.notifier).clearError();
                setState(() {
                  _currentMode = 'register';
                  _localError = null;
                  _infoMessage = null;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: !isLogin ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: !isLogin
                      ? const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  'Create Account',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: AppTypography.fontSizeButton,
                    fontWeight: !isLogin ? FontWeight.w700 : FontWeight.w500,
                    color: !isLogin ? AppColors.navy : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
