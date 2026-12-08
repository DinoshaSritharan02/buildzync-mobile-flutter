import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../domain/models/project_variation.dart';
import '../providers/workspace_providers.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';

/// OWN-SCR-029: Variation Detail & Resulting Contract Impact Decision Screen.
/// Provides:
/// - Proposal Summary with trade/work item and justification
/// - Scope Comparison (Original Agreed Scope vs Proposed Revised Scope)
/// - Contractor PM Cost & Schedule Impact Assessment
/// - Resulting Contract Impact Summary (Baseline, Approved Prior Variations, Current Total, Projected Sum)
/// - Strict Contract Invariant Enforcement Banner
/// - Exact-Version Owner Approval with Concurrency Guard
/// - Rejection flow with mandatory non-empty justification
/// - Clarification request / return notes flow
/// - Owner request withdrawal / cancellation UI
class VariationDetailScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String variationId;

  const VariationDetailScreen({
    super.key,
    required this.projectId,
    required this.variationId,
  });

  @override
  ConsumerState<VariationDetailScreen> createState() => _VariationDetailScreenState();
}

class _VariationDetailScreenState extends ConsumerState<VariationDetailScreen> {
  // ----------------------------------------------------
  // ACTION DIALOGS
  // ----------------------------------------------------

  void _showApproveConfirmationDialog(
    BuildContext context,
    ProjectVariation variation,
    ContractImpactProjection? impact,
  ) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.check_circle_rounded, color: Color(0xFF166534), size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Approve Scope Variation',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You are approving ${variation.variationNumber} (Version ${variation.version}):',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  _buildDialogRow('Cost Impact:', variation.formattedCostImpact),
                  const SizedBox(height: 6),
                  _buildDialogRow('Schedule Adj.:', variation.formattedScheduleImpact),
                  if (impact != null) ...[
                    const Divider(height: 14, color: AppColors.cardBorder),
                    _buildDialogRow(
                      'Projected Total:',
                      impact.formattedProjectedTotal,
                      isBold: true,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Strict Invariant: Formal approval updates the active contract baseline. This action is legally binding and cannot be undone.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF1E40AF),
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF166534),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(dCtx);
              final success = await ref
                  .read(workspaceVariationActionNotifierProvider.notifier)
                  .approveVariation(
                    projectId: widget.projectId,
                    variationId: widget.variationId,
                    version: variation.version,
                  );

