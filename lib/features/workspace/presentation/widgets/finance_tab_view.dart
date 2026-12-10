import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../domain/models/active_project_models.dart';
import '../../domain/models/external_payment_record.dart';
import '../../domain/models/project_claim.dart';
import '../../domain/utils/financial_utils.dart';
import '../providers/workspace_providers.dart';
import 'payment_receipt_viewer.dart';
import 'workspace_error_view.dart';
import 'workspace_loading_view.dart';

/// OWN-SCR-023: Workspace Tab 3 — Finance & Claims.
/// Provides Owner-facing Executive Financial Control Hero Card, 3-Category Cost
/// Classification Architecture (Base Scope vs Extra Deviations), Claims Queue
/// with status filtering, and External Payment History Ledger.
class FinanceTabView extends ConsumerStatefulWidget {
  final String projectId;

  const FinanceTabView({super.key, required this.projectId});

  @override
  ConsumerState<FinanceTabView> createState() => _FinanceTabViewState();
}

class _FinanceTabViewState extends ConsumerState<FinanceTabView> {
  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(
      workspaceFinanceSummaryProvider(widget.projectId),
    );
    final claimsAsync = ref.watch(workspaceClaimsProvider(widget.projectId));
    final paymentsAsync = ref.watch(
      workspacePaymentHistoryProvider(widget.projectId),
    );
    final milestonesAsync = ref.watch(
      workspaceMilestonesProvider(widget.projectId),
    );
    final selectedFilter = ref.watch(workspaceClaimFilterProvider);

