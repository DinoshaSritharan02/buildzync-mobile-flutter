import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/buildzync_button.dart';
import '../../../shared/widgets/google_sign_in_button.dart';
import '../domain/auth_state.dart';
import 'providers/auth_providers.dart';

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

  const AuthScreen({
    super.key,
    this.initialMode = 'login',
  });

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  late String _currentMode;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.initialMode;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _onSignInWithEmail() {
    if (_formKey.currentState?.validate() ?? false) {
      ref.read(authNotifierProvider.notifier).signInWithEmail(
            _emailController.text.trim(),
            _passwordController.text,
          );
    }
  }

  void _onSignInWithGoogle() {
    String? intendedRoute;
    try {
      intendedRoute =
          GoRouterState.of(context).uri.queryParameters['intendedRoute'];
    } catch (_) {
      // Safe fallback when not mounted under GoRouter (e.g. isolated widget tests)
    }
    ref
        .read(authNotifierProvider.notifier)
        .signInWithGoogle(returnRoute: intendedRoute);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isAuthenticating;
    final isLogin = _currentMode == 'login';

    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (next is AuthAuthenticated) {
        String? intendedRoute;
        try {
          intendedRoute =
              GoRouterState.of(context).uri.queryParameters['intendedRoute'];
        } catch (_) {}

        final destination = (intendedRoute != null &&
                intendedRoute.isNotEmpty &&
                intendedRoute.startsWith('/'))
            ? intendedRoute
            : RoutePaths.myProjects;

        if (context.mounted) {
          try {
            context.go(destination);
          } catch (_) {}
        }
      } else if (next is AuthOnboardingRequired) {
        if (context.mounted) {
          try {
            context.go(RoutePaths.onboarding);
          } catch (_) {}
        }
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Segmented Mode Switcher (Sign In / Register)
                      _buildModeSwitcher(isLogin),
                      const SizedBox(height: 16),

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
                                    isLogin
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
                              const Text(
                                'Welcome to BuildZync',
                                style: TextStyle(
                                  fontSize: AppTypography.fontSizeMainHeading,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isLogin
                                    ? 'Sign in to oversee your construction milestones, contracts, and financial payments.'
                                    : 'Start managing your home building project with full transparency.',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: AppTypography.fontSizeSecondaryBody,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 22),

                              // Authenticating indicator
                              if (isLoading) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Flexible(
                                        child: Text(
                                          'Authenticating with Google...',
                                          style: TextStyle(
                                            color: AppColors.primaryDark,
                                            fontWeight: FontWeight.w600,
                                            fontSize: AppTypography.fontSizeCaption,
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

                              // Primary: Authentic Google Sign In Button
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
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 8),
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
                                    if (val == null || val.trim().length < 3) {
                                      return 'Please enter your full name (min 3 characters)';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                              ],

                              // Email Field
                              TextFormField(
                                key: const Key('input_auth_email'),
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                decoration: InputDecoration(
                                  labelText: 'Email Address',
                                  hintText: 'e.g. charan.owner@buildzync.com',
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
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your email';
                                  }
                                  if (!value.contains('@') ||
                                      !value.contains('.')) {
                                    return 'Please enter a valid email address';
                                  }
                                  return null;
                                },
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
                                  if (value.length < 6) {
                                    return 'Password must be at least 6 characters';
                                  }
                                  return null;
                                },
                              ),

                              if (isLogin) ...[
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Password recovery link will be sent to your email.',
                                          ),
                                        ),
                                      );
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
                                        fontSize: AppTypography.fontSizeSecondaryBody,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),

                              // Error Banner (e.g. Google Cancelled or Invalid Credentials)
                              if (authState is AuthError) ...[
                                Container(
                                  key: const Key('auth_error_container'),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.errorLight,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color:
                                          AppColors.error.withValues(alpha: 0.4),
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
                                              authState.error.title,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.error,
                                                fontSize: AppTypography.fontSizeSecondaryBody,
                                              ),
                                            ),
                                            if (authState.error.detail != null)
                                              Text(
                                                authState.error.detail!,
                                                style: const TextStyle(
                                                  color: AppColors.error,
                                                  fontSize: AppTypography.fontSizeCaption,
                                                ),
                                              ),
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
                              BuildZyncButton(
                                key: const Key('btn_email_signin'),
                                text: isLogin
                                    ? 'Sign In with Email'
                                    : 'Create Account with Email',
                                icon: Icons.login_rounded,
                                isLoading: isLoading,
                                isSecondary: true,
                                onPressed: isLoading ? null : _onSignInWithEmail,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Developer Quick Mock Login (Development Mode Only)
                      if (!kReleaseMode) ...[
                        const SizedBox(height: 14),
                        _buildDevMockLoginCard(context, isLoading),
                      ],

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

                      const SizedBox(height: 6),

                      // Security Footer (wrapped safely)
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 13,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '256-bit SSL encrypted • BuildZync SafeGuard',
                            style: TextStyle(
                              fontSize: AppTypography.fontSizeMicro,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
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
              onTap: () => setState(() => _currentMode = 'login'),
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
              onTap: () => setState(() => _currentMode = 'register'),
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

  Widget _buildDevMockLoginCard(BuildContext context, bool isLoading) {
    final isMockEnabled = ref.watch(isMockAuthEnabledProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF86EFAC),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.terminal_rounded,
                  size: 16,
                  color: Color(0xFF15803D),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DEV MOCK LOGIN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF15803D),
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      'No backend required • Instant Owner access',
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF166534),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isMockEnabled
                      ? const Color(0xFFBBF7D0)
                      : const Color(0xFFFED7AA),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isMockEnabled ? 'MOCK ON' : 'BACKEND',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: isMockEnabled
                        ? const Color(0xFF14532D)
                        : const Color(0xFF9A3412),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            key: const Key('btn_quick_mock_login'),
            icon: const Icon(Icons.bolt, size: 16, color: Colors.white),
            label: const Text(
              'Quick Login as Owner (Sunil Perera)',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12.5,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size.fromHeight(42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: isLoading
                ? null
                : () async {
                    _emailController.text = 'sunil.perera@buildzync.lk';
                    _passwordController.text = 'mock_owner_pass';
                    await ref.read(authNotifierProvider.notifier).signInWithMock();
                    if (context.mounted) {
                      context.go(RoutePaths.myProjects);
                    }
                  },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('btn_mock_onboarding'),
            icon: const Icon(Icons.person_add_outlined,
                size: 14, color: Color(0xFF15803D)),
            label: const Text(
              'Test New Owner Onboarding Flow',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
                color: Color(0xFF15803D),
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF86EFAC)),
              minimumSize: const Size.fromHeight(36),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: isLoading
                ? null
                : () async {
                    await ref
                        .read(authNotifierProvider.notifier)
                        .signInWithMock(isNewUser: true);
                    if (context.mounted) {
                      context.go(RoutePaths.onboarding);
                    }
                  },
          ),
        ],
      ),
    );
  }
}
