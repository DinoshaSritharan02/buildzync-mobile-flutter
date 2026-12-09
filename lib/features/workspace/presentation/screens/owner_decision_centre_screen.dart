import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../domain/models/owner_decision_item.dart';
import '../providers/workspace_providers.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';
import 'access_denied_screen.dart';

/// Screen implementing OWN-SCR-026: Owner Decision Centre (Finishes & Materials).
/// Displays categorized decision items, status filter chips, urgency countdowns,
/// and navigates to [FinishDecisionDetailScreen].
class OwnerDecisionCentreScreen extends ConsumerWidget {
  final String projectId;

  const OwnerDecisionCentreScreen({
    super.key,
    required this.projectId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeFilter = ref.watch(workspaceDecisionFilterProvider);
    final decisionsAsync = ref.watch(workspaceFilteredDecisionsProvider(projectId));
    final allDecisionsAsync = ref.watch(workspaceDecisionsProvider(projectId));

    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: const BzAppBar(
        title: 'Decision Centre',
        showBackButton: true,
      ),
      body: decisionsAsync.when(
        loading: () => const WorkspaceLoadingView(
          message: 'Loading material & finish decisions...',
        ),
        error: (err, stack) {
          if (err is ForbiddenException || err.toString().contains('Access denied')) {
            return AccessDeniedScreen(
              attemptedRoute: '/project/$projectId/actions/decisions',
              denialReason: 'Access denied. You do not have permission to view this project or action.',
              currentProjectId: projectId,
            );
          }
          return WorkspaceErrorView(
            title: 'Unable to Load Decisions',
            message: err,
            onRetry: () => ref.invalidate(workspaceDecisionsProvider(projectId)),
          );
        },
        data: (decisions) {
          final allDecisions = allDecisionsAsync.asData?.value ?? [];
          final pendingCount = allDecisions.where((d) => d.status.isPending).length;
          final approvedCount = allDecisions.where((d) => d.status.isApproved).length;

          return RefreshIndicator(
            color: AppTokens.constructionOrange,
            onRefresh: () async {
              ref.invalidate(workspaceDecisionsProvider(projectId));
            },
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.space16),
              children: [
                // 1. KPI Summary Cards
                _buildSummaryKpiRow(
                  pendingCount: pendingCount,
                  approvedCount: approvedCount,
                  totalCount: allDecisions.length,
                ),
                const SizedBox(height: AppTokens.space16),

                // 2. Filter Chips Row
                _buildFilterChipsRow(ref, activeFilter),
                const SizedBox(height: AppTokens.space16),

                // 3. Decisions List or Empty State
                if (decisions.isEmpty)
                  _buildEmptyState(activeFilter)
                else
                  ...decisions.map(
                    (decision) => _buildDecisionCard(context, decision),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryKpiRow({
    required int pendingCount,
    required int approvedCount,
    required int totalCount,
  }) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppTokens.space12),
            decoration: BoxDecoration(
              color: AppTokens.surfaceWhite,
              borderRadius: BorderRadius.circular(AppTokens.radius12),
              border: Border.all(
                color: pendingCount > 0 ? AppTokens.amberDark : AppTokens.borderLight,
                width: pendingCount > 0 ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.pending_actions,
                      size: 16,
                      color: pendingCount > 0 ? AppTokens.amberDark : AppTokens.textSecondary,
                    ),
                    const SizedBox(width: AppTokens.space4),
                    const Text(
                      'Action Needed',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space4),
                Text(
                  '$pendingCount Pending',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: pendingCount > 0 ? AppTokens.amberDark : AppTokens.navyPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppTokens.space12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppTokens.space12),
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
                    Icon(Icons.check_circle_outline, size: 16, color: AppTokens.successGreen),
                    SizedBox(width: AppTokens.space4),
                    Text(
                      'Approved',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space4),
                Text(
                  '$approvedCount / $totalCount Done',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChipsRow(WidgetRef ref, DecisionFilterOption activeFilter) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: DecisionFilterOption.values.map((option) {
          final isSelected = option == activeFilter;
          return Padding(
            padding: const EdgeInsets.only(right: AppTokens.space8),
            child: FilterChip(
              selected: isSelected,
              label: Text(option.label),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? AppTokens.surfaceWhite : AppTokens.navyPrimary,
              ),
              selectedColor: AppTokens.navyPrimary,
              backgroundColor: AppTokens.surfaceWhite,
              side: BorderSide(
                color: isSelected ? AppTokens.navyPrimary : AppTokens.borderLight,
              ),
              onSelected: (_) {
                ref.read(workspaceDecisionFilterProvider.notifier).setFilter(option);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDecisionCard(BuildContext context, OwnerDecisionItem decision) {
    final isCurated = decision.decisionType == DecisionType.curatedFinishPackage;
    final now = DateTime.now();
    final isOverdue = decision.isOverdue(now);
    final daysUntilDue = decision.dueDate.difference(now).inDays;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.space12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        side: BorderSide(
          color: decision.status.isPending && isOverdue
              ? AppTokens.dangerRed
              : AppTokens.borderLight,
        ),
      ),
      color: AppTokens.surfaceWhite,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        onTap: () {
          context.push('/project/$projectId/actions/decisions/${decision.id}');
        },
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Category & Status Header (Wrap prevents overflow on 360dp / TA / SI)
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8,
                      vertical: AppTokens.space4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTokens.navyPrimary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppTokens.radius8),
                    ),
                    child: Text(
                      decision.category.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.navyPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8,
                      vertical: AppTokens.space4,
                    ),
                    decoration: BoxDecoration(
                      color: isCurated
                          ? AppTokens.infoBlue.withValues(alpha: 0.08)
                          : AppTokens.slateNeutral.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTokens.radius8),
                    ),
                    child: Text(
                      isCurated ? 'Curated Finish' : 'Standard Spec',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isCurated ? AppTokens.infoBlue : AppTokens.textSecondary,
                      ),
                    ),
                  ),
                  _buildStatusPill(decision.status),
                ],
              ),
              const SizedBox(height: AppTokens.space12),

              // Title & Work Item
              Text(
                decision.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.navyPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.space4),
              Text(
                'Work Item: ${decision.workItem}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.space12),

              // Additional Details strip
              Container(
                padding: const EdgeInsets.all(AppTokens.space8),
                decoration: BoxDecoration(
                  color: AppTokens.backgroundLight,
                  borderRadius: BorderRadius.circular(AppTokens.radius8),
                ),
                child: Row(
                  children: [
                    Icon(
                      isCurated ? Icons.style_outlined : Icons.description_outlined,
                      size: 16,
                      color: AppTokens.navyPrimary,
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Expanded(
                      child: Text(
                        isCurated
                            ? '${decision.options.length} curated contractor options (v${decision.version})'
                            : 'Standard specification sign-off (v${decision.version})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.navyPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (decision.requiresAdvancePayment ||
                        (decision.linkedClaimId != null &&
                            decision.linkedClaimId!.isNotEmpty))
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTokens.amberDark.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Full Payment Required',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.amberDark,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space12),

              // Due Date / Footer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 14,
                          color: isOverdue ? AppTokens.dangerRed : AppTokens.textSecondary,
                        ),
                        const SizedBox(width: AppTokens.space4),
                        Expanded(
                          child: Text(
                            isOverdue
                                ? 'Overdue ($daysUntilDue days)'
                                : (decision.status.isPending
                                    ? 'Due in $daysUntilDue days'
                                    : 'Resolved'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                              color: isOverdue ? AppTokens.dangerRed : AppTokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  const Flexible(
                    flex: 0,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Review Details',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.constructionOrange,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: AppTokens.constructionOrange,
                        ),
                      ],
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

  Widget _buildEmptyState(DecisionFilterOption filter) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.palette_outlined,
            size: 56,
            color: AppTokens.navyPrimary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: AppTokens.space16),
          Text(
            filter == DecisionFilterOption.all
                ? 'No Decisions Published'
                : 'No ${filter.label} Decisions',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTokens.navyPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          const Text(
            'Contractor PM will curate finish packages and material specifications for your review as project stages advance.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTokens.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