              if (mounted) {
                if (success) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Variation approved. Active project contract baseline updated.',
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                } else {
                  final state = ref.read(workspaceVariationActionNotifierProvider);
                  if (state is VariationActionError) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(state.error),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              }
            },
            child: const Text('Confirm Approval'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(
    BuildContext context,
    ProjectVariation variation,
  ) {
    final reasonController = TextEditingController();
    String? errorText;

    showDialog(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (modalCtx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.cancel_outlined, color: Color(0xFF991B1B), size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Reject Variation Proposal',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rejecting ${variation.variationNumber} (Version ${variation.version}). A documented justification is mandatory.',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Rejection Reason *',
                    hintText: 'e.g. Budget ceiling exceeded, unacceptable timeline delay...',
                    errorText: errorText,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dCtx),
                child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  final reason = reasonController.text.trim();
                  if (reason.isEmpty) {
                    setDialogState(() {
                      errorText = 'Mandatory: Please provide a reason for rejection.';
                    });
                    return;
                  }

                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(dCtx);
                  final success = await ref
                      .read(workspaceVariationActionNotifierProvider.notifier)
                      .rejectVariation(
                        projectId: widget.projectId,
                        variationId: widget.variationId,
                        version: variation.version,
                        reason: reason,
                      );

                  if (mounted) {
                    if (success) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Variation proposal rejected.'),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    } else {
                      final state = ref.read(workspaceVariationActionNotifierProvider);
                      if (state is VariationActionError) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(state.error),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  }
                },
                child: const Text('Confirm Rejection'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showClarificationDialog(
    BuildContext context,
    ProjectVariation variation,
  ) {
    final noteController = TextEditingController();
    String? errorText;

    showDialog(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (modalCtx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.edit_note_rounded, color: Color(0xFFB45309), size: 20),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Request Clarification',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Send questions or revision requests back to Contractor PM. The baseline remains untouched.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Clarification Note *',
                    hintText: 'Specify measurements, material alternatives, or schedule queries...',
                    errorText: errorText,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dCtx),
                child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  final note = noteController.text.trim();
                  if (note.isEmpty) {
                    setDialogState(() {
                      errorText = 'Clarification note cannot be empty.';
                    });
                    return;
                  }

                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(dCtx);
                  final success = await ref
                      .read(workspaceVariationActionNotifierProvider.notifier)
                      .requestVariationClarification(
                        projectId: widget.projectId,
                        variationId: widget.variationId,
                        version: variation.version,
                        clarificationNote: note,
                      );

                  if (mounted && success) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Clarification note sent to Contractor PM.'),
                        backgroundColor: AppTokens.infoBlue,
                      ),
                    );
                  }
                },
                child: const Text('Send Note'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showWithdrawConfirmationDialog(
    BuildContext context,
    ProjectVariation variation,
  ) {
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Withdraw Scope Change Request',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Are you sure you want to withdraw ${variation.variationNumber}? The request will be cancelled and removed from active assessment.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(context);
              Navigator.pop(dCtx);
              final success = await ref
                  .read(workspaceVariationActionNotifierProvider.notifier)
                  .withdrawVariationRequest(
                    projectId: widget.projectId,
                    variationId: widget.variationId,
                    version: variation.version,
                  );

              if (mounted && success) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Variation proposal withdrawn.'),
                  ),
                );
                if (navigator.canPop()) {
                  navigator.pop();
                }
              }
            },
            child: const Text('Withdraw Proposal'),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: isBold ? AppColors.navy : AppColors.textSecondary,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.navy,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ----------------------------------------------------
  // BUILD METHOD
  // ----------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final key = VariationQueryKey(
      projectId: widget.projectId,
      variationId: widget.variationId,
    );

    final variationAsync = ref.watch(workspaceVariationDetailProvider(key));
    final impactAsync = ref.watch(workspaceContractImpactProvider(key));
    final actionState = ref.watch(workspaceVariationActionNotifierProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppTokens.navyPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        title: const Text(
          'Variation Assessment',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: AppBackground(
        child: variationAsync.when(
          loading: () => const WorkspaceLoadingView(
            message: 'Loading variation details...',
          ),
          error: (error, _) => WorkspaceErrorView(
            message: 'Failed to load variation: $error',
            onRetry: () {
              ref.invalidate(workspaceVariationDetailProvider(key));
              ref.invalidate(workspaceContractImpactProvider(key));
            },
          ),
          data: (v) {
            final impact = impactAsync.asData?.value;

            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.all(AppTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Proposal Summary Card
                  _buildProposalSummaryCard(v),
                  const SizedBox(height: AppTokens.space16),

                  // 2. Scope Comparison Panel (if available)
                  if (v.originalScope != null || v.proposedScope != null) ...[
                    _buildScopeComparisonCard(v),
                    const SizedBox(height: AppTokens.space16),
                  ],

                  // 3. Contractor Impact Assessment Card
                  _buildContractorAssessmentCard(v),
                  const SizedBox(height: AppTokens.space16),

                  // 4. Resulting Contract Impact Summary Card
                  if (impact != null) ...[
                    _buildContractImpactCard(v, impact),
                    const SizedBox(height: AppTokens.space16),
                  ],

                  // 5. Legal / Invariant Banner
                  _buildLegalInvariantBanner(),
                  const SizedBox(height: AppTokens.space20),

                  // 6. Action CTAs or Status Cards
                  _buildActionSection(context, v, impact, actionState),
                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // SECTION WIDGETS
  // ----------------------------------------------------

  Widget _buildProposalSummaryCard(ProjectVariation v) {
    final isInitiatorOwner = v.initiator == VariationInitiator.owner;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  v.variationNumber,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isInitiatorOwner
                      ? const Color(0xFFEEF2FF)
                      : const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  v.initiator.displayTitle,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isInitiatorOwner
                        ? const Color(0xFF3730A3)
                        : const Color(0xFF6B21A8),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Ver. ${v.version}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            v.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Trade / Work Item: ${v.workItem}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          if (v.relatedMilestoneTitle != null && v.relatedMilestoneTitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Text(
                'Milestone Stage: ${v.relatedMilestoneTitle}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF92400E),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Change Description:',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            v.description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Justification / Reason:',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            v.reason,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          if (v.supportingAttachmentName != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.attach_file, size: 16, color: AppColors.navy),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      v.supportingAttachmentName!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Text(
                    'Attached Spec',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScopeComparisonCard(ProjectVariation v) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.compare_arrows, size: 18, color: AppColors.navy),
              SizedBox(width: 8),
              Text(
                'Scope Comparison',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (v.originalScope != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lock_outline, size: 14, color: AppColors.textMuted),
                      SizedBox(width: 6),
                      Text(
                        'Original Agreed Scope',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    v.originalScope!,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (v.proposedScope != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.edit_note, size: 16, color: Color(0xFF2563EB)),
                      SizedBox(width: 6),
                      Text(
                        'Proposed Revised Scope',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E40AF),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    v.proposedScope!,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E3A8A)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContractorAssessmentCard(ProjectVariation v) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Contractor Impact Assessment',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 14),
          if (v.assessedCostImpactCents != null) ...[
            _buildDataRow(
              'Assessed Cost Impact',
              v.formattedCostImpact,
              isBold: true,
              valueColor: v.assessedCostImpactCents! >= 0
                  ? const Color(0xFFD97706)
                  : const Color(0xFF16A34A),
            ),
            const SizedBox(height: 8),
            _buildDataRow(
              'Schedule Adjustment',
              v.formattedScheduleImpact,
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: 12),
            const Text(
              'Contractor Assessment Notes:',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              v.contractorNotes ??
                  'Assessed in accordance with CIDA civil and MEP standards and prevailing market rates.',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(Icons.hourglass_empty, size: 16, color: AppColors.textMuted),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Contractor PM has not submitted the formal cost and schedule assessment yet.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContractImpactCard(ProjectVariation v, ContractImpactProjection impact) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Resulting Contract Impact',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Projected Summary',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildDataRow(
            'Original Contract Baseline',
            impact.formattedOriginalContract,
          ),
          const SizedBox(height: 6),
          _buildDataRow(
            'Prior Approved Variations',
            impact.formattedApprovedAdjustments,
          ),
          const SizedBox(height: 6),
          _buildDataRow(
            'Current Approved Contract',
            impact.formattedCurrentApprovedTotal,
            isBold: true,
          ),
          const SizedBox(height: 6),
          _buildDataRow(
            'This Variation (Proposed)',
            impact.formattedProposedCostImpact,
            valueColor: impact.proposedCostImpactCents >= 0
                ? const Color(0xFFD97706)
                : const Color(0xFF16A34A),
          ),
          const Divider(height: 18, color: AppColors.cardBorder),
          _buildDataRow(
            'Projected Total if Approved',
            impact.formattedProjectedTotal,
            isBold: true,
            valueColor: AppColors.navy,
          ),
          const SizedBox(height: 8),
          _buildDataRow(
            'Timeline Impact',
            '${impact.currentDurationDays}d → ${impact.projectedDurationDays}d (${impact.proposedScheduleDays >= 0 ? "+" : ""}${impact.proposedScheduleDays}d)',
          ),
        ],
      ),
    );
  }

  Widget _buildLegalInvariantBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            color: Color(0xFF2563EB),
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Strict contract invariant: Only formal Owner approval mutates approved contract total. Proposing a variation never alters active baseline.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF1E40AF),
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionSection(
    BuildContext context,
    ProjectVariation v,
    ContractImpactProjection? impact,
    VariationActionState actionState,
  ) {
    if (actionState is VariationActionLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: CircularProgressIndicator(color: AppColors.navy),
        ),
      );
    }

    if (v.status == VariationStatus.assessed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BuildZyncButton(
            onPressed: () => _showApproveConfirmationDialog(context, v, impact),
            text: 'Approve Variation & Update Baseline',
            icon: Icons.check_circle_rounded,
          ),
          const SizedBox(height: 10),
          BuildZyncButton(
            onPressed: () => _showRejectDialog(context, v),
            text: 'Reject Variation Proposal',
            icon: Icons.cancel_outlined,
            isOutlined: true,
          ),
          const SizedBox(height: 10),
          BuildZyncButton(
            onPressed: () => _showClarificationDialog(context, v),
            text: 'Request Clarification / Return Note',
            icon: Icons.edit_note_rounded,
            isOutlined: true,
          ),
        ],
      );
    }

    if (v.status == VariationStatus.proposed ||
        v.status == VariationStatus.clarificationRequested) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.hourglass_top_rounded,
                      color: Color(0xFFB45309),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        v.status == VariationStatus.clarificationRequested
                            ? 'Clarification Requested — Awaiting Contractor Assessment'
                            : 'Awaiting Contractor Cost & Schedule Assessment',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
                if (v.ownerClarificationNotes != null &&
                    v.ownerClarificationNotes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Active Note: ${v.ownerClarificationNotes}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          BuildZyncButton(
            onPressed: () => _showClarificationDialog(context, v),
            icon: Icons.edit_note_rounded,
            text: 'Add Clarification Note',
          ),
          if (v.isOwnerWithdrawable) ...[
            const SizedBox(height: 10),
            BuildZyncButton(
              onPressed: () => _showWithdrawConfirmationDialog(context, v),
              icon: Icons.delete_outline_rounded,
              isOutlined: true,
              text: 'Withdraw Proposal',
            ),
          ],
        ],
      );
    }

    if (v.status == VariationStatus.approved ||
        v.status == VariationStatus.implementing ||
        v.status == VariationStatus.completed) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFBBF7D0)),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified, color: Color(0xFF166534), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Approved Baseline · Applied to Contract',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: Color(0xFF166534),
                    ),
                  ),
                  if (v.decidedAt != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Approved on ${v.decidedAt!.toLocal().toString().substring(0, 10)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (v.status == VariationStatus.rejected) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.cancel, color: Color(0xFF991B1B), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Variation Proposal Rejected',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                ),
              ],
            ),
            if (v.rejectionReason != null) ...[
              const SizedBox(height: 6),
              Text(
                'Documented Reason: ${v.rejectionReason}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF7F1D1D),
                  height: 1.3,
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (v.status == VariationStatus.withdrawn) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const Row(
          children: [
            Icon(Icons.remove_circle_outline, color: AppColors.textSecondary, size: 20),
            SizedBox(width: 8),
            Text(
              'Variation Proposal Withdrawn by Owner',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildDataRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 13.5 : 12.5,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: isBold ? AppColors.navy : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          flex: 0,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isBold ? 14 : 12.5,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
              color: valueColor ?? AppColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}
