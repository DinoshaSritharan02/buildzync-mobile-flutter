import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes/route_paths.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../../../shared/widgets/bz_card.dart';
import '../../../contractors/presentation/providers/contractor_providers.dart';
import '../../../projects/domain/models/project_draft.dart';
import '../../../projects/presentation/providers/project_draft_providers.dart';
import '../providers/tender_providers.dart';

/// Tender Composer Screen (OWN-SCR-013).
/// Enforces mandatory selection of 2 to 3 distinct CIDA contractors,
/// explicit document sharing controls, and tender dispatch.
class TenderComposerScreen extends ConsumerStatefulWidget {
  final String projectId;

  const TenderComposerScreen({
    super.key,
    required this.projectId,
  });

  @override
  ConsumerState<TenderComposerScreen> createState() =>
      _TenderComposerScreenState();
}

class _TenderComposerScreenState extends ConsumerState<TenderComposerScreen> {
  bool _initialized = false;

  void _initDefaults(ProjectDraft draft) {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(tenderComposerProvider.notifier).initFromDraft(draft);
    });
  }

  Future<void> _handleSendInvitations(ProjectDraft draft) async {
    final composerNotifier = ref.read(tenderComposerProvider.notifier);
    final result = await composerNotifier.sendTenderInvitations(draft: draft);

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tender invitations sent successfully!'),
          backgroundColor: AppColors.success,
        ),
      );

      // Navigate to Tender Tracking (OWN-SCR-014)
      context.go(
        RoutePaths.tenderTracking.replaceFirst(':projectId', draft.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draftState = ref.watch(currentDraftNotifierProvider(widget.projectId));
    final contractorsAsync = ref.watch(contractorListProvider);
    final composerState = ref.watch(tenderComposerProvider);

    final draft = draftState.draft;
    _initDefaults(draft);

    final selectedCount = composerState.selectedContractorsCount;
    final isCountValid = composerState.canSendTender;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const BzAppBar(
        title: 'Tender Composer',
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.space16),
        children: [
          // Project Summary Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        draft.title.isEmpty ? 'Project Tender' : draft.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Private Tender',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${draft.district} • Target Budget: ${Formatters.formatLkr(draft.budgetMinorUnits ?? 0)} (${draft.targetBudgetDisclosed ? "Disclosed" : "Hidden"})',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Error / Warning Alerts
          if (composerState.errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.error, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      composerState.errorMessage!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (composerState.validationWarning != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      color: AppTokens.amber, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      composerState.validationWarning!,
                      style: const TextStyle(
                        color: Color(0xFF78350F),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Step 1: Select 2 to 3 Contractors Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  '1. Select Contractors',
                  style: TextStyle(
                    fontSize: AppTokens.fontSizeSectionHeading,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isCountValid
                      ? AppColors.success.withValues(alpha: 0.15)
                      : AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isCountValid ? AppColors.success : AppColors.primary,
                  ),
                ),
                child: Text(
                  'Selected: $selectedCount / 2–3',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isCountValid ? AppColors.success : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Select exactly 2 or 3 distinct CIDA-verified contractors to ensure fair competitive bids.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),

          // Contractors Selection Cards
          contractorsAsync.when(
            data: (contractors) {
              return Column(
                children: contractors.map((c) {
                  final isSelected =
                      composerState.selectedContractorIds.contains(c.id);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: BzCard(
                      onTap: () {
                        ref
                            .read(tenderComposerProvider.notifier)
                            .toggleContractorSelection(c.id);
                      },
                      child: Row(
                        children: [
                          Checkbox(
                            value: isSelected,
                            activeColor: AppColors.navy,
                            onChanged: (_) {
                              ref
                                  .read(tenderComposerProvider.notifier)
                                  .toggleContractorSelection(c.id);
                            },
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        c.companyName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTokens.surfaceSecondary,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        c.cidaGrade,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${c.district} • ${c.rating}★ (${c.reviewCount} reviews)',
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
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Text('Error loading contractors: $err'),
          ),
          const SizedBox(height: 20),

          // Step 2: Selective Document Sharing Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  '2. Selective Document Sharing',
                  style: TextStyle(
                    fontSize: AppTokens.fontSizeSectionHeading,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Text(
                '${composerState.selectedAttachmentIds.length} of ${draft.attachments.length} Shared',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Check only the drawings and architectural specs you wish to share with bidding contractors.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),

          if (draft.attachments.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Text(
                'No documents attached to this project. Contractors will quote based on the written scope.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            )
          else
            Column(
              children: draft.attachments.map((att) {
                final isSelected =
                    composerState.selectedAttachmentIds.contains(att.id);

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.cardBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: isSelected,
                        activeColor: AppColors.primary,
                        onChanged: (_) {
                          ref
                              .read(tenderComposerProvider.notifier)
                              .toggleAttachmentSelection(att.id);
                        },
                      ),
                      Icon(
                        att.fileType == 'PDF'
                            ? Icons.picture_as_pdf
                            : Icons.architecture,
                        color: att.fileType == 'PDF'
                            ? AppColors.error
                            : AppColors.navy,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          att.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 24),

          // Primary Send Action CTA
          ElevatedButton.icon(
            onPressed: isCountValid && !composerState.isSubmitting
                ? () => _handleSendInvitations(draft)
                : null,
            icon: composerState.isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.send, color: Colors.white),
            label: Text(
              composerState.isSubmitting
                  ? 'Dispatching Invitations...'
                  : 'Send Tender Invitations',
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: AppTypography.fontSizeButton,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navy,
              disabledBackgroundColor: Colors.grey.shade400,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
