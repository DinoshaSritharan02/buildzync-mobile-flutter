import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/bz_app_bar.dart';

/// Screen displayed when an Owner attempts to deep-link into a wrong project
/// or access a resource belonging to another tenant/project (M6-18 Security Invariant).
class AccessDeniedScreen extends StatelessWidget {
  final String attemptedRoute;
  final String? denialReason;
  final String currentProjectId;

  const AccessDeniedScreen({
    super.key,
    required this.attemptedRoute,
    this.denialReason,
    required this.currentProjectId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: const BzAppBar(
        title: 'Security Notice',
        showBackButton: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(AppTokens.space20),
                decoration: BoxDecoration(
                  color: AppTokens.dangerRed.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.gpp_bad_outlined,
                  size: 64,
                  color: AppTokens.dangerRed,
                ),
              ),
              const SizedBox(height: AppTokens.space20),
              const Text(
                'Cross-Project Access Denied',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.navyPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              Text(
                denialReason ??
                    'You do not have authorization to view resources in another project. All deep links are strictly verified against project membership.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTokens.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTokens.borderLight.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Blocked: $attemptedRoute',
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(height: AppTokens.space24),
              ElevatedButton.icon(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/workspace/$currentProjectId');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTokens.navyPrimary,
                  foregroundColor: AppTokens.surfaceWhite,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radius8),
                  ),
                ),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Return to Active Project'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
