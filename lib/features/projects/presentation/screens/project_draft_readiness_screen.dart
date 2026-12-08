import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
import '../../../contractors/presentation/providers/contractor_providers.dart';
import '../../../tenders/presentation/providers/tender_providers.dart';
import '../providers/project_draft_providers.dart';

class ProjectDraftReadinessScreen extends ConsumerWidget {
  const ProjectDraftReadinessScreen({
    super.key,
    required this.projectId,
    this.directContractorId,
  });
  final String projectId;
  final String? directContractorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(currentDraftNotifierProvider(projectId));
    final draft = state.draft;
    final ready = draft.isReadyForTender;
    final readiness =
        (draft.isValidStep1 ? 50 : 0) + (draft.isValidStep2 ? 50 : 0);
    final isDirectFlow =
        directContractorId != null && directContractorId!.isNotEmpty;
    final directContractor = isDirectFlow
        ? ref.watch(contractorDetailProvider(directContractorId!)).value
        : null;
    final directState = isDirectFlow ? ref.watch(directIntakeProvider) : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          isDirectFlow ? 'Direct Request Summary' : 'Tender Readiness Summary',
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RoutePaths.myProjects);
            }
          },
        ),
      ),
      body: AppBackground(
        blueprintOpacity: .04,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isDirectFlow && directContractor != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.cardBorder),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SafeAssetImage(
                          assetPath: directContractor.logoAsset,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          fallbackIcon: Icons.business,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              directContractor.companyName,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${directContractor.cidaGrade} • Single-Contractor Direct Request',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Direct RFQ',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
              ],
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF6),
                  border: Border.all(
                    color: ready ? AppColors.success : AppColors.warning,
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          ready ? Icons.verified : Icons.pending_actions,
                          color: ready ? AppColors.success : AppColors.warning,
                          size: 25,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isDirectFlow
                                    ? '$readiness% Ready for Direct Request'
                                    : '$readiness% Ready for Tender',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: ready
                                      ? AppColors.success
                                      : AppColors.warning,
                                ),
                              ),
                              Text(
                                ready
                                    ? (isDirectFlow
                                          ? 'Ready to send directly to ${directContractor?.companyName ?? 'selected contractor'}'
                                          : 'Scope v1 baseline validated · Ready for contractor invite')
                                    : 'Complete the basic and financial details before sending',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: readiness / 100,
                      minHeight: 4,
                      color: AppColors.success,
                      backgroundColor: const Color(0xFFDCEEE4),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              _card(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          draft.title.isEmpty
                              ? 'Untitled Project'
                              : draft.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: AppColors.primary,
                          size: 18,
                        ),
                        tooltip: 'Edit project',
                        onPressed: () {
                          final basicPath = RoutePaths.projectIntakeBasic
                              .replaceFirst(':projectId', projectId);
                          final target = isDirectFlow
                              ? '$basicPath?contractorId=${Uri.encodeComponent(directContractorId!)}'
                              : basicPath;
                          context.push(target);
                        },
                      ),
                    ],
                  ),
                  _detail('Category', _category(draft.buildingType)),
                  _detail('District / Region', draft.district),
                  _detail(
                    'Private Site Address',
                    draft.detailedLocation.isEmpty
                        ? 'Not provided'
                        : draft.detailedLocation,
                  ),
                  _detail(
                    'Estimated Size',
                    draft.estimatedAreaSqFt == null
                        ? 'Not provided'
                        : '${NumberFormat.decimalPattern().format(draft.estimatedAreaSqFt)} sq.ft',
                  ),
                  _detail(
                    'Target Budget',
                    Formatters.formatLkr(draft.budgetMinorUnits ?? 0),
                  ),
                  _detail(
                    'Budget Visibility',
                    draft.targetBudgetDisclosed
                        ? 'Disclosed to Bidders'
                        : 'Private (Blind Tender)',
                  ),
                  _detail(
                    'Requested Handover',
                    '${draft.durationMonths} months · ${DateFormat('dd MMM yyyy').format(draft.targetHandoverDate)}',
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Scope Summary:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    draft.scopeDescription.isEmpty
                        ? 'No scope entered'
                        : draft.scopeDescription,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              _card(
                children: [
                  const Text(
                    'Uploaded Documents & Plans',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    draft.attachments.isEmpty
                        ? 'No attachments uploaded yet. You can still invite contractors using the scope specifications.'
                        : '${draft.attachments.length} private document${draft.attachments.length == 1 ? '' : 's'} attached for tender review.',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  for (final attachment in draft.attachments)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.description_outlined,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              attachment.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 15),
              if (isDirectFlow && directState?.errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTokens.dangerRedLight,
                    borderRadius: BorderRadius.circular(AppTokens.innerRadius),
                    border: Border.all(
                      color: AppTokens.dangerRed.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    directState!.errorMessage!,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontFamilyFallback: AppTypography.fontFamilyFallback,
                      color: AppTokens.dangerRed,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (isDirectFlow)
                BuildZyncButton(
                  text: (directState?.isSubmitting ?? false)
                      ? 'Sending Direct Request...'
                      : 'Send Direct Quotation Request',
                  icon: Icons.send_outlined,
                  isLoading: directState?.isSubmitting ?? false,
                  onPressed: ready && !(directState?.isSubmitting ?? false)
                      ? () async {
                          final draftNotifier = ref.read(
                            currentDraftNotifierProvider(projectId).notifier,
                          );
                          if (state.hasUnsavedChanges ||
                              draft.id.startsWith('draft_') ||
                              draft.id.startsWith('direct_') ||
                              draft.id == 'new' ||
                              draft.id.isEmpty) {
                            final saved = await draftNotifier.saveDraft();
                            if (!saved || !context.mounted) return;
                          }
                          final latestDraft = ref
                              .read(currentDraftNotifierProvider(projectId))
                              .draft;
                          final intakeNotifier = ref.read(
                            directIntakeProvider.notifier,
                          );
                          intakeNotifier.selectDraft(latestDraft);
                          final result = await intakeNotifier
                              .dispatchDirectQuotationRequest(
                                draft: latestDraft,
                                contractorId: directContractorId!,
                              );
                          if (result != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Direct quotation request dispatched successfully!',
                                ),
                                backgroundColor: AppColors.success,
                              ),
                            );
                            context.go(
                              RoutePaths.tenderTracking.replaceFirst(
                                ':projectId',
                                result.projectId,
                              ),
                            );
                          }
                        }
                      : null,
                )
              else
                BuildZyncButton(
                  text: 'Invite Contractors to Tender',
                  icon: Icons.send_outlined,
                  onPressed: ready
                      ? () async {
                          final draftNotifier = ref.read(
                            currentDraftNotifierProvider(projectId).notifier,
                          );
                          if (state.hasUnsavedChanges ||
                              draft.id.startsWith('draft_') ||
                              draft.id.startsWith('direct_') ||
                              draft.id == 'new' ||
                              draft.id.isEmpty) {
                            final saved = await draftNotifier.saveDraft();
                            if (!saved || !context.mounted) return;
                          }
                          final resolvedId = ref
                              .read(currentDraftNotifierProvider(projectId))
                              .draft
                              .id;
                          final targetId = resolvedId.isNotEmpty ? resolvedId : projectId;
                          context.push(
                            RoutePaths.tenderComposer.replaceFirst(
                              ':projectId',
                              targetId,
                            ),
                          );
                        }
                      : null,
                ),
              const SizedBox(height: 8),
              BuildZyncButton(
                text: state.isSaving ? 'Saving...' : 'Return to My Projects',
                icon: Icons.arrow_back,
                isOutlined: true,
                onPressed: state.isSaving
                    ? null
                    : () async {
                        final ok = await ref
                            .read(
                              currentDraftNotifierProvider(projectId).notifier,
                            )
                            .saveDraft();
                        if (!context.mounted) return;
                        if (ok) {
                          context.go(RoutePaths.myProjects);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Could not save this project. Please try again.',
                              ),
                            ),
                          );
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _category(String buildingType) {
    if (buildingType.contains('Renovation')) return 'Renovation';
    if (buildingType.contains('Commercial')) return 'Commercial';
    if (buildingType.contains('Villa')) return 'Residential';
    return buildingType;
  }

  Widget _card({required List<Widget> children}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.cardBorder),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ),
      ],
    ),
  );
}