    return summaryAsync.when(
      loading: () =>
          const WorkspaceLoadingView(message: 'Loading financial ledger...'),
      error: (err, stack) => WorkspaceErrorView(
        message: 'Failed to load financial summary: $err',
        onRetry: () {
          ref.invalidate(workspaceFinanceSummaryProvider(widget.projectId));
          ref.invalidate(workspaceClaimsProvider(widget.projectId));
          ref.invalidate(workspacePaymentHistoryProvider(widget.projectId));
        },
      ),
      data: (summary) {
        return claimsAsync.when(
          loading: () => const WorkspaceLoadingView(
            message: 'Loading milestone claims...',
          ),
          error: (err, stack) => WorkspaceErrorView(
            message: 'Failed to load claims: $err',
            onRetry: () =>
                ref.invalidate(workspaceClaimsProvider(widget.projectId)),
          ),
          data: (claims) {
            final payments = paymentsAsync.asData?.value ?? [];
            final milestones = milestonesAsync.asData?.value ?? const <ActiveMilestoneModel>[];

            // 3-Category Cost Classification Aggregations
            final totalPlannedBaseCents = claims.fold<int>(
              0,
              (sum, c) => sum + c.plannedAmountCents,
            );
            final totalVariationExtraCents = claims.fold<int>(
              0,
              (sum, c) => sum + c.variationAmountCents,
            );
            final totalUnforeseenExtraCents = claims.fold<int>(
              0,
              (sum, c) => sum + c.unforeseenAmountCents,
            );
            final totalExtraCostsCents =
                totalVariationExtraCents + totalUnforeseenExtraCents;

            // Filtered claims stream
            final filteredClaims = claims.where((c) {
              switch (selectedFilter) {
                case ClaimFilterOption.paid:
                  return c.status == ClaimStatus.paidAcknowledged;
                case ClaimFilterOption.inTransit:
                  return c.status == ClaimStatus.paidSent;
                case ClaimFilterOption.pending:
                  return c.status == ClaimStatus.submitted ||
                      c.status == ClaimStatus.clarificationRequested;
                case ClaimFilterOption.all:
                  return true;
              }
            }).toList();

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(
                  workspaceFinanceSummaryProvider(widget.projectId),
                );
                ref.invalidate(workspaceClaimsProvider(widget.projectId));
                ref.invalidate(
                  workspacePaymentHistoryProvider(widget.projectId),
                );
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                padding: const EdgeInsets.all(AppTokens.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Section Title
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Financial Health & Claims',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppTokens.space8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${claims.length} Milestone Claims',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.space12),

                    // 1. Executive Financial Control Hero Card
                    _buildExecutiveHeroCard(summary),
                    const SizedBox(height: AppTokens.space16),

                    // 2. Dual-Track Cost Architecture (Planned Scope vs Extra Cost Breakdown)
                    _buildCostArchitectureCard(
                      totalPlannedBaseCents: totalPlannedBaseCents,
                      totalVariationExtraCents: totalVariationExtraCents,
                      totalUnforeseenExtraCents: totalUnforeseenExtraCents,
                      totalExtraCostsCents: totalExtraCostsCents,
                    ),
                    const SizedBox(height: AppTokens.space16),

                    // 2b. Milestone-Wise Budget, Salary, Material & Separate Extra Tracking
                    if (milestones.isNotEmpty) ...[
                      _buildMilestoneCostSection(milestones, claims),
                      const SizedBox(height: AppTokens.space16),
                    ],

                    // 3. Milestone Claims History Header & Filters
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Payment Claims History',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppTokens.space8),
                        Text(
                          '${filteredClaims.length} records',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.space8),

                    // Filter chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const ClampingScrollPhysics(),
                      child: Row(
                        children: [
                          _buildFilterChip(
                            'All',
                            ClaimFilterOption.all,
                            selectedFilter,
                          ),
                          _buildFilterChip(
                            'Paid',
                            ClaimFilterOption.paid,
                            selectedFilter,
                          ),
                          _buildFilterChip(
                            'In Transit',
                            ClaimFilterOption.inTransit,
                            selectedFilter,
                          ),
                          _buildFilterChip(
                            'Pending',
                            ClaimFilterOption.pending,
                            selectedFilter,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.space12),

                    // Milestone Claims List
                    if (filteredClaims.isEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(AppTokens.space24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: const Center(
                          child: Text(
                            'No milestone claims under this filter.',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      ),
                    ] else ...[
                      ...filteredClaims.map(
                        (claim) => _buildClaimCard(context, claim),
                      ),
                    ],

                    const SizedBox(height: AppTokens.space24),

                    // 4. Payment History Ledger Section
                    if (payments.isNotEmpty) ...[
                      _buildPaymentHistorySection(payments),
                      const SizedBox(height: AppTokens.space24),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMilestoneCostSection(
    List<ActiveMilestoneModel> milestones,
    List<ProjectClaim> claims,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'Milestone Budget & Extra Cost Tracking',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                  letterSpacing: -0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Planned salary & materials stay inside Milestone Base Plan. Extra salary, extra materials, variations & unforeseen costs are tracked separately once Owner-accepted.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        ...milestones.map((ms) {
          final fb = ms.financeBreakdown;
          final msClaims = claims.where((c) => c.milestoneId == ms.id).toList();
          final acceptedClaims = msClaims
              .where(
                (c) =>
                    c.status == ClaimStatus.approved ||
                    c.status == ClaimStatus.paidSent ||
                    c.status == ClaimStatus.paidAcknowledged,
              )
              .toList();
          final pendingClaims = msClaims.where((c) => c.status.isPending).toList();

          final int plannedBase =
              (fb != null && fb.plannedBaseMinorUnits > 0)
                  ? fb.plannedBaseMinorUnits
                  : ms.targetAmountMinorUnits;
          final int baseSalary = fb != null
              ? fb.baseSalaryMinorUnits
              : acceptedClaims
                    .where((c) => c.claimType.toLowerCase() == 'labourdraw')
                    .fold<int>(0, (s, c) => s + c.plannedAmountCents);
          final int baseMaterial = fb != null
              ? fb.baseMaterialMinorUnits
              : acceptedClaims
                    .where((c) => c.claimType.toLowerCase() == 'materialadvance')
                    .fold<int>(0, (s, c) => s + c.plannedAmountCents);

          final int extraSalary = fb != null
              ? fb.extraSalaryMinorUnits
              : acceptedClaims
                    .where((c) => c.claimType.toLowerCase() == 'labourdraw')
                    .fold<int>(0, (s, c) => s + c.extraAmountCents);
          final int extraMaterial = fb != null
              ? fb.extraMaterialMinorUnits
              : acceptedClaims
                    .where((c) => c.claimType.toLowerCase() == 'materialadvance')
                    .fold<int>(0, (s, c) => s + c.extraAmountCents);
          final int extraVariation = fb != null
              ? fb.extraVariationMinorUnits
              : acceptedClaims
                    .where(
                      (c) =>
                          c.claimType.toLowerCase() != 'labourdraw' &&
                          c.claimType.toLowerCase() != 'materialadvance',
                    )
                    .fold<int>(0, (s, c) => s + c.variationAmountCents);
          final int extraUnforeseen = fb != null
              ? fb.extraUnforeseenMinorUnits
              : acceptedClaims
                    .where(
                      (c) =>
                          c.claimType.toLowerCase() != 'labourdraw' &&
                          c.claimType.toLowerCase() != 'materialadvance',
                    )
                    .fold<int>(0, (s, c) => s + c.unforeseenAmountCents);

          final int totalExtras = fb != null
              ? fb.totalExtraMinorUnits
              : extraVariation + extraUnforeseen + extraSalary + extraMaterial;
          final int acceptedTotal = fb != null
              ? fb.acceptedClaimsTotalMinorUnits
              : acceptedClaims.fold<int>(0, (s, c) => s + c.claimAmountCents);
          final int pendingExtras = fb != null
              ? fb.pendingExtraMinorUnits
              : pendingClaims.fold<int>(0, (s, c) => s + c.extraAmountCents);

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder, width: 1.1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.start,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ms.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Accepted & Paid Claims: ${FinancialUtils.formatLkr(acceptedTotal)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF047857),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Text(
                        'Base Plan: ${FinancialUtils.formatLkr(plannedBase)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Included Inside Milestone Base Plan',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Salary / Labour (Plan)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                Text(
                                  FinancialUtils.formatLkr(baseSalary),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Materials (Plan)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                Text(
                                  FinancialUtils.formatLkr(baseMaterial),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: totalExtras > 0
                        ? const Color(0xFFFFFBEB)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: totalExtras > 0
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Separate Extra Costs (Owner-Accepted)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ),
                          Text(
                            '+ ${FinancialUtils.formatLkr(totalExtras)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFD97706),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Variations: ${FinancialUtils.formatLkr(extraVariation)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF78350F),
                            ),
                          ),
                          Text(
                            'Unexpected: ${FinancialUtils.formatLkr(extraUnforeseen)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6B21A8),
                            ),
                          ),
                          if (extraSalary > 0)
                            Text(
                              'Extra Salary: ${FinancialUtils.formatLkr(extraSalary)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          if (extraMaterial > 0)
                            Text(
                              'Extra Material: ${FinancialUtils.formatLkr(extraMaterial)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFB45309),
                              ),
                            ),
                        ],
                      ),
                      if (pendingExtras > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Pending Owner approval: + ${FinancialUtils.formatLkr(pendingExtras)}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildFilterChip(
    String label,
    ClaimFilterOption option,
    ClaimFilterOption selectedOption,
  ) {
    final isSelected = option == selectedOption;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        selectedColor: AppColors.primary,
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.cardBorder,
        ),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppColors.navy,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12,
        ),
        onSelected: (selected) {
          if (selected) {
            ref.read(workspaceClaimFilterProvider.notifier).setFilter(option);
          }
        },
      ),
    );
  }

  Widget _buildExecutiveHeroCard(dynamic summary) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Text(
                'TOTAL AUTHORIZED BUDGET',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Baseline: ${FinancialUtils.formatLkr(summary.baselineContractCents)}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            FinancialUtils.formatLkr(summary.totalAuthorizedBudgetCents),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),

          // Paid vs Remaining Split
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: Color(0xFF4ADE80),
                          size: 14,
                        ),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Paid to Contractor',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      FinancialUtils.formatLkr(summary.verifiedPaidTotalCents),
                      style: const TextStyle(
                        color: Color(0xFF4ADE80),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(height: 36, width: 1, color: Colors.white24),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.hourglass_bottom_rounded,
                          color: Color(0xFFFBBF24),
                          size: 14,
                        ),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Remaining Balance',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      FinancialUtils.formatLkr(summary.remainingBalanceCents),
                      style: const TextStyle(
                        color: Color(0xFFFBBF24),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Linear Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: summary.disbursementPercent / 100,
              minHeight: 8,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                '${summary.disbursementPercent.toStringAsFixed(1)}% Disbursed across Milestones',
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (summary.paymentSentPendingCents > 0)
                Text(
                  '${FinancialUtils.formatLkr(summary.paymentSentPendingCents)} in Transit',
                  style: const TextStyle(
                    color: Color(0xFFFDE68A),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCostArchitectureCard({
    required int totalPlannedBaseCents,
    required int totalVariationExtraCents,
    required int totalUnforeseenExtraCents,
    required int totalExtraCostsCents,
  }) {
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
                  'Cost Classification Architecture',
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
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 12,
                      color: Color(0xFF166534),
                    ),
                    SizedBox(width: 4),
                    Text(
                      '3-Category Audit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF166534),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Every milestone claim is tracked separately between Planned Contract Base and Extra Cost Deviations.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          // Category 1: Planned Contract Base Cost
          _buildCostCategoryCard(
            icon: Icons.assignment_outlined,
            iconBg: const Color(0xFFEFF6FF),
            iconColor: const Color(0xFF2563EB),
            cardBg: const Color(0xFFF8FAFC),
            borderColor: AppColors.cardBorder,
            titleColor: AppColors.navy,
            subtitleColor: AppColors.textSecondary,
            amountColor: const Color(0xFF1E40AF),
            title: 'Planned Base Scope Cost',
            subtitle: 'Original scheduled contract milestone allocations',
            amountText: FinancialUtils.formatLkr(totalPlannedBaseCents),
          ),
          const SizedBox(height: 10),

          // Category 2: Approved Scope Variations
          _buildCostCategoryCard(
            icon: Icons.edit_note_rounded,
            iconBg: const Color(0xFFFEF3C7),
            iconColor: const Color(0xFFD97706),
            cardBg: const Color(0xFFFFFBEB),
            borderColor: const Color(0xFFFDE68A),
            titleColor: const Color(0xFF92400E),
            subtitleColor: const Color(0xFFB45309),
            amountColor: const Color(0xFFD97706),
            title: 'Approved Scope Variations',
            subtitle: 'Owner-requested architectural & finish additions',
            amountText:
                '+ ${FinancialUtils.formatLkr(totalVariationExtraCents)}',
          ),
          const SizedBox(height: 10),

          // Category 3: Unforeseen Site Contingency Extra Costs
          _buildCostCategoryCard(
            icon: Icons.warning_amber_rounded,
            iconBg: const Color(0xFFF3E8FF),
            iconColor: const Color(0xFF9333EA),
            cardBg: const Color(0xFFFAF5FF),
            borderColor: const Color(0xFFE9D5FF),
            titleColor: const Color(0xFF6B21A8),
            subtitleColor: const Color(0xFF7E22CE),
            amountColor: const Color(0xFF9333EA),
            title: 'Unforeseen / Site Extra Costs',
            subtitle: 'Bedrock, heavy rainfall dewatering & soil stabilizing',
            amountText:
                '+ ${FinancialUtils.formatLkr(totalUnforeseenExtraCents)}',
          ),
          const SizedBox(height: 14),

          // Net Extra Cost Summary Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total Cumulative Extra Costs Tracked:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  FinancialUtils.formatLkr(totalExtraCostsCents),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCostCategoryCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required Color cardBg,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required Color amountColor,
    required String title,
    required String subtitle,
    required String amountText,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: subtitleColor),
                ),
                const SizedBox(height: 6),
                Text(
                  amountText,
                  style: TextStyle(
                    fontSize: 15,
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

  Widget _buildClaimCard(BuildContext context, ProjectClaim claim) {
    final hasExtra = claim.extraAmountCents > 0;

    Color statusBgColor;
    Color statusTextColor;
    switch (claim.status) {
      case ClaimStatus.submitted:
        statusBgColor = const Color(0xFFEFF6FF);
        statusTextColor = const Color(0xFF1D4ED8);
        break;
      case ClaimStatus.approved:
        statusBgColor = const Color(0xFFDCFCE7);
        statusTextColor = const Color(0xFF166534);
        break;
      case ClaimStatus.rejected:
      case ClaimStatus.disputed:
        statusBgColor = const Color(0xFFFEE2E2);
        statusTextColor = const Color(0xFFDC2626);
        break;
      case ClaimStatus.paidSent:
        statusBgColor = const Color(0xFFFEF3C7);
        statusTextColor = const Color(0xFFD97706);
        break;
      case ClaimStatus.paidAcknowledged:
        statusBgColor = const Color(0xFFDCFCE7);
        statusTextColor = const Color(0xFF166534);
        break;
      case ClaimStatus.clarificationRequested:
        statusBgColor = const Color(0xFFF3E8FF);
        statusTextColor = const Color(0xFF7E22CE);
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          context.push(
            '/project/${widget.projectId}/finance/claim/${claim.id}',
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (claim.claimType.toLowerCase() == 'materialadvance' ||
                            claim.claimType.toLowerCase() == 'labourdraw' ||
                            claim.claimType.toLowerCase() == 'laboursalary' ||
                            (claim.variationAmountCents > 0 &&
                                claim.plannedAmountCents == 0))
                          Container(
                            margin: const EdgeInsets.only(top: 5),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: claim.claimType.toLowerCase() ==
                                      'materialadvance'
                                  ? const Color(0xFFFFF7ED)
                                  : (claim.claimType.toLowerCase() ==
                                              'labourdraw' ||
                                          claim.claimType.toLowerCase() ==
                                              'laboursalary')
                                      ? const Color(0xFFEFF6FF)
                                      : const Color(0xFFF3E8FF),
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: claim.claimType.toLowerCase() ==
                                        'materialadvance'
                                    ? const Color(0xFFFED7AA)
                                    : (claim.claimType.toLowerCase() ==
                                                'labourdraw' ||
                                            claim.claimType.toLowerCase() ==
                                                'laboursalary')
                                        ? const Color(0xFFBFDBFE)
                                        : const Color(0xFFE9D5FF),
                              ),
                            ),
                            child: Text(
                              claim.claimType.toLowerCase() == 'materialadvance'
                                  ? 'Material Full Payment'
                                  : (claim.claimType.toLowerCase() ==
                                              'labourdraw' ||
                                          claim.claimType.toLowerCase() ==
                                              'laboursalary')
                                      ? 'Milestone Salary Claim'
                                      : 'Variation Extra Claim',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: claim.claimType.toLowerCase() ==
                                        'materialadvance'
                                    ? const Color(0xFFC2410C)
                                    : (claim.claimType.toLowerCase() ==
                                                'labourdraw' ||
                                            claim.claimType.toLowerCase() ==
                                                'laboursalary')
                                        ? const Color(0xFF1D4ED8)
                                        : const Color(0xFF7C3AED),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusBgColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      claim.status.displayName.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: statusTextColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    FinancialUtils.formatLkr(claim.claimAmountCents),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (hasExtra)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '+ ${FinancialUtils.formatLkr(claim.extraAmountCents)} Extra',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 12,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Submitted ${_formatShortDate(claim.submittedAt)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentHistorySection(List<ExternalPaymentRecord> payments) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Recent External Remittances',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${payments.length} records',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...payments.map((payment) {
          final hasReceipt = hasPaymentReceiptAttachment(payment);
          final refLabel = payment.referenceNumber.isNotEmpty
              ? payment.referenceNumber
              : (payment.receiptDocumentName ?? 'Uploaded Receipt');
          final displayTitle = payment.claimTitle
              .replaceAll('Material Advance', 'Material Full Payment');
          final bankMethodLabel = (payment.bankName != null &&
                  payment.bankName!.isNotEmpty &&
                  payment.bankName != payment.paymentMethod)
              ? '${payment.bankName} · ${payment.paymentMethod}'
              : payment.paymentMethod;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x05000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: payment.claimId.isEmpty
                  ? null
                  : () => context.push(
                        '/project/${widget.projectId}/finance/claim/${payment.claimId}',
                      ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: payment.contractorAcknowledged
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        payment.contractorAcknowledged
                            ? Icons.check_circle_outline
                            : Icons.hourglass_top_rounded,
                        size: 20,
                        color: payment.contractorAcknowledged
                            ? const Color(0xFF166534)
                            : const Color(0xFFB45309),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  refLabel,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              Text(
                                _formatShortDate(payment.dateSent),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            FinancialUtils.formatLkr(payment.amountSentCents),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            displayTitle,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            bankMethodLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: payment.contractorAcknowledged
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFFFFBEB),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  payment.contractorAcknowledged
                                      ? 'Reconciled'
                                      : 'Awaiting PM Verification',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: payment.contractorAcknowledged
                                        ? const Color(0xFF166534)
                                        : const Color(0xFFB45309),
                                  ),
                                ),
                              ),
                              if (payment.officialReceiptNumber != null &&
                                  payment.officialReceiptNumber!.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Receipt #${payment.officialReceiptNumber}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ),
                              if (hasReceipt)
                                InkWell(
                                  onTap: () =>
                                      openPaymentReceiptViewer(context, ref, payment),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF7ED),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: const Color(0xFFFED7AA),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isPdfPaymentReceipt(payment)
                                              ? Icons.picture_as_pdf_rounded
                                              : Icons.receipt_long_rounded,
                                          size: 13,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 4),
                                        const Text(
                                          'View Receipt',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  String _formatShortDate(DateTime date) {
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
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
