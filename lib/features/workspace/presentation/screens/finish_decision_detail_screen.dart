// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../domain/models/owner_decision_item.dart';
import '../../domain/utils/financial_utils.dart';
import '../providers/workspace_providers.dart';
import '../widgets/modern_photo_viewer_modal.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';
import 'access_denied_screen.dart';

/// Screen implementing OWN-SCR-027: Finish & Material Decision Detail & Full Material Settlement.
/// Supports comparing 2–4 curated finish options with photo viewer, selecting an option,
/// rejecting options with mandatory reason, approving/rejecting standard material specs,
/// and navigating to the linked full material payment claim or recording direct payment proof.
class FinishDecisionDetailScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String decisionId;

  const FinishDecisionDetailScreen({
    super.key,
    required this.projectId,
    required this.decisionId,
  });

  @override
  ConsumerState<FinishDecisionDetailScreen> createState() =>
      _FinishDecisionDetailScreenState();
}

class _FinishDecisionDetailScreenState
    extends ConsumerState<FinishDecisionDetailScreen> {
  String? _selectedOptionId;
  final TextEditingController _notesController = TextEditingController();

  // Advance payment form controllers
  final TextEditingController _advanceRefController = TextEditingController();
  final TextEditingController _advanceAmountController = TextEditingController();
  final TextEditingController _advanceReceiptController = TextEditingController();
  final DateTime _advanceDateSent = DateTime.now();

  @override
  void dispose() {
    _notesController.dispose();
    _advanceRefController.dispose();
    _advanceAmountController.dispose();
    _advanceReceiptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queryKey = DecisionQueryKey(
      projectId: widget.projectId,
      decisionId: widget.decisionId,
    );
    final decisionAsync = ref.watch(workspaceDecisionDetailProvider(queryKey));
    final actionState = ref.watch(workspaceDecisionActionNotifierProvider);

    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: BzAppBar(
        title: 'Decision Review',
        showBackButton: true,
        actions: [
          IconButton(
            tooltip: 'Refresh decision details',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(workspaceDecisionDetailProvider(queryKey)),
          ),
        ],
      ),
      body: decisionAsync.when(
        loading: () => const WorkspaceLoadingView(
          message: 'Loading decision details...',
        ),
        error: (err, stack) {
          if (err is ForbiddenException || err.toString().contains('Access denied')) {
            return AccessDeniedScreen(
              attemptedRoute: '/project/${widget.projectId}/actions/decisions/${widget.decisionId}',
              denialReason: 'Access denied. You do not have permission to view this project or action.',
              currentProjectId: widget.projectId,
            );
          }
          return WorkspaceErrorView(
            title: 'Decision Unavailable',
            message: err,
            onRetry: () => ref.invalidate(workspaceDecisionDetailProvider(queryKey)),
          );
        },
        data: (decision) {
          final isCurated = decision.decisionType == DecisionType.curatedFinishPackage;
          final isPending = decision.status.isPending;

          // Default selection if already selected
          if (_selectedOptionId == null && decision.selectedOptionId != null) {
            _selectedOptionId = decision.selectedOptionId;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Header Card with Status & Version
                _buildHeaderCard(decision),
                const SizedBox(height: AppTokens.space16),

                // 2. Contractor Context
                _buildContextCard(decision),
                const SizedBox(height: AppTokens.space16),

                // 3. Decision Content: Curated Options vs Standard Spec
                if (isCurated) ...[
                  Text(
                    'Curated Finish Options (${decision.options.length} Available)',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  ...decision.options.map(
                    (option) => _buildCuratedOptionCard(decision, option, isPending),
                  ),
                ] else ...[
                  _buildStandardSpecCard(decision),
                ],
                const SizedBox(height: AppTokens.space16),

                // 4. Owner Selection Notes (Editable when pending, viewable when resolved)
                if (isPending) ...[
                  const Text(
                    'Optional Selection Note',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  TextField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'e.g. Confirming matte finish for wet area compliance...',
                      hintStyle: const TextStyle(fontSize: 12, color: AppTokens.textSecondary),
                      filled: true,
                      fillColor: AppTokens.surfaceWhite,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radius8),
                        borderSide: const BorderSide(color: AppTokens.borderLight),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.space16),
                ] else if (decision.ownerSelectionNotes != null) ...[
                  _buildResolvedNoteBanner(
                    title: 'Owner Selection Note',
                    note: decision.ownerSelectionNotes!,
                    icon: Icons.notes_outlined,
                    color: AppTokens.infoBlue,
                  ),
                  const SizedBox(height: AppTokens.space16),
                ],

                // 5. Rejection Reason Banner if rejected
                if (decision.status.isRejected && decision.rejectionReason != null) ...[
                  _buildResolvedNoteBanner(
                    title: 'Rejection Justification',
                    note: decision.rejectionReason!,
                    icon: Icons.cancel_outlined,
                    color: AppTokens.dangerRed,
                  ),
                  const SizedBox(height: AppTokens.space16),
                ],

                // 6. Linked Full Material Payment Claim (Unified Payment Pipeline)
                if (decision.linkedClaimId != null &&
                    decision.linkedClaimId!.isNotEmpty) ...[
                  _buildLinkedFullClaimCard(decision),
                  const SizedBox(height: AppTokens.space16),
                ] else if (decision.requiresAdvancePayment) ...[
                  // Legacy single-step fallback when no separate Claim row is linked yet
                  _buildAdvancePaymentSection(decision),
                  const SizedBox(height: AppTokens.space16),
                ],

                // 7. Legal Invariant Banner
                _buildLegalInvariantBanner(),
                const SizedBox(height: AppTokens.space24),

                // 8. Action Buttons (when pending)
                if (isPending)
                  _buildPendingActionButtons(decision, actionState),
                const SizedBox(height: AppTokens.space32),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderCard(OwnerDecisionItem decision) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        border: Border.all(color: AppTokens.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTokens.navyPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppTokens.radius8),
                ),
                child: Text(
                  '${decision.category.toUpperCase()} · v${decision.version}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyPrimary,
                  ),
                ),
              ),
              _buildStatusPill(decision.status),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Text(
            decision.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTokens.navyPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            'Work Item: ${decision.workItem}',
            style: const TextStyle(
              fontSize: 13,
              color: AppTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContextCard(OwnerDecisionItem decision) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.navyPrimary.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(AppTokens.radius8),
        border: Border.all(color: AppTokens.navyPrimary.withValues(alpha: 0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: AppTokens.navyPrimary,
          ),
          const SizedBox(width: AppTokens.space8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Contractor PM Context',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyPrimary,
                  ),
                ),
                const SizedBox(height: AppTokens.space4),
                Text(
                  decision.contractorContext,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTokens.textPrimary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCuratedOptionCard(
    OwnerDecisionItem decision,
    DecisionOption option,
    bool isPending,
  ) {
    final isSelected = _selectedOptionId == option.id;
    final isConfirmedChoice = decision.selectedOptionId == option.id;

    Color borderColor = AppTokens.borderLight;
    if (isSelected) {
      borderColor = AppTokens.constructionOrange;
    }
    if (isConfirmedChoice) {
      borderColor = AppTokens.successGreen;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.space12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        side: BorderSide(
          color: borderColor,
          width: (isSelected || isConfirmedChoice) ? 2 : 1,
        ),
      ),
      color: isSelected
          ? AppTokens.constructionOrange.withValues(alpha: 0.03)
          : AppTokens.surfaceWhite,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        onTap: isPending
            ? () {
                setState(() => _selectedOptionId = option.id);
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Radio / Selection marker + Brand + Recommended Badge
              Row(
                children: [
                  if (isPending)
                    Radio<String>(
                      value: option.id,
                      groupValue: _selectedOptionId,
                      activeColor: AppTokens.constructionOrange,
                      onChanged: (val) {
                        setState(() => _selectedOptionId = val);
                      },
                    )
                  else if (isConfirmedChoice)
                    const Icon(Icons.check_circle, color: AppTokens.successGreen, size: 22)
                  else
                    const SizedBox(width: 8),
                  const SizedBox(width: AppTokens.space4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          option.brand.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          option.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.navyPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (option.isRecommended)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTokens.successGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Recommended',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.successGreen,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.space8),

              // Details description
              Padding(
                padding: const EdgeInsets.only(left: 32),
                child: Text(
                  option.details,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTokens.textPrimary,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space12),

              // Financial Variance Strip & Photo Preview Button
              Padding(
                padding: const EdgeInsets.only(left: 32),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppTokens.space12,
                  runSpacing: AppTokens.space6,
                  children: [
                    // Unit Price & Delta
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Price: ${FinancialUtils.formatLkrMinor(option.unitPriceCents)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.navyPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        _buildCostVarianceChip(option.costVarianceCents),
                      ],
                    ),

                    // Photo preview button
                    if (option.imageUrl != null)
                      TextButton.icon(
                        onPressed: () {
                          ModernPhotoViewerModal.show(
                            context,
                            imagePath: option.imageUrl!,
                            title: option.name,
                            subtitle: '${option.brand} · ${FinancialUtils.formatLkrMinor(option.unitPriceCents)}',
                          );
                        },
                        icon: const Icon(Icons.zoom_in, size: 16, color: AppTokens.navyPrimary),
                        label: const Text(
                          'Preview Photo',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.navyPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCostVarianceChip(int varianceCents) {
    if (varianceCents > 0) {
      return Text(
        '+ ${FinancialUtils.formatLkrMinor(varianceCents)} (Above Allowance)',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTokens.amberDark,
        ),
      );
    } else if (varianceCents < 0) {
      return Text(
        '- ${FinancialUtils.formatLkrMinor(varianceCents.abs())} (Saving)',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTokens.successGreen,
        ),
      );
    } else {
      return const Text(
        'Exact contract allowance (No Variance)',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppTokens.textSecondary,
        ),
      );
    }
  }

  Widget _buildStandardSpecCard(OwnerDecisionItem decision) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        border: Border.all(color: AppTokens.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.engineering_outlined, size: 18, color: AppTokens.navyPrimary),
              SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  'Technical Engineering Specification',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          if (decision.standardSpecDescription != null) ...[
            Text(
              decision.standardSpecDescription!,
              style: const TextStyle(
                fontSize: 13,
                color: AppTokens.textPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppTokens.space12),
          ],
          if (decision.productReference != null) ...[
            Container(
              padding: const EdgeInsets.all(AppTokens.space8),
              decoration: BoxDecoration(
                color: AppTokens.backgroundLight,
                borderRadius: BorderRadius.circular(AppTokens.radius8),
              ),
              child: Row(
                children: [
                  const Text(
                    'Product Reference: ',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  Expanded(
                    child: Text(
                      decision.productReference!,
                      style: const TextStyle(fontSize: 12, color: AppTokens.navyPrimary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space8),
          ],
          if (decision.technicalComplianceNotes != null) ...[
            Row(
              children: [
                const Icon(Icons.verified_outlined, size: 14, color: AppTokens.successGreen),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    decision.technicalComplianceNotes!,
                    style: const TextStyle(fontSize: 12, color: AppTokens.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLinkedFullClaimCard(OwnerDecisionItem decision) {
    final amountCents = decision.linkedClaimAmountCents ?? decision.advanceAmountCents;
    final statusLabel = decision.linkedClaimStatus ?? 'Submitted';
    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.payments_outlined, size: 18, color: AppTokens.navyPrimary),
                    SizedBox(width: AppTokens.space8),
                    Expanded(
                      child: Text(
                        'Material Full Payment',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (amountCents > 0)
                Text(
                  FinancialUtils.formatLkrMinor(amountCents),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyPrimary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Linked Claim Status: $statusLabel · Full 100% material payment is managed in Finance & Claims with receipt upload & Payment History tracking.',
            style: const TextStyle(
              fontSize: 12,
              color: AppTokens.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                context.push(
                  '/project/${widget.projectId}/finance/claim/${decision.linkedClaimId}',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTokens.navyPrimary,
                foregroundColor: AppTokens.surfaceWhite,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radius8),
                ),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: const Text('Review & Pay Full Amount'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvancePaymentSection(OwnerDecisionItem decision) {
    final isVerified = decision.contractorBankVerified;
    final isSent = decision.status.isPaymentSent;

    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        border: Border.all(
          color: isVerified
              ? AppTokens.successGreen
              : (isSent ? AppTokens.amberDark : AppTokens.borderLight),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.payments_outlined, size: 18, color: AppTokens.navyPrimary),
                    SizedBox(width: AppTokens.space8),
                    Expanded(
                      child: Text(
                        'Material Full Payment',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Flexible(
                flex: 0,
                child: Text(
                  FinancialUtils.formatLkrMinor(decision.advanceAmountCents),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),

          if (isVerified) ...[
            Container(
              padding: const EdgeInsets.all(AppTokens.space12),
              decoration: BoxDecoration(
                color: AppTokens.successGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTokens.radius8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppTokens.successGreen, size: 20),
                  const SizedBox(width: AppTokens.space8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Reconciled · Verified by Contractor PM',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.successGreen,
                          ),
                        ),
                        if (decision.contractorReceiptNumber != null)
                          Text(
                            'Receipt Issued: ${decision.contractorReceiptNumber}',
                            style: const TextStyle(fontSize: 12, color: AppTokens.textSecondary),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else if (isSent) ...[
            Container(
              padding: const EdgeInsets.all(AppTokens.space12),
              decoration: BoxDecoration(
                color: AppTokens.amberDark.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTokens.radius8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.schedule, color: AppTokens.amberDark, size: 20),
                  const SizedBox(width: AppTokens.space8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Payment Sent · Awaiting PM Bank Verification',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.amberDark,
                          ),
                        ),
                        if (decision.advanceReferenceNumber != null)
                          Text(
                            'Ref: ${decision.advanceReferenceNumber} · Date: ${decision.advanceDateSent?.toLocal().toString().split(' ')[0]}',
                            style: const TextStyle(fontSize: 12, color: AppTokens.textSecondary),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else if (decision.status.isApproved) ...[
            // Form to record payment sent
            const Text(
              'Record Bank Transfer Reference (Form F13)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTokens.navyPrimary,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            TextField(
              controller: _advanceRefController,
              decoration: InputDecoration(
                labelText: 'Bank Transaction / Ref Number *',
                hintText: 'e.g. TXN-9982101',
                filled: true,
                fillColor: AppTokens.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radius8),
                  borderSide: const BorderSide(color: AppTokens.borderLight),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            TextField(
              controller: _advanceReceiptController,
              decoration: InputDecoration(
                labelText: 'Receipt Document Name (Optional)',
                hintText: 'e.g. Bank_Deposit_Slip.pdf',
                filled: true,
                fillColor: AppTokens.backgroundLight,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radius8),
                  borderSide: const BorderSide(color: AppTokens.borderLight),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _submitAdvancePayment(decision),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTokens.navyPrimary,
                  foregroundColor: AppTokens.surfaceWhite,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radius8),
                  ),
                ),
                icon: const Icon(Icons.upload_file, size: 16),
                label: const Text('Record Full Payment Sent'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResolvedNoteBanner({
    required String title,
    required String note,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTokens.radius8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppTokens.space8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  note,
                  style: const TextStyle(fontSize: 12, color: AppTokens.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegalInvariantBanner() {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.slateNeutral.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTokens.radius8),
        border: Border.all(color: AppTokens.borderLight),
      ),
      child: const Row(
        children: [
          Icon(Icons.gavel_outlined, size: 16, color: AppTokens.navyPrimary),
          SizedBox(width: AppTokens.space8),
          Expanded(
            child: Text(
              'Legal Invariant: Material selections do not silently alter the signed contract baseline. Any baseline modification must pass the formal Scope Variation workflow.',
              style: TextStyle(
                fontSize: 12,
                color: AppTokens.textSecondary,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingActionButtons(
    OwnerDecisionItem decision,
    DecisionActionState actionState,
  ) {
    final isLoading = actionState is DecisionActionLoading;
    final isCurated = decision.decisionType == DecisionType.curatedFinishPackage;

    return Column(
      children: [
        if (actionState is DecisionActionError)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.space12),
            child: Text(
              actionState.error,
              style: const TextStyle(color: AppTokens.dangerRed, fontSize: 12),
            ),
          ),
        Row(
          children: [
            // Secondary Reject button
            Expanded(
              child: OutlinedButton(
                onPressed: isLoading ? null : () => _showRejectDialog(decision),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTokens.dangerRed,
                  side: const BorderSide(color: AppTokens.dangerRed),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radius8),
                  ),
                ),
                child: Text(isCurated ? 'Reject Options' : 'Reject Spec'),
              ),
            ),
            const SizedBox(width: AppTokens.space12),

            // Primary Confirm / Approve button
            Expanded(
              child: ElevatedButton(
                onPressed: isLoading
                    ? null
                    : (isCurated
                        ? (_selectedOptionId != null ? () => _confirmCuratedSelection(decision) : null)
                        : () => _approveStandardSpec(decision)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTokens.constructionOrange,
                  foregroundColor: AppTokens.surfaceWhite,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radius8),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTokens.surfaceWhite,
                        ),
                      )
                    : Text(isCurated ? 'Confirm Selection' : 'Approve Spec'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _confirmCuratedSelection(OwnerDecisionItem decision) async {
    final selectedOpt = decision.options.firstWhere((o) => o.id == _selectedOptionId);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Finish Selection'),
        content: Text(
          'Confirm selection of "${selectedOpt.name}" for ${decision.title} (version ${decision.version})?\n\nPrice: ${FinancialUtils.formatLkrMinor(selectedOpt.unitPriceCents)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTokens.constructionOrange,
              foregroundColor: AppTokens.surfaceWhite,
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      final success = await ref
          .read(workspaceDecisionActionNotifierProvider.notifier)
          .selectOption(
            projectId: widget.projectId,
            decisionId: decision.id,
            version: decision.version,
            optionId: selectedOpt.id,
            notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
          );

      if (success && mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Selected "${selectedOpt.name}" successfully.'),
            backgroundColor: AppTokens.successGreen,
          ),
        );
      }
    }
  }

  Future<void> _approveStandardSpec(OwnerDecisionItem decision) async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await ref
        .read(workspaceDecisionActionNotifierProvider.notifier)
        .decideStandardMaterial(
          projectId: widget.projectId,
          decisionId: decision.id,
          version: decision.version,
          approve: true,
          notes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
        );

    if (success && mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Standard material specification approved.'),
          backgroundColor: AppTokens.successGreen,
        ),
      );
    }
  }

  Future<void> _showRejectDialog(OwnerDecisionItem decision) async {
    final reasonController = TextEditingController();
    final isCurated = decision.decisionType == DecisionType.curatedFinishPackage;

    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isCurated ? 'Reject Finish Options' : 'Reject Specification'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A mandatory reason is required so the Contractor PM can prepare revised options.',
              style: TextStyle(fontSize: 12, color: AppTokens.textSecondary),
            ),
            const SizedBox(height: AppTokens.space12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter reason for rejection...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radius8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = reasonController.text.trim();
              if (text.isNotEmpty) {
                Navigator.pop(ctx, text);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTokens.dangerRed,
              foregroundColor: AppTokens.surfaceWhite,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (reason != null && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      bool success;
      if (isCurated) {
        success = await ref
            .read(workspaceDecisionActionNotifierProvider.notifier)
            .rejectOptions(
              projectId: widget.projectId,
              decisionId: decision.id,
              version: decision.version,
              reason: reason,
            );
      } else {
        success = await ref
            .read(workspaceDecisionActionNotifierProvider.notifier)
            .decideStandardMaterial(
              projectId: widget.projectId,
              decisionId: decision.id,
              version: decision.version,
              approve: false,
              rejectionReason: reason,
            );
      }

      if (success && mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Decision rejected. Feedback sent to Contractor PM.'),
            backgroundColor: AppTokens.dangerRed,
          ),
        );
      }
    }
  }

  Future<void> _submitAdvancePayment(OwnerDecisionItem decision) async {
    final refNum = _advanceRefController.text.trim();
    if (refNum.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a bank transaction reference number.')),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final success = await ref
        .read(workspaceDecisionActionNotifierProvider.notifier)
        .recordMaterialAdvancePaymentSent(
          projectId: widget.projectId,
          decisionId: decision.id,
          version: decision.version,
          amountCents: decision.advanceAmountCents,
          referenceNumber: refNum,
          dateSent: _advanceDateSent,
          receiptName: _advanceReceiptController.text.trim().isNotEmpty
              ? _advanceReceiptController.text.trim()
              : null,
        );

    if (success && mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Full material payment recorded. Awaiting Contractor bank verification.'),
          backgroundColor: AppTokens.successGreen,
        ),
      );
    }
  }

  Widget _buildStatusPill(DecisionStatus status) {
    Color bg;
    Color fg;

    switch (status) {
      case DecisionStatus.pending:
        bg = AppTokens.amberDark.withValues(alpha: 0.12);
        fg = AppTokens.amberDark;
        break;
      case DecisionStatus.approved:
        bg = AppTokens.successGreen.withValues(alpha: 0.12);
        fg = AppTokens.successGreen;
        break;
      case DecisionStatus.rejected:
        bg = AppTokens.dangerRed.withValues(alpha: 0.12);
        fg = AppTokens.dangerRed;
        break;
      case DecisionStatus.paymentSent:
        bg = AppTokens.infoBlue.withValues(alpha: 0.12);
        fg = AppTokens.infoBlue;
        break;
      case DecisionStatus.paidAcknowledged:
        bg = AppTokens.successGreen.withValues(alpha: 0.15);
        fg = AppTokens.successGreen;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.space8, vertical: AppTokens.space4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.radius8),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: fg,
        ),
      ),
    );
  }
}
