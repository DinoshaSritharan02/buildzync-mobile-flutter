import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';

/// Reusable Missing-Data & Error View for Active Project Workspace (Dev6)
/// Renders when a project is not found, network fails, or unexpected errors occur.
class WorkspaceErrorView extends StatefulWidget {
  final String title;
  final Object message;
  final FutureOr<void> Function()? onRetry;
  final VoidCallback? onBack;
  final bool isRetrying;

  const WorkspaceErrorView({
    super.key,
    this.title = 'Project Not Found',
    required this.message,
    this.onRetry,
    this.onBack,
    this.isRetrying = false,
  });

  @override
  State<WorkspaceErrorView> createState() => _WorkspaceErrorViewState();
}

class _WorkspaceErrorViewState extends State<WorkspaceErrorView> {
  bool _isLocalRetrying = false;

  bool get _effectiveRetrying => widget.isRetrying || _isLocalRetrying;

  @override
  void didUpdateWidget(covariant WorkspaceErrorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If a parent-driven retry just finished and we are still on the error view,
    // surface a subtle repeat-failure feedback banner so the screen never feels frozen.
    if (oldWidget.isRetrying && !widget.isRetrying) {
      _showRepeatFailureFeedback();
    }
  }

  void _showRepeatFailureFeedback() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final readableMessage = formatBuildZyncErrorMessage(
      widget.message,
      fallback: 'Still unable to load. Please try again.',
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(readableMessage),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  Future<void> _handleRetryTap() async {
    final callback = widget.onRetry;
    if (callback == null || _effectiveRetrying) return;

    final result = callback();
    if (result is Future<void>) {
      if (mounted) {
        setState(() => _isLocalRetrying = true);
      }
      try {
        await result;
      } finally {
        if (mounted) {
          setState(() => _isLocalRetrying = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final readableMessage = formatBuildZyncErrorMessage(
      widget.message,
      fallback: 'We could not load this information. Please try again.',
    );
    final isBusy = _effectiveRetrying;

    return Semantics(
      liveRegion: true,
      label: '${widget.title}. $readableMessage',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Container(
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
              ),
              const SizedBox(height: AppTokens.space16),
              Semantics(
                header: true,
                child: Text(
                  widget.title,
                  style: AppTypography.sectionHeading.copyWith(
                    color: AppTokens.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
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
                  if (widget.onBack != null)
                    OutlinedButton.icon(
                      onPressed: isBusy ? null : widget.onBack,
                      icon: const Icon(Icons.arrow_back, size: 16),
                      label: Text(l10n?.backTooltip ?? 'Back'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(88, 48),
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
                  if (widget.onRetry != null)
                    ElevatedButton.icon(
                      onPressed: isBusy ? null : _handleRetryTap,
                      icon: isBusy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppTokens.textOnNavy,
                                ),
                              ),
                            )
                          : const Icon(Icons.refresh, size: 16),
                      label: Text(
                        isBusy
                            ? 'Retrying...'
                            : (l10n?.workspaceRetryAction ?? 'Try Again'),
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(88, 48),
                        backgroundColor: AppTokens.navyPrimary,
                        disabledBackgroundColor:
                            AppTokens.navyPrimary.withValues(alpha: 0.72),
                        foregroundColor: AppTokens.textOnNavy,
                        disabledForegroundColor: AppTokens.textOnNavy,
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
      ),
    );
  }
}
