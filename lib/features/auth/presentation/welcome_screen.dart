import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/route_paths.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/bz_button.dart';

/// Welcome Screen (OWN-SCR-002)
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTokens.navyDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTokens.space24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              // BuildZync Logo / Icon Placeholder
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppTokens.amber,
                  borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                ),
                child: const Icon(
                  Icons.construction,
                  size: 40,
                  color: AppTokens.navyDark,
                ),
              ),
              const SizedBox(height: AppTokens.space24),
              const Text(
                'BUILDZYNC',
                style: TextStyle(
                  color: AppTokens.textOnNavy,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              const Text(
                'Project Owner Mobile Workspace',
                style: TextStyle(
                  color: AppTokens.textSecondary,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: AppTokens.space24),
              Container(
                padding: const EdgeInsets.all(AppTokens.space16),
                decoration: BoxDecoration(
                  color: AppTokens.navyPrimary,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(color: AppTokens.navyLight),
                ),
                child: const Text(
                  'Transparency, traceable progress, and quality-controlled construction collaboration for Sri Lankan homeowners.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTokens.textMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
              const Spacer(),
              BzButton(
                label: 'Get Started (Sign In / Register)',
                icon: Icons.login,
                onPressed: () => context.go(RoutePaths.auth),
              ),
              const SizedBox(height: AppTokens.space12),
              BzButton(
                label: 'View Active Project (Dev6 Demo)',
                variant: BzButtonVariant.secondary,
                icon: Icons.dashboard_outlined,
                onPressed: () => context.go(
                  RoutePaths.workspace.replaceFirst(':projectId', 'proj-colombo-residence-01'),
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              BzButton(
                label: 'Browse Contractors (Guest)',
                variant: BzButtonVariant.outline,
                icon: Icons.search,
                onPressed: () => context.go(RoutePaths.contractorDirectory),
              ),
              const SizedBox(height: AppTokens.space24),
            ],
          ),
        ),
      ),
    );
  }
}
