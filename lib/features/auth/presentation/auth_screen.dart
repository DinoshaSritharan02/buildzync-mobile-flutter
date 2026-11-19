import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/route_paths.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/bz_app_bar.dart';
import '../../../shared/widgets/bz_button.dart';

/// Authentication Screen (OWN-SCR-004)
/// Hosts Mandatory Google OIDC Sign-In alongside standard Email/Password
/// per AUTH-GOOG-01 and BZ-CONTRACT-AUTH-001.
class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BzAppBar(
        title: 'Sign In / Register',
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppTokens.space12),
              const Text(
                'Welcome to BuildZync',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.textPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              const Text(
                'Sign in with your Google account or registered email to access your residential construction projects.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTokens.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppTokens.space32),

              // Mandatory Real Google Sign-in Button (AUTH-GOOG-01)
              OutlinedButton.icon(
                onPressed: () {
                  // In M1, Dev1 backend OIDC endpoint will be called here
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Google Sign-in initiated (M1-06 in progress). Navigating to Projects...'),
                    ),
                  );
                  context.go(RoutePaths.myProjects);
                },
                icon: const Icon(Icons.g_mobiledata, size: 28, color: AppTokens.navyPrimary),
                label: const Text('Continue with Google'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  side: const BorderSide(color: AppTokens.borderMedium, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space24),

              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppTokens.space16),
                    child: Text('OR', style: TextStyle(color: AppTokens.textMuted, fontSize: 12)),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: AppTokens.space24),

              // Email / Password Form
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: Icon(Icons.email_outlined, size: 20),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: AppTokens.space16),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline, size: 20),
                ),
                obscureText: true,
              ),
              const SizedBox(height: AppTokens.space24),
              BzButton(
                label: 'Sign In with Email',
                onPressed: () => context.go(RoutePaths.myProjects),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
