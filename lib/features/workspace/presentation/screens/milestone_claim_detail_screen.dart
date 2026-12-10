import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/file_storage_repository.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../domain/models/external_payment_record.dart';
import '../../domain/models/project_claim.dart';
import '../../domain/utils/financial_utils.dart';
import '../providers/workspace_providers.dart';
import '../widgets/payment_receipt_viewer.dart';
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
        backgroundColor: AppTokens.navyPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        title: const Text(
          'Milestone Claim & Payment',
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
                    totalSentCents: totalSentCents,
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
                        fontSize: 12,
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
                    fontSize: 12,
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
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: claim.claimType == 'MaterialAdvance'
                  ? const Color(0xFFFFF7ED)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: claim.claimType == 'MaterialAdvance'
                    ? const Color(0xFFFED7AA)
                    : AppColors.cardBorder,
              ),
            ),
            child: Text(
              claim.claimType.toLowerCase() == 'materialadvance'
                  ? 'Material Full Payment · 100% Direct Settlement (No Advance Split)'
                  : (claim.claimType.toLowerCase() == 'labourdraw' ||
                          claim.claimType.toLowerCase() == 'laboursalary')
                      ? 'Milestone Workforce Salary Claim'
                      : (claim.variationAmountCents > 0 &&
                              claim.plannedAmountCents == 0)
                          ? 'Approved Variation Extra Payment Claim'
                          : 'Milestone Progress Valuation',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: claim.claimType.toLowerCase() == 'materialadvance'
                    ? const Color(0xFFC2410C)
                    : AppColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            claim.claimType == 'MaterialAdvance'
                ? 'Full Material Payment Due'
                : 'Claim Amount Payable',
            style: const TextStyle(
              fontSize: 12,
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
                    fontSize: 12,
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
                            fontSize: 12,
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
                    fontSize: 12,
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
            'Logged Remittances & Receipts:',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          for (final p in payments)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          FinancialUtils.formatLkr(p.amountSentCents),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: p.contractorAcknowledged
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          p.contractorAcknowledged ? 'PM Verified' : 'Pending PM Check',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.contractorAcknowledged
                                ? const Color(0xFF166534)
                                : const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${(p.bankName != null && p.bankName!.isNotEmpty) ? p.bankName! : p.paymentMethod} · ${_formatDate(p.dateSent)}${p.referenceNumber.isNotEmpty ? ' · Ref: ${p.referenceNumber}' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (hasPaymentReceiptAttachment(p)) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => openPaymentReceiptViewer(context, ref, p),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isPdfPaymentReceipt(p)
                                  ? Icons.picture_as_pdf_rounded
                                  : Icons.receipt_long_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                p.receiptDocumentName?.isNotEmpty == true
                                    ? 'View Receipt: ${p.receiptDocumentName}'
                                    : 'View Uploaded Receipt',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.open_in_new_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 6),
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
            latestPayment.referenceNumber.isNotEmpty
                ? 'Owner recorded payment sent (${latestPayment.referenceNumber})'
                : 'Owner uploaded payment receipt (${latestPayment.receiptDocumentName ?? "Attached Slip"})',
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
    required int totalSentCents,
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
      final remainingCents = (claim.claimAmountCents - totalSentCents)
          .clamp(0, claim.claimAmountCents);
      return BuildZyncButton(
        isLoading: isLoading,
        onPressed: remainingCents <= 0
            ? null
            : () => _openRecordPaymentModal(
                claim,
                maxPayableCents: remainingCents,
              ),
        icon: Icons.payments_outlined,
        text: remainingCents <= 0
            ? 'Full Claim Remittance Recorded'
            : 'Record External Payment Sent',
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

  void _openRecordPaymentModal(
    ProjectClaim claim, {
    required int maxPayableCents,
  }) {
    final refController = TextEditingController();
    final amountController = TextEditingController(
      text: FinancialUtils.minorUnitsToDecimalString(maxPayableCents),
    );
    final noteController = TextEditingController();
    String selectedBank = 'Commercial Bank';
    String selectedMethod = 'Bank Transfer (CEFT / SLIPS)';
    DateTime selectedPaymentDate = DateTime.now();
    Uint8List? pickedReceiptBytes;
    String? pickedReceiptName;
    String? pickedReceiptMime;
    bool isUploading = false;
    String? formError;

    String resolveMime(String fileName, {required bool isPdf}) {
      final lower = fileName.toLowerCase();
      if (lower.endsWith('.pdf') || isPdf) return 'application/pdf';
      if (lower.endsWith('.png')) return 'image/png';
      if (lower.endsWith('.webp')) return 'image/webp';
      return 'image/jpeg';
    }

    Future<void> pickReceipt(
      StateSetter setModalState, {
      required bool pdfMode,
    }) async {
      try {
        final picked = await FilePicker.pickFile(
          type: pdfMode ? FileType.custom : FileType.image,
          allowedExtensions: pdfMode ? const ['pdf'] : null,
        );
        if (picked == null) return;
        final bytes = await picked.readAsBytes();
        if (bytes.isEmpty) {
          setModalState(() {
            formError = 'Selected receipt file is empty.';
          });
          return;
        }
        if (bytes.length > 10 * 1024 * 1024) {
          setModalState(() {
            formError = 'Receipt file must be smaller than 10 MB.';
          });
          return;
        }
        final mime = resolveMime(picked.name, isPdf: pdfMode);
        setModalState(() {
          pickedReceiptBytes = bytes;
          pickedReceiptName = picked.name;
          pickedReceiptMime = mime;
          formError = null;
        });
      } catch (e) {
        setModalState(() {
          formError = 'Could not read selected file: $e';
        });
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppTokens.borderMedium,
                      borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                    ),
                  ),
                ),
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
                      tooltip: 'Close',
                      icon: const Icon(Icons.close, color: AppColors.textMuted),
                      onPressed: isUploading ? null : () => Navigator.pop(ctx),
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
                            fontSize: 12,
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
                    padding: const EdgeInsets.all(10),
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

                // Amount field
                TextField(
                  controller: amountController,
                  readOnly: claim.claimType == 'MaterialAdvance',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: claim.claimType == 'MaterialAdvance'
                        ? 'Full Material Payment Amount (LKR) *'
                        : 'Remitted Amount (LKR) *',
                    hintText: 'e.g., 400000.00',
                    helperText: claim.claimType == 'MaterialAdvance'
                        ? 'Full approved material amount must be settled in full.'
                        : null,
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
                  initialValue: selectedBank,
                  decoration: InputDecoration(
                    labelText: 'Bank / Institution *',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                  items: const [
                    'Commercial Bank',
                    'Sampath Bank',
                    'Hatton National Bank (HNB)',
                    'Bank of Ceylon (BOC)',
                    "People's Bank",
                    'Nations Trust Bank',
                    'Seylan Bank',
                    'DFCC Bank',
                    'Other Bank',
                  ]
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m, style: const TextStyle(fontSize: 13)),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setModalState(() => selectedBank = val!),
                ),
                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  initialValue: selectedMethod,
                  decoration: InputDecoration(
                    labelText: 'Transfer Method *',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                  items: const [
                    'Bank Transfer (CEFT / SLIPS)',
                    'Online / Mobile Banking',
                    'Bank Counter Cash Deposit',
                    'Cheque Deposit',
                  ]
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(m, style: const TextStyle(fontSize: 13)),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setModalState(() => selectedMethod = val!),
                ),
                const SizedBox(height: 12),

                InkWell(
                  onTap: isUploading
                      ? null
                      : () async {
                          final chosen = await showDatePicker(
                            context: modalCtx,
                            initialDate: selectedPaymentDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 1)),
                          );
                          if (chosen != null) {
                            setModalState(() => selectedPaymentDate = chosen);
                          }
                        },
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Transfer Date *',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(
                      _formatDate(selectedPaymentDate),
                      style: const TextStyle(fontSize: 14, color: AppColors.navy),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: refController,
                  decoration: InputDecoration(
                    labelText: 'Bank Reference / Slip # (or attach receipt below)',
                    hintText: 'e.g., CEFT-20261209-8841',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Receipt Upload Section (Photo or PDF)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Upload Payment Receipt (Photo or PDF)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Attach your bank slip photo or PDF advice so Contractor PM can verify and save it in Payment History.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isUploading
                                  ? null
                                  : () => pickReceipt(setModalState, pdfMode: false),
                              icon: const Icon(Icons.photo_camera_outlined, size: 18),
                              label: const Text('Receipt Photo'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: isUploading
                                  ? null
                                  : () => pickReceipt(setModalState, pdfMode: true),
                              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                              label: const Text('PDF Document'),
                            ),
                          ),
                        ],
                      ),
                      if (pickedReceiptBytes != null && pickedReceiptName != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Row(
                            children: [
                              if (pickedReceiptMime?.startsWith('image/') == true)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.memory(
                                    pickedReceiptBytes!,
                                    width: 44,
                                    height: 44,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              else
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.picture_as_pdf_rounded,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pickedReceiptName!,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.navy,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${(pickedReceiptBytes!.length / 1024).toStringAsFixed(0)} KB · Ready to upload',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF166534),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove Receipt',
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: isUploading
                                    ? null
                                    : () {
                                        setModalState(() {
                                          pickedReceiptBytes = null;
                                          pickedReceiptName = null;
                                          pickedReceiptMime = null;
                                        });
                                      },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: noteController,
                  decoration: InputDecoration(
                    labelText: 'Transfer Note (Optional)',
                    hintText: 'e.g., Paid in full via CEFT online transfer',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                BuildZyncButton(
                  isLoading: isUploading,
                  onPressed: () async {
                    final cleanRef = refController.text.trim();
                    if (cleanRef.isEmpty && pickedReceiptBytes == null) {
                      setModalState(() {
                        formError =
                            'Please enter a Bank Reference Number or upload a receipt photo/PDF.';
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

                    if (maxPayableCents > 0 && amountCents > maxPayableCents) {
                      setModalState(() {
                        formError =
                            'Amount exceeds remaining payable balance (${FinancialUtils.formatLkr(maxPayableCents)}).';
                      });
                      return;
                    }

                    String? uploadedAssetId;
                    if (pickedReceiptBytes != null &&
                        pickedReceiptName != null &&
                        pickedReceiptMime != null) {
                      setModalState(() {
                        isUploading = true;
                        formError = null;
                      });
                      try {
                        final uploaded = await ref
                            .read(fileStorageRepositoryProvider)
                            .uploadBytes(
                              bytes: pickedReceiptBytes!,
                              fileName: pickedReceiptName!,
                              mimeType: pickedReceiptMime!,
                              category: 'PaymentSlip',
                              projectId: widget.projectId,
                              accessClass: 'OwnerShared',
                            );
                        uploadedAssetId = uploaded.fileAssetId;
                      } catch (e) {
                        setModalState(() {
                          isUploading = false;
                          formError = 'Receipt upload failed: $e';
                        });
                        return;
                      }
                    }

                    final receiptNote = noteController.text.trim();
                    final resolvedDocName = pickedReceiptName ??
                        (receiptNote.isNotEmpty ? receiptNote : null);

                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    ref
                        .read(workspaceFinanceActionNotifierProvider.notifier)
                        .recordExternalPaymentSent(
                          projectId: widget.projectId,
                          claimId: claim.id,
                          amountSentCents: amountCents,
                          paymentMethod: selectedMethod,
                          referenceNumber: cleanRef,
                          bankName: selectedBank,
                          paymentDate: selectedPaymentDate,
                          receiptDocumentName: resolvedDocName,
                          slipFileAssetId: uploadedAssetId,
                          receiptMimeType: pickedReceiptMime,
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
                      fontSize: 12,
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
