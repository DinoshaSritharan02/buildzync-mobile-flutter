import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/routes/route_paths.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
import '../providers/project_draft_providers.dart';
import '../widgets/draft_step_indicator.dart';

/// OWN-SCR-012: Project Draft Readiness & Sourcing Gate
class ProjectDraftReadinessScreen extends ConsumerWidget {
  final String projectId;

  const ProjectDraftReadinessScreen({
    super.key,
    required this.projectId,
  });

  String _localizedFinishTier(String tier, AppLocalizations? l10n) {
    switch (tier.toLowerCase()) {
      case 'economy':
      case 'standard':
      case 'standard economy':
        return l10n?.projectFinishTierStandard ?? 'Standard Economy';
      case 'semi-luxury':
        return l10n?.projectFinishTierSemiLuxury ?? 'Semi-Luxury';
      case 'luxury':
      case 'luxury high-end':
        return l10n?.projectFinishTierLuxury ?? 'Luxury High-End';
      default:
        return tier;
    }
  }

  String _localizedBuildingType(String type, AppLocalizations? l10n) {
    switch (type.toLowerCase()) {
      case 'residential':
      case 'residential (two-storey villa)':
        return l10n?.projectBuildingTypeResidentialTwoStorey ?? 'Residential';
      case 'commercial':
      case 'commercial / mixed use':
        return l10n?.projectBuildingTypeCommercialMixed ?? 'Commercial';
      case 'renovation':
      case 'renovation & extension':
        return l10n?.projectBuildingTypeRenovationExtension ?? 'Renovation';
      default:
        return type;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final draftState = ref.watch(currentDraftNotifierProvider(projectId));
    final draft = draftState.draft;

    final isBasicValid = draft.isValidStep1;
    final isFinanceValid = draft.isValidStep2;
    final isAllReady = draft.isReadyForTender;

    final targetDate = draft.targetHandoverDate;
    final formattedHandoverDate = DateFormat('MMMM yyyy').format(targetDate);

    final disclosureLabel = draft.targetBudgetDisclosed
        ? (l10n?.projectChecklistBudgetDisclosed ?? 'Disclosed')
        : (l10n?.projectChecklistBudgetUndisclosed ?? 'Undisclosed');

    final localizedTier = _localizedFinishTier(draft.finishTier, l10n);
    final localizedBuildingType = _localizedBuildingType(draft.buildingType, l10n);

    return Scaffold(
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
              context.go(RoutePaths.myProjects);
            }
          },
        ),
        title: Text(
          l10n?.projectReadinessTitle ?? 'Draft Readiness',
          style: const TextStyle(
            color: Colors.white,
            fontSize: AppTypography.fontSizeSectionHeading,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Step 3 Indicator
            const DraftStepIndicator(currentStep: 3),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Banner
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isAllReady
                            ? const Color(0xFFF0FDF4)
                            : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isAllReady
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isAllReady
                                ? Icons.verified_outlined
                                : Icons.warning_amber_rounded,
                            color: isAllReady
                                ? AppColors.success
                                : AppColors.error,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAllReady
                                      ? (l10n?.projectReadinessReadyBannerTitle ??
                                          'Draft Project Validated & Ready')
                                      : (l10n?.projectReadinessIncompleteBannerTitle ??
                                          'Incomplete Draft Details'),
                                  style: TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontSize: AppTypography.fontSizeCardTitle,
                                    fontWeight: FontWeight.bold,
                                    color: isAllReady
                                        ? const Color(0xFF15803D)
                                        : AppColors.error,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isAllReady
                                      ? (l10n?.projectReadinessReadyBannerDescription ??
                                          'All required scope, district, and financial parameters meet BuildZync tender standards.')
                                      : (l10n?.projectReadinessIncompleteBannerDescription ??
                                          'Please complete all required fields in Step 1 and Step 2 before sourcing contractors.'),
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontSizeCaption,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Readiness Checklist Card
                    Text(
                      l10n?.projectReadinessChecklistHeading ??
                          'Tender Readiness Checklist',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: AppTypography.fontSizeSectionHeading,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        children: [
                          _buildChecklistItem(
                            title: l10n?.projectChecklistTitleDistrict ??
                                'Project Title & District',
                            subtitle: draft.title.isEmpty
                                ? (l10n?.projectChecklistMissingTitle ??
                                    'Missing Title')
                                : '${draft.title} • ${draft.district}',
                            isValid: isBasicValid && draft.title.isNotEmpty,
                          ),
                          const Divider(height: 20),
                          _buildChecklistItem(
                            title: l10n?.projectChecklistScope ??
                                'Construction Scope of Work',
                            subtitle: draft.scopeDescription.length < 10
                                ? (l10n?.projectChecklistScopeTooShort ??
                                    'Scope too short (min 10 chars)')
                                : (l10n?.projectChecklistScopeReady(
                                        draft.scopeDescription.length,
                                        localizedTier) ??
                                    '${draft.scopeDescription.length} characters specified ($localizedTier)'),
                            isValid: draft.scopeDescription.length >= 10,
                          ),
                          const Divider(height: 20),
                          _buildChecklistItem(
                            title: l10n?.projectChecklistBudget ??
                                'Target Budget & Disclosure',
                            subtitle: draft.budgetMinorUnits == null ||
                                    draft.budgetMinorUnits! <= 0
                                ? (l10n?.projectChecklistBudgetMissing ??
                                    'Budget missing')
                                : '${Formatters.formatLkr(draft.budgetMinorUnits!)} ($disclosureLabel)',
                            isValid: isFinanceValid,
                          ),
                          const Divider(height: 20),
                          _buildChecklistItem(
                            title: l10n?.projectChecklistDuration ??
                                'Duration & Projected Handover',
                            subtitle: l10n?.projectChecklistDurationValue(
                                    draft.durationMonths,
                                    formattedHandoverDate) ??
                                '${draft.durationMonths} Months • Projected: $formattedHandoverDate',
                            isValid: draft.durationMonths >= 3,
                          ),
                          const Divider(height: 20),
                          _buildChecklistItem(
                            title: l10n?.projectChecklistDocuments ??
                                'Supporting Documents & Drawings',
                            subtitle: draft.attachments.isEmpty
                                ? (l10n?.projectChecklistDocumentsEmpty ??
                                    '0 documents (Optional but recommended)')
                                : (l10n?.projectChecklistDocumentsAttached(
                                        draft.attachments.length) ??
                                    '${draft.attachments.length} files attached'),
                            isValid: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Project Preview Summary Card
                    Text(
                      l10n?.projectSummaryPreviewHeading ??
                          'Draft Summary Preview',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: AppTypography.fontSizeSectionHeading,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (draft.coverPhotoAsset != null &&
                              draft.coverPhotoAsset!.trim().isNotEmpty)
                            SafeAssetImage(
                              assetPath: draft.coverPhotoAsset!,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryLight,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'DRAFT',
                                        style: TextStyle(
                                          fontSize: AppTypography.fontSizeBadge,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      Formatters.formatLkr(
                                          draft.budgetMinorUnits ?? 0),
                                      style: TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontSize: AppTypography.fontSizeCardTitle,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  draft.title.isEmpty
                                      ? (l10n?.projectSummaryUntitled ??
                                          'Untitled Project Draft')
                                      : draft.title,
                                  style: TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontSize: AppTypography.fontSizeCardTitle,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${draft.district} • $localizedBuildingType • ${(draft.estimatedAreaSqFt ?? 2500).toStringAsFixed(0)} sq ft',
                                  style: const TextStyle(
                                    fontSize:
                                        AppTypography.fontSizeSecondaryBody,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  draft.scopeDescription.isEmpty
                                      ? (l10n?.projectSummaryEmptyScope ??
                                          'No scope description entered.')
                                      : draft.scopeDescription,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontSizeCaption,
                                    color: AppColors.textPrimary,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Edit Shortcuts
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              context.push(
                                RoutePaths.projectIntakeBasic.replaceFirst(
                                    ':projectId', projectId),
                              );
                            },
                            icon: const Icon(Icons.edit_note, size: 18),
                            label: Text(
                              l10n?.projectEditScopeAction ?? 'Edit Scope',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.navy,
                              side: const BorderSide(color: AppColors.cardBorder),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              context.push(
                                RoutePaths.projectIntakeFinance.replaceFirst(
                                    ':projectId', projectId),
                              );
                            },
                            icon: const Icon(Icons.attach_money, size: 18),
                            label: Text(
                              l10n?.projectEditBudgetAction ?? 'Edit Budget',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.navy,
                              side: const BorderSide(color: AppColors.cardBorder),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Sourcing Gate Section (M2-07 Boundary)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.hub_outlined,
                                  color: AppColors.navy, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n?.projectSourcingGateHeading ??
                                      'Contractor Sourcing Gate (M2-07)',
                                  style: TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontSize:
                                        AppTypography.fontSizeSecondaryBody,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n?.projectSourcingGateDescription ??
                                'Launch competitive tendering to 2–3 verified CIDA contractors or dispatch a direct quotation request.',
                            style: const TextStyle(
                              fontSize: AppTypography.fontSizeCaption,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Sourcing CTAs
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: isAllReady
                                  ? () {
                                      context.push(
                                        RoutePaths.tenderComposer.replaceFirst(
                                            ':projectId', projectId),
                                      );
                                    }
                                  : null,
                              icon: const Icon(Icons.people_outline, size: 18),
                              label: Text(
                                l10n?.projectInviteContractorsTenderAction ??
                                    'Invite 2–3 Contractors (Tender)',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Exit to My Projects
                    BuildZyncButton(
                      text: l10n?.projectSaveAndExitToMyProjectsAction ??
                          'Save & Exit to My Projects',
                      icon: Icons.check,
                      isOutlined: true,
                      onPressed: () async {
                        await ref
                            .read(currentDraftNotifierProvider(projectId)
                                .notifier)
                            .saveDraft();
                        if (context.mounted) {
                          context.go(RoutePaths.myProjects);
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklistItem({
    required String title,
    required String subtitle,
    required bool isValid,
  }) {
    return Row(
      children: [
        Icon(
          isValid ? Icons.check_circle : Icons.radio_button_unchecked,
          color: isValid ? AppColors.success : AppColors.textMuted,
          size: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: AppTypography.fontSizeSecondaryBody,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: AppTypography.fontSizeCaption,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
