import 'package:flutter/material.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';

/// Reusable Missing-Data & Error View for Active Project Workspace (Dev6)
/// Renders when a project is not found, network fails, or unexpected errors occur.
class WorkspaceErrorView extends StatelessWidget {
  final String title;
  final Object message;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;

  const WorkspaceErrorView({
    super.key,
    this.title = 'Project Not Found',
    required this.message,
    this.onRetry,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final readableMessage = formatBuildZyncErrorMessage(
      message,
      fallback: 'We could not load this information. Please try again.',
    );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppTokens.space16),
              decoration: const BoxDecoration(
                color: AppTokens.dangerRedLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: AppTokens.dangerRed,
              ),
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              title,
              style: AppTypography.sectionHeading.copyWith(
                color: AppTokens.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTokens.space8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                readableMessage,
                style: AppTypography.secondaryBody.copyWith(
                  color: AppTokens.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppTokens.space24),
            Wrap(
              spacing: AppTokens.space12,
              runSpacing: AppTokens.space12,
              alignment: WrapAlignment.center,
              children: [
                if (onBack != null)
                  OutlinedButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Back'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTokens.navyPrimary,
                      side: const BorderSide(color: AppTokens.borderMedium),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space16,
                        vertical: AppTokens.space12,
                      ),
                    ),
                  ),
                if (onRetry != null)
                  ElevatedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Try Again'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTokens.navyPrimary,
                      foregroundColor: AppTokens.textOnNavy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space16,
                        vertical: AppTokens.space12,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
