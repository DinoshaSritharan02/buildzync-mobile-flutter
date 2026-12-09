import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../domain/models/ai_budget_sanity.dart';
import '../providers/project_draft_providers.dart';

/// Card Component: AI Budget Sanity Check (AI 03: Budget Sanity Check).
/// Advisory cost benchmark comparing owner target budget with district/sq ft norms.
class AiBudgetSanityCard extends ConsumerWidget {
  final String district;
  final double areaSqFt;
  final String buildingType;
  final int plannedBudgetMinorUnits;

  const AiBudgetSanityCard({
    super.key,
    required this.district,
    required this.areaSqFt,
    required this.buildingType,
    required this.plannedBudgetMinorUnits,
  });

  String _statusTitle(
      BudgetSanityStatus status, AppLocalizations? l10n, String fallback) {
    switch (status) {
      case BudgetSanityStatus.withinMarket:
        return l10n?.projectAiBudgetSanityWithinMarket ?? fallback;
      case BudgetSanityStatus.belowMarket:
        return l10n?.projectAiBudgetSanityBelowMarket ?? fallback;
      case BudgetSanityStatus.aboveMarket:
        return l10n?.projectAiBudgetSanityAboveMarket ?? fallback;
      case BudgetSanityStatus.insufficientEvidence:
        return fallback;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sanityState = ref.watch(aiBudgetSanityNotifierProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: sanityState.when(
        data: (sanity) {
          if (sanity == null) {
            return _buildInitialView(context, ref);
          }
          return _buildResultView(context, ref, sanity);
        },
        loading: () => _buildLoadingView(context),
        error: (err, _) => _buildErrorView(
          context,
          ref,
          formatBuildZyncErrorMessage(
            err,
            fallback: 'Budget guidance is temporarily unavailable. Try again shortly.',
          ),
        ),
      ),
    );
  }

  Widget _buildInitialView(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sqftStr = (areaSqFt <= 0 ? 2500 : areaSqFt).toStringAsFixed(0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.insights_rounded,
                color: AppColors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n?.projectAiBudgetSanityTitle ?? 'AI Budget Check',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: AppTypography.fontSizeSecondaryBody,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n?.projectAiBudgetSanityDescription(district, sqftStr) ??
              'Compare your target budget against regional residential construction indices in $district for $sqftStr sq ft.',
          style: const TextStyle(
            fontSize: AppTypography.fontSizeCaption,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              ref.read(aiBudgetSanityNotifierProvider.notifier).checkSanity(
                    district: district,
                    areaSqFt: areaSqFt,
                    buildingType: buildingType,
                    plannedBudgetMinorUnits: plannedBudgetMinorUnits,
                  );
            },
            icon: const Icon(Icons.analytics_outlined, size: 16),
            label: Text(
              l10n?.projectAiBudgetSanityRunAction ?? 'Run Regional Sanity Check',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.navy,
              side: const BorderSide(color: AppColors.cardBorder),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultView(
      BuildContext context, WidgetRef ref, AiBudgetSanity sanity) {
    final l10n = AppLocalizations.of(context);
    Color badgeColor;
    Color badgeTextColor;
    IconData badgeIcon;

    switch (sanity.status) {
      case BudgetSanityStatus.withinMarket:
        badgeColor = const Color(0xFFDCFCE7);
        badgeTextColor = const Color(0xFF15803D);
        badgeIcon = Icons.check_circle_outline;
        break;
      case BudgetSanityStatus.belowMarket:
        badgeColor = const Color(0xFFFEF3C7);
        badgeTextColor = const Color(0xFFB45309);
        badgeIcon = Icons.warning_amber_rounded;
        break;
      case BudgetSanityStatus.aboveMarket:
        badgeColor = const Color(0xFFE0E7FF);
        badgeTextColor = const Color(0xFF4338CA);
        badgeIcon = Icons.info_outline;
        break;
      case BudgetSanityStatus.insufficientEvidence:
        badgeColor = const Color(0xFFF1F5F9);
        badgeTextColor = const Color(0xFF475569);
        badgeIcon = Icons.help_outline;
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.insights_rounded,
                color: AppColors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n?.projectAiBudgetSanityTitle ?? 'AI Budget Check',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: AppTypography.fontSizeSecondaryBody,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh, size: 18, color: AppColors.textMuted),
              tooltip: l10n?.projectAiBudgetSanityReanalyzeTooltip ?? 'Re-analyze',
              onPressed: () {
                ref.read(aiBudgetSanityNotifierProvider.notifier).checkSanity(
                      district: district,
                      areaSqFt: areaSqFt,
                      buildingType: buildingType,
                      plannedBudgetMinorUnits: plannedBudgetMinorUnits,
                    );
              },
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Status badge pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: badgeColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(badgeIcon, size: 15, color: badgeTextColor),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _statusTitle(sanity.status, l10n, sanity.statusDisplayTitle),
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: AppTypography.fontSizeBadge,
                    fontWeight: FontWeight.bold,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Benchmark range numbers (overflow-safe across 360dp and TA/SI)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n?.projectAiBudgetSanityRegionalBenchmark ??
                          'Regional Benchmark',
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontFamilyFallback: AppTypography.fontFamilyFallback,
                        fontSize: AppTypography.fontSizeMicro,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'LKR ${sanity.benchmarkMinPerSqFtLkr.toStringAsFixed(0)}–${sanity.benchmarkMaxPerSqFtLkr.toStringAsFixed(0)} / sq ft',
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontFamilyFallback: AppTypography.fontFamilyFallback,
                        fontSize: AppTypography.fontSizeCaption,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      l10n?.projectAiBudgetSanityExpectedRange ??
                          'Expected Range',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontFamilyFallback: AppTypography.fontFamilyFallback,
                        fontSize: AppTypography.fontSizeMicro,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${Formatters.formatLkr(sanity.calculatedMinBudgetMinorUnits)} – ${Formatters.formatLkr(sanity.calculatedMaxBudgetMinorUnits)}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontFamilyFallback: AppTypography.fontFamilyFallback,
                        fontSize: AppTypography.fontSizeCaption,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Advisory Message
        Text(
          sanity.advisoryMessage,
          style: const TextStyle(
            fontSize: AppTypography.fontSizeSecondaryBody,
            height: 1.45,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),

        // Disclaimer
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, size: 13, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                l10n?.projectAiBudgetSanityDisclaimer ??
                    'Advisory cost benchmark only. Does not restrict or invalidate owner target budget.',
                style: const TextStyle(
                  fontSize: AppTypography.fontSizeMicro,
                  color: AppColors.textMuted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLoadingView(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n?.projectAiBudgetSanityLoading ??
                  'Analyzing regional CIDA construction indices...',
              style: const TextStyle(
                fontSize: AppTypography.fontSizeCaption,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView(BuildContext context, WidgetRef ref, String error) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.error_outline, size: 18, color: AppColors.error),
            const SizedBox(width: 8),
            Text(
              l10n?.projectAiBudgetSanityUnavailable ?? 'Benchmark Unavailable',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: AppTypography.fontSizeSecondaryBody,
                fontWeight: FontWeight.bold,
                color: AppColors.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n?.projectAiBudgetSanityErrorPrefix(error) ??
              'Could not retrieve benchmark data: $error',
          style: const TextStyle(
            fontSize: AppTypography.fontSizeCaption,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () {
            ref.read(aiBudgetSanityNotifierProvider.notifier).checkSanity(
                  district: district,
                  areaSqFt: areaSqFt,
                  buildingType: buildingType,
                  plannedBudgetMinorUnits: plannedBudgetMinorUnits,
                );
          },
          child: Text(
            l10n?.projectAiBudgetSanityRetryAction ?? 'Retry Analysis',
          ),
        ),
      ],
    );
  }
}
