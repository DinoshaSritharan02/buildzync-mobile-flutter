import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../domain/models/external_payment_record.dart';
import '../../domain/models/project_claim.dart';
import '../../domain/utils/financial_utils.dart';
import '../providers/workspace_providers.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';

/// OWN-SCR-024: Milestone Claim Detail & External Bank Transfer Recording Screen.
/// Provides:
/// - 3-Category Cost Classification Deep-Dive (Base, Variation, Unforeseen)
/// - Supporting Evidence inspection
/// - Owner Claim Approval & Mandatory-Reason Rejection
/// - External Bank Transfer Recording form (F13)
/// - Bank receipt slip preview & removal flow
/// - Separate Payment Sent vs PM Verified Receipt Reconciliation Status
class MilestoneClaimDetailScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String claimId;

  const MilestoneClaimDetailScreen({
    super.key,
    required this.projectId,
    required this.claimId,
  });

  @override
  ConsumerState<MilestoneClaimDetailScreen> createState() =>
      _MilestoneClaimDetailScreenState();
}

class _MilestoneClaimDetailScreenState
    extends ConsumerState<MilestoneClaimDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final queryKey = ClaimQueryKey(
      projectId: widget.projectId,
      claimId: widget.claimId,
    );

    final claimAsync = ref.watch(workspaceClaimDetailProvider(queryKey));
    final paymentsAsync = ref.watch(workspaceClaimPaymentsProvider(queryKey));
    final actionState = ref.watch(workspaceFinanceActionNotifierProvider);

    ref.listen<FinanceActionState>(workspaceFinanceActionNotifierProvider,
        (previous, next) {
      if (next is FinanceActionSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.message),
            backgroundColor: AppColors.success,
          ),
        );
      } else if (next is FinanceActionError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.message),
            backgroundColor: AppColors.error,
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        elevation: 0,
        title: const Text(
          'Milestone Claim & Payment',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: AppBackground(
        child: claimAsync.when(
          loading: () =>
              const WorkspaceLoadingView(message: 'Loading claim details...'),
          error: (err, stack) => WorkspaceErrorView(
            message: 'Failed to load claim: $err',
            onRetry: () => ref.invalidate(workspaceClaimDetailProvider(queryKey)),
          ),
          data: (claim) {
            final payments = paymentsAsync.asData?.value ?? [];
            final totalSentCents = payments.fold<int>(
              0,
              (sum, p) => sum + p.amountSentCents,
            );
            final totalAcknowledgedCents = payments
                .where((p) => p.contractorAcknowledged)
                .fold<int>(
                  0,
                  (sum, p) => sum + (p.amountAcknowledgedCents ?? p.amountSentCents),
                );

            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.all(AppTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Claim Summary Card
                  _buildClaimSummaryCard(claim),
                  const SizedBox(height: AppTokens.space16),

                  // 2. 3-Category Cost Classification Deep-Dive Card
                  _buildCostDeepDiveCard(claim),
                  const SizedBox(height: AppTokens.space16),

                  // 3. Reconciliation Status Card (if payments exist)
                  if (payments.isNotEmpty) ...[
                    _buildReconciliationCard(
                      claim: claim,
                      payments: payments,
                      totalSentCents: totalSentCents,
                      totalAcknowledgedCents: totalAcknowledgedCents,
                    ),
                    const SizedBox(height: AppTokens.space16),
                  ],

                  // 4. Decision Actions / CTA Buttons
                  _buildActionButtons(
                    claim: claim,
                    payments: payments,
                    actionState: actionState,
                  ),
                  const SizedBox(height: AppTokens.space32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildClaimSummaryCard(ProjectClaim claim) {
    Color statusBg;
    Color statusText;
    switch (claim.status) {
      case ClaimStatus.submitted:
        statusBg = const Color(0xFFEFF6FF);
        statusText = const Color(0xFF1D4ED8);
        break;
      case ClaimStatus.approved:
        statusBg = const Color(0xFFDCFCE7);
        statusText = const Color(0xFF166534);
        break;
      case ClaimStatus.rejected:
      case ClaimStatus.disputed:
        statusBg = const Color(0xFFFEE2E2);
        statusText = const Color(0xFFDC2626);
        break;
      case ClaimStatus.paidSent:
        statusBg = const Color(0xFFFEF3C7);
        statusText = const Color(0xFFD97706);
        break;
      case ClaimStatus.paidAcknowledged:
        statusBg = const Color(0xFFDCFCE7);
        statusText = const Color(0xFF166534);
        break;
      case ClaimStatus.clarificationRequested:
        statusBg = const Color(0xFFF3E8FF);
        statusText = const Color(0xFF7E22CE);
        break;
    }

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      claim.claimNumber,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      claim.milestoneTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  claim.status.displayName.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: statusText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Submitted on ${_formatDate(claim.submittedAt)} · Contractor: ${claim.contractorName}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Claim Amount Payable',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            FinancialUtils.formatLkr(claim.claimAmountCents),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.cardBorder),
          const SizedBox(height: 12),
          _buildRow('Supporting Documentation', claim.supportingEvidenceTitle),
          _buildRow('Claim Status', claim.status.displayName),
          if (claim.rejectionReason != null && claim.rejectionReason!.isNotEmpty)
            _buildRow('Rejection Reason', claim.rejectionReason!),
        ],
      ),
    );
  }

  Widget _buildCostDeepDiveCard(ProjectClaim claim) {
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
            children: [
              const Expanded(
                child: Text(
                  'Cost Classification Breakdown',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  '3-Category Audit',
                  style: TextStyle(
                    color: Color(0xFF1D4ED8),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Granular audit of scheduled base contract cost vs extra variation and site contingencies.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),

          // 1. Planned Base Cost
          _buildCostBreakdownRow(
            icon: Icons.assignment_outlined,
            iconColor: const Color(0xFF2563EB),
            cardColor: const Color(0xFFF8FAFC),
            borderColor: AppColors.cardBorder,
            labelColor: AppColors.navy,
            amountColor: const Color(0xFF1D4ED8),
            label: '1. Planned Base Scope Cost',
            amountText: FinancialUtils.formatLkr(claim.plannedAmountCents),
          ),
          const SizedBox(height: 8),

          // 2. Approved Scope Variation Cost
          _buildCostBreakdownRow(
            icon: Icons.edit_note_rounded,
            iconColor: const Color(0xFFD97706),
            cardColor: const Color(0xFFFFFBEB),
            borderColor: const Color(0xFFFDE68A),
            labelColor: const Color(0xFF92400E),
            amountColor: claim.variationAmountCents > 0
                ? const Color(0xFFD97706)
                : AppColors.textMuted,
            label: '2. Scope Variation Extra',
            amountText: claim.variationAmountCents > 0
                ? '+ ${FinancialUtils.formatLkr(claim.variationAmountCents)}'
                : 'LKR 0.00 (None)',
          ),
          const SizedBox(height: 8),

          // 3. Unforeseen / Site Contingency Extra Cost
          _buildCostBreakdownRow(
            icon: Icons.warning_amber_rounded,
            iconColor: const Color(0xFF9333EA),
            cardColor: const Color(0xFFFAF5FF),
            borderColor: const Color(0xFFE9D5FF),
            labelColor: const Color(0xFF6B21A8),
            amountColor: claim.unforeseenAmountCents > 0
                ? const Color(0xFF9333EA)
                : AppColors.textMuted,
            label: '3. Unforeseen / Site Contingency',
            amountText: claim.unforeseenAmountCents > 0
                ? '+ ${FinancialUtils.formatLkr(claim.unforeseenAmountCents)}'
                : 'LKR 0.00 (None)',
          ),

          // Extra Cost Reason Justification Card (if applicable)
          if (claim.extraCostReason != null && claim.extraCostReason!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Tracked Justification & Site Event Reason:',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    claim.extraCostReason!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.navy,
                      height: 1.35,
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

  Widget _buildReconciliationCard({
    required ProjectClaim claim,
    required List<ExternalPaymentRecord> payments,
    required int totalSentCents,
    required int totalAcknowledgedCents,
  }) {
    final latestPayment = payments.first;
    final isReconciled = latestPayment.contractorAcknowledged;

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
            children: [
              const Expanded(
                child: Text(
                  'Reconciliation Status',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isReconciled
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isReconciled ? 'Reconciled' : 'Awaiting Acknowledgement',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isReconciled
                        ? const Color(0xFF166534)
                        : const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildRow(
            'Approved Claim Amount',
            FinancialUtils.formatLkr(claim.claimAmountCents),
          ),
          _buildRow(
            'Owner Marked Sent',
            FinancialUtils.formatLkr(totalSentCents),
          ),
          _buildRow(
            'Contractor Acknowledged',
            isReconciled
                ? FinancialUtils.formatLkr(totalAcknowledgedCents)
                : 'LKR 0.00 (Awaiting Receipt)',
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.cardBorder),
          const SizedBox(height: 12),
          const Text(
            'Audit Trail Timeline:',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          _buildTimelineItem(
            'Owner recorded payment sent (${latestPayment.referenceNumber})',
            _formatDateTime(latestPayment.dateSent),
            true,
          ),
          _buildTimelineItem(
            'Contractor receipt acknowledgement',
            isReconciled && latestPayment.acknowledgedAt != null
                ? '${_formatDateTime(latestPayment.acknowledgedAt!)} (${latestPayment.officialReceiptNumber ?? "Official Receipt"})'
                : 'Pending confirmation',
            isReconciled,
          ),
          _buildTimelineItem(
            'Reconciled in project financial ledger',
            '',
            isReconciled,
          ),
          const SizedBox(height: 14),

          // Banner
          if (!isReconciled) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.hourglass_top_rounded,
                    color: Color(0xFFB45309),
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Awaiting Contractor Receipt Confirmation',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: Color(0xFF92400E),
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Payment transfer details are logged. The Contractor Portal will reconcile the ledger automatically once the contractor confirms bank credit.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF92400E),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: Color(0xFF166534),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Payment Reconciled & Cleared',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: Color(0xFF166534),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Contractor PM has verified bank credit and issued official receipt ${latestPayment.officialReceiptNumber ?? ""}.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF166534),
                            height: 1.35,
                          ),
                        ),
                      ],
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

  Widget _buildActionButtons({
    required ProjectClaim claim,
    required List<ExternalPaymentRecord> payments,
    required FinanceActionState actionState,
  }) {
    final isLoading = actionState is FinanceActionLoading;

    if (claim.status == ClaimStatus.submitted ||
        claim.status == ClaimStatus.clarificationRequested) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BuildZyncButton(
            isLoading: isLoading,
            onPressed: () => _confirmApproveClaim(claim),
            text: 'Approve Milestone Claim',
            icon: Icons.check_circle_outline,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              side: const BorderSide(color: AppColors.error),
            ),
            onPressed: isLoading ? null : () => _showRejectDialog(claim),
            icon: const Icon(
              Icons.cancel_outlined,
              color: AppColors.error,
              size: 18,
            ),
            label: const Text(
              'Reject Claim / Request Clarification',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    } else if (claim.status == ClaimStatus.approved ||
        claim.status == ClaimStatus.paidSent) {
      return BuildZyncButton(
        isLoading: isLoading,
        onPressed: () => _openRecordPaymentModal(claim),
        icon: Icons.payments_outlined,
        text: 'Record External Payment Sent',
      );
    }

    return const SizedBox.shrink();
  }

  void _confirmApproveClaim(ProjectClaim claim) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Approve Milestone Claim?',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy),
        ),
        content: Text(
          'Are you sure you want to approve claim ${claim.claimNumber} for ${FinancialUtils.formatLkr(claim.claimAmountCents)}? Once approved, you will be able to record your external bank remittance proof.',
          style: const TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(workspaceFinanceActionNotifierProvider.notifier)
                  .approveClaim(
                    projectId: widget.projectId,
                    claimId: claim.id,
                    version: claim.version,
                  );
            },
            child: const Text('Confirm Approval'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(ProjectClaim claim) {
    final reasonController = TextEditingController();
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Reject Claim / Clarification',
            style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Please provide a specific reason for rejecting or requesting clarification from the contractor. This reason is mandatory.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Rejection / Clarification Reason *',
                  hintText: 'e.g., Discrepancy in square meters or supporting test records.',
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
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                final reason = reasonController.text.trim();
                if (reason.isEmpty) {
                  setDialogState(() {
                    errorText = 'Rejection reason is mandatory';
                  });
                  return;
                }
                Navigator.pop(ctx);
                ref
                    .read(workspaceFinanceActionNotifierProvider.notifier)
                    .rejectClaim(
                      projectId: widget.projectId,
                      claimId: claim.id,
                      version: claim.version,
                      reason: reason,
                    );
              },
              child: const Text('Submit Rejection'),
            ),
          ],
        ),
      ),
    );
  }

  void _openRecordPaymentModal(ProjectClaim claim) {
    final refController = TextEditingController(
      text: 'TXN-${DateTime.now().millisecondsSinceEpoch % 100000}',
    );
    final amountController = TextEditingController(
      text: FinancialUtils.minorUnitsToDecimalString(claim.claimAmountCents),
    );
    String selectedMethod = 'Bank Transfer (Commercial Bank)';
    String? attachedFileName;
    String? attachedAssetPath;
    String? formError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Record External Payment Sent',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textMuted),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Record bank transfer or slip reference for funds moved outside BuildZync.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),

                // Crucial Disclaimer Notice
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Color(0xFF1D4ED8)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Notice: This action records an external bank transfer you have already made. It does not transfer funds or confirm bank receipt. Verified progress updates only after contractor bank reconciliation.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF1E40AF),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (formError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      formError!,
                      style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Amount field (allows partial payments)
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Remitted Amount (LKR) *',
                    hintText: 'e.g., 4000000.00',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  initialValue: selectedMethod,
                  decoration: InputDecoration(
                    labelText: 'Payment Method *',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                  items: [
                    'Bank Transfer (Commercial Bank)',
                    'Bank Transfer (Sampath Bank)',
                    'Bank Transfer (HNB)',
                    'Bank Transfer (BOC)',
                    'Bank Cheque Deposit',
                  ]
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m, style: const TextStyle(fontSize: 13)),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => selectedMethod = val!,
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: refController,
                  decoration: InputDecoration(
                    labelText: 'Bank Reference / Slip Number *',
                    hintText: 'e.g., TXN-9847291',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Bank Slip Attachment Selection & Preview
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(
                      color: attachedFileName != null
                          ? AppColors.success
                          : AppColors.cardBorder,
                    ),
                  ),
                  onPressed: () {
                    // Simulate picking bank slip receipt attachment
                    final fakeSlipName =
                        'Transfer-Slip-${refController.text.trim().replaceAll(" ", "-")}.pdf';
                    setModalState(() {
                      attachedFileName = fakeSlipName;
                      attachedAssetPath = 'mock/receipts/$fakeSlipName';
                    });
                  },
                  icon: Icon(
                    attachedFileName != null
                        ? Icons.verified_outlined
                        : Icons.upload_file_outlined,
                    size: 18,
                    color: attachedFileName != null
                        ? AppColors.success
                        : AppColors.navy,
                  ),
                  label: Text(
                    attachedFileName != null
                        ? 'Attached: $attachedFileName'
                        : 'Attach Bank Transfer Slip (PDF/Photo)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: attachedFileName != null
                          ? AppColors.success
                          : AppColors.navy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                if (attachedFileName != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(50, 24),
                        ),
                        onPressed: () {
                          setModalState(() {
                            attachedFileName = null;
                            attachedAssetPath = null;
                          });
                        },
                        icon: const Icon(Icons.delete_outline, size: 14),
                        label: const Text('Remove attachment',
                            style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 18),
                BuildZyncButton(
                  onPressed: () {
                    final cleanRef = refController.text.trim();
                    if (cleanRef.isEmpty) {
                      setModalState(() {
                        formError = 'Bank Reference Number is required.';
                      });
                      return;
                    }

                    int amountCents;
                    try {
                      amountCents = FinancialUtils.decimalStringToMinorUnits(
                        amountController.text,
                      );
                    } catch (e) {
                      setModalState(() {
                        formError = 'Please enter a valid numeric amount.';
                      });
                      return;
                    }

                    if (amountCents <= 0) {
                      setModalState(() {
                        formError = 'Amount must be greater than zero.';
                      });
                      return;
                    }

                    Navigator.pop(ctx);
                    ref
                        .read(workspaceFinanceActionNotifierProvider.notifier)
                        .recordExternalPaymentSent(
                          projectId: widget.projectId,
                          claimId: claim.id,
                          amountSentCents: amountCents,
                          paymentMethod: selectedMethod,
                          referenceNumber: cleanRef,
                          receiptDocumentName: attachedFileName,
                          receiptAssetPath: attachedAssetPath,
                        );
                  },
                  text: 'Confirm Payment Sent Record',
                  icon: Icons.check_circle_outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCostBreakdownRow({
    required IconData icon,
    required Color iconColor,
    required Color cardColor,
    required Color borderColor,
    required Color labelColor,
    required Color amountColor,
    required String label,
    required String amountText,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: labelColor,
                  ),
                ),
                Text(
                  amountText,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: amountColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(String title, String time, bool isDone) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isDone ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: isDone ? const Color(0xFF16A34A) : AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: isDone ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12,
                    color: AppColors.navy,
                  ),
                ),
                if (time.isNotEmpty)
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${_formatDate(date)}, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
