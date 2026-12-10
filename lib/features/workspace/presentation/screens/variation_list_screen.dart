import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../domain/models/project_variation.dart';
import '../../domain/utils/financial_utils.dart';
import '../providers/workspace_providers.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';

/// OWN-SCR-028: Scope Variations & Change Requests List Screen.
/// Displays Owner-visible variation requests, PM cost/schedule impact assessments,
/// status filter chips, and provides Form F14 modal for initiating formal scope changes.
class VariationListScreen extends ConsumerStatefulWidget {
  final String projectId;

  const VariationListScreen({
    super.key,
    required this.projectId,
  });

  @override
  ConsumerState<VariationListScreen> createState() => _VariationListScreenState();
}

class _VariationListScreenState extends ConsumerState<VariationListScreen> {
  void _openNewVariationModal(BuildContext context) {
    final titleController = TextEditingController();
    final workItemController = TextEditingController();
    final descController = TextEditingController();
    final reasonController = TextEditingController();
    final costEstimateController = TextEditingController();
    final daysEstimateController = TextEditingController();
    String? validationError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalContext, setModalState) {
          return Padding(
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Submit Change Request',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTokens.navyDark,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close, color: AppColors.textMuted),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Propose a formal scope modification (Form F14). Submission does not alter contract cost or schedule baseline until Contractor assessment and formal Owner approval.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (validationError != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, size: 16, color: AppColors.error),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              validationError!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  TextField(
                    controller: workItemController,
                    decoration: InputDecoration(
                      labelText: 'Affected Work Item / Trade *',
                      hintText: 'e.g. Electrical / Flooring / Structural',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'Scope Change Title *',
                      hintText: 'e.g. Master Bedroom Italian Porcelain Tile Upgrade',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Proposed Change Description *',
                      hintText: 'Detail the modification, dimensions, material specs...',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Reason for Request *',
                      hintText: 'e.g. Owner preference / Site condition / Ergonomics',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.cardBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: costEstimateController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Est. Cost (LKR, optional)',
                            hintText: '50000',
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppColors.cardBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppColors.cardBorder),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: daysEstimateController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Est. Days (optional)',
                            hintText: '3',
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppColors.cardBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppColors.cardBorder),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  BuildZyncButton(
                    onPressed: () async {
                      final workItem = workItemController.text.trim();
                      final title = titleController.text.trim();
                      final desc = descController.text.trim();
                      final reason = reasonController.text.trim();

                      if (workItem.isEmpty || title.isEmpty || desc.isEmpty || reason.isEmpty) {
                        setModalState(() {
                          validationError = 'Please fill all mandatory fields marked with (*).';
                        });
                        return;
                      }

                      int? costCents;
                      if (costEstimateController.text.trim().isNotEmpty) {
                        try {
                          costCents = FinancialUtils.decimalStringToMinorUnits(
                            costEstimateController.text.trim(),
                          );
                        } catch (_) {
                          setModalState(() {
                            validationError = 'Please enter a valid numeric cost amount.';
                          });
                          return;
                        }
                      }

                      int? days;
                      if (daysEstimateController.text.trim().isNotEmpty) {
                        days = int.tryParse(daysEstimateController.text.trim());
                      }

                      final messenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(ctx);

                      final success = await ref
                          .read(workspaceVariationActionNotifierProvider.notifier)
                          .submitScopeChangeRequest(
                            projectId: widget.projectId,
                            title: title,
                            workItem: workItem,
                            description: desc,
                            reason: reason,
                            estimatedCostCents: costCents,
                            estimatedDays: days,
                          );

                      if (mounted && success) {
                        navigator.pop();
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Variation proposed. Awaiting Contractor cost/schedule assessment.',
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                    text: 'Submit Proposal for Assessment',
                    icon: Icons.send,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final variationsAsync = ref.watch(workspaceFilteredVariationsProvider(widget.projectId));
    final activeFilter = ref.watch(workspaceVariationFilterProvider);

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
          'Scope Variations',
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
        child: RefreshIndicator(
          color: AppColors.navy,
          onRefresh: () async {
            ref.invalidate(workspaceVariationsProvider(widget.projectId));
            ref.invalidate(workspaceFilteredVariationsProvider(widget.projectId));
            await ref.read(workspaceFilteredVariationsProvider(widget.projectId).future);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            padding: const EdgeInsets.all(AppTokens.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Flexible(
                            child: Text(
                              'Change Requests',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTokens.navyDark,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.space8),
                          variationsAsync.when(
                            data: (items) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTokens.navyPrimary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${items.length}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTokens.navyPrimary,
                                ),
                              ),
                            ),
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Flexible(
                      flex: 0,
                      child: InkWell(
                        onTap: () => _openNewVariationModal(context),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add, size: 16, color: Colors.white),
                              SizedBox(width: 4),
                              Text(
                                'New Request',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space12),

                // Status Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildFilterChip('All', VariationFilterOption.all, activeFilter),
                      const SizedBox(width: 6),
                      _buildFilterChip(
                        'Pending Decision',
                        VariationFilterOption.pendingDecision,
                        activeFilter,
                      ),
                      const SizedBox(width: 6),
                      _buildFilterChip(
                        'In Review',
                        VariationFilterOption.inReview,
                        activeFilter,
                      ),
                      const SizedBox(width: 6),
                      _buildFilterChip(
                        'Approved',
                        VariationFilterOption.approved,
                        activeFilter,
                      ),
                      const SizedBox(width: 6),
                      _buildFilterChip(
                        'Rejected',
                        VariationFilterOption.rejected,
                        activeFilter,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.space16),

                // Content
                variationsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: WorkspaceLoadingView(
                      message: 'Loading scope variations...',
                    ),
                  ),
                  error: (error, _) => WorkspaceErrorView(
                    message: 'Failed to load variations: $error',
                    onRetry: () {
                      ref.invalidate(workspaceVariationsProvider(widget.projectId));
                    },
                  ),
                  data: (variations) {
                    if (variations.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.edit_document,
                                size: 40,
                                color: AppColors.textMuted.withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'No variations match the selected filter.',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: variations
                          .map((v) => _buildVariationCard(context, v))
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    VariationFilterOption option,
    VariationFilterOption currentFilter,
  ) {
    final isSelected = option == currentFilter;
    return InkWell(
      onTap: () {
        ref.read(workspaceVariationFilterProvider.notifier).setFilter(option);
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.navy : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.navy : AppColors.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildVariationCard(BuildContext context, ProjectVariation v) {
    Color badgeBg;
    Color badgeText;
    String statusTitle;

    switch (v.status) {
      case VariationStatus.approved:
      case VariationStatus.implementing:
      case VariationStatus.completed:
        badgeBg = const Color(0xFFDCFCE7);
        badgeText = const Color(0xFF166534);
        statusTitle = 'Approved Baseline';
        break;
      case VariationStatus.assessed:
        badgeBg = const Color(0xFFFFFBEB);
        badgeText = const Color(0xFF92400E);
        statusTitle = 'Assessed (Pending Decision)';
        break;
      case VariationStatus.rejected:
        badgeBg = const Color(0xFFFEE2E2);
        badgeText = const Color(0xFF991B1B);
        statusTitle = 'Rejected';
        break;
      case VariationStatus.withdrawn:
        badgeBg = const Color(0xFFF1F5F9);
        badgeText = const Color(0xFF64748B);
        statusTitle = 'Withdrawn';
        break;
      case VariationStatus.clarificationRequested:
        badgeBg = const Color(0xFFFEF3C7);
        badgeText = const Color(0xFFB45309);
        statusTitle = 'Clarification Requested';
        break;
      default:
        badgeBg = const Color(0xFFEFF6FF);
        badgeText = const Color(0xFF1D4ED8);
        statusTitle = 'Proposed (Pending Assessment)';
    }

    final isInitiatorOwner = v.initiator == VariationInitiator.owner;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          context.push('/project/${widget.projectId}/actions/variations/${v.id}');
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Ref number & Status Badge (Wrap prevents overflow on 360dp / TA / SI)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusTitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: badgeText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Title and Work Item
              Text(
                v.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Trade: ${v.workItem}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              if (v.relatedMilestoneTitle != null && v.relatedMilestoneTitle!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Stage: ${v.relatedMilestoneTitle}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF92400E),
                  ),
                ),
              ],
              const SizedBox(height: 6),

              // Description
              Text(
                v.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),

              // Bottom Impact Summary Row
              if (v.assessedCostImpactCents != null) ...[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Cost Impact: ${v.formattedCostImpact}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: v.assessedCostImpactCents! >= 0
                            ? const Color(0xFFD97706)
                            : const Color(0xFF16A34A),
                      ),
                    ),
                    Text(
                      v.formattedScheduleImpact,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ] else ...[
                const Text(
                  'Contractor impact assessment in progress.',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
