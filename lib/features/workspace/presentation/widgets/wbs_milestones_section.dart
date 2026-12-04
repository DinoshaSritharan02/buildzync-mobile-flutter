import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../domain/models/active_project_models.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/dual_progress_bar.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../providers/workspace_providers.dart';

/// Interactive WBS and Milestone Section (OWN-SCR-018 & OWN-SCR-019 visual reference)
/// Supports filtering by status, expanding milestones to reveal task hierarchies,
/// and displaying flagged issue details.
class WbsMilestonesSection extends StatefulWidget {
  final List<ActiveMilestoneModel> milestones;
  final VoidCallback? onRefresh;
  final void Function(ActiveMilestoneModel ms)? onInspectMilestone;

  const WbsMilestonesSection({
    super.key,
    required this.milestones,
    this.onRefresh,
    this.onInspectMilestone,
  });

  @override
  State<WbsMilestonesSection> createState() => _WbsMilestonesSectionState();
}

class _WbsMilestonesSectionState extends State<WbsMilestonesSection> {
  MilestoneFilterOption _filter = MilestoneFilterOption.all;
  final Set<String> _expandedMilestoneIds = <String>{};

  @override
  void initState() {
    super.initState();
    // Auto-expand the active in-progress milestone if available
    for (final ms in widget.milestones) {
      if (ms.status == 'InProgress') {
        _expandedMilestoneIds.add(ms.id);
        break;
      }
    }
  }

  List<ActiveMilestoneModel> get _filteredMilestones {
    switch (_filter) {
      case MilestoneFilterOption.inProgress:
        return widget.milestones.where((m) => m.status == 'InProgress').toList();
      case MilestoneFilterOption.accepted:
        return widget.milestones.where((m) => m.status == 'Accepted').toList();
      case MilestoneFilterOption.pending:
        return widget.milestones.where((m) => m.status == 'Pending').toList();
      case MilestoneFilterOption.all:
        return widget.milestones;
    }
  }

  void _toggleExpanded(String id) {
    setState(() {
      if (_expandedMilestoneIds.contains(id)) {
        _expandedMilestoneIds.remove(id);
      } else {
        _expandedMilestoneIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = widget.milestones.where((m) => m.status == 'Accepted').length;
    final inProgressCount = widget.milestones.where((m) => m.status == 'InProgress').length;
    final pendingCount = widget.milestones.where((m) => m.status == 'Pending').length;
    final filtered = _filteredMilestones;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header with count badge
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.layers_outlined, size: 18, color: AppTokens.navyPrimary),
                SizedBox(width: AppTokens.space8),
                Text(
                  'WBS & Milestones',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.textPrimary,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space8,
                vertical: AppTokens.space2,
              ),
              decoration: BoxDecoration(
                color: AppTokens.surfaceSecondary,
                borderRadius: BorderRadius.circular(AppTokens.radiusFull),
              ),
              child: Text(
                '$completedCount Done • $inProgressCount Active • $pendingCount Upcoming',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTokens.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),

        // Filter Chips Bar
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('All (${widget.milestones.length})', MilestoneFilterOption.all),
              const SizedBox(width: AppTokens.space8),
              _buildFilterChip('In Progress ($inProgressCount)', MilestoneFilterOption.inProgress),
              const SizedBox(width: AppTokens.space8),
              _buildFilterChip('Accepted ($completedCount)', MilestoneFilterOption.accepted),
              const SizedBox(width: AppTokens.space8),
              _buildFilterChip('Pending ($pendingCount)', MilestoneFilterOption.pending),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),

        // Milestone List
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppTokens.space24),
            decoration: BoxDecoration(
              color: AppTokens.surfaceWhite,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppTokens.borderLight),
            ),
            child: const Center(
              child: Column(
                children: [
                  Icon(Icons.filter_alt_off_outlined, size: 36, color: AppTokens.textMuted),
                  SizedBox(height: AppTokens.space8),
                  Text(
                    'No milestones matching selected filter.',
                    style: TextStyle(fontSize: 13, color: AppTokens.textSecondary),
                  ),
                ],
              ),
            ),
          )
        else
          ...filtered.map((ms) => _buildMilestoneCard(ms)),
      ],
    );
  }

  Widget _buildFilterChip(String label, MilestoneFilterOption option) {
    final isSelected = _filter == option;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _filter = option);
        }
      },
      selectedColor: AppTokens.navyPrimary,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? AppTokens.textOnNavy : AppTokens.textSecondary,
      ),
      backgroundColor: AppTokens.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusFull),
        side: BorderSide(
          color: isSelected ? AppTokens.navyPrimary : AppTokens.borderLight,
        ),
      ),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildMilestoneCard(ActiveMilestoneModel ms) {
    final isExpanded = _expandedMilestoneIds.contains(ms.id);
    final phaseLabel = ms.phase ?? 'PHASE ${ms.order.toString().padLeft(2, '0')}';
    final targetDateStr = ms.targetDate != null ? Formatters.formatDateShort(ms.targetDate!) : 'Scheduled';
    final hasTasks = ms.tasks.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(
          color: isExpanded ? AppTokens.navyPrimary.withValues(alpha: 0.3) : AppTokens.borderLight,
        ),
        boxShadow: AppTokens.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Milestone Card Header
          InkWell(
            onTap: () => _toggleExpanded(ms.id),
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space6,
                              vertical: AppTokens.space2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTokens.surfaceSecondary,
                              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                            ),
                            child: Text(
                              phaseLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTokens.navyPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.space8),
                          Text(
                            'Target: $targetDateStr',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      StatusBadge(status: ms.status),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space8),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ms.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        isExpanded ? Icons.expand_less : Icons.expand_more,
                        color: AppTokens.textMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space8),

                  // Dual Progress Bar for milestone
                  DualProgressBar(
                    reportedProgress: ms.reportedProgress,
                    acceptedProgress: ms.acceptedProgress,
                    height: 6,
                  ),
                  const SizedBox(height: AppTokens.space8),

                  // Allocation Value & Task Count
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Target Budget: ${Formatters.formatLkr(ms.targetAmountMinorUnits)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                      if (hasTasks)
                        Text(
                          '${ms.tasks.length} WBS tasks',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTokens.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Expanded Task Breakdown List
          if (isExpanded) ...[
            const Divider(height: 1),
            Container(
              color: AppTokens.backgroundLight,
              padding: const EdgeInsets.all(AppTokens.space12),
              child: hasTasks
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'WBS Tasks & Inspection Status:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppTokens.space8),
                        ...ms.tasks.map((task) => _buildTaskRow(task, ms)),
                        if (widget.onInspectMilestone != null) ...[
                          const SizedBox(height: AppTokens.space8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => widget.onInspectMilestone!(ms),
                              icon: const Icon(Icons.photo_camera_outlined, size: 16),
                              label: Text(
                                ms.totalPhotosCount > 0
                                    ? 'Inspect ${ms.totalPhotosCount} Site Photos & Verify Stage'
                                    : 'Open Milestone Quality Inspection',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTokens.navyPrimary,
                                side: const BorderSide(color: AppTokens.navyPrimary),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  : const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppTokens.space8),
                      child: Center(
                        child: Text(
                          'No WBS tasks assigned to this milestone yet.',
                          style: TextStyle(fontSize: 12, color: AppTokens.textSecondary),
                        ),
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTaskRow(ActiveTaskModel task, ActiveMilestoneModel ms) {
    final isFlagged = task.hasOpenIssue;

    return InkWell(
      onTap: widget.onInspectMilestone != null ? () => widget.onInspectMilestone!(ms) : null,
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppTokens.space8),
        padding: const EdgeInsets.all(AppTokens.space8),
        decoration: BoxDecoration(
          color: AppTokens.surfaceWhite,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(
            color: isFlagged ? AppTokens.dangerRed.withValues(alpha: 0.5) : AppTokens.borderLight,
          ),
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  task.title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              StatusBadge(status: task.status),
            ],
          ),
          if (isFlagged && task.flaggedIssueReason != null) ...[
            const SizedBox(height: AppTokens.space6),
            Container(
              padding: const EdgeInsets.all(AppTokens.space8),
              decoration: BoxDecoration(
                color: AppTokens.dangerRedLight.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline, size: 14, color: AppTokens.dangerRed),
                  const SizedBox(width: AppTokens.space6),
                  Expanded(
                    child: Text(
                      task.flaggedIssueReason!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTokens.dangerRed,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppTokens.space6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Reported: ${(task.reportedProgress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTokens.constructionOrange,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (task.verificationPhotos.isNotEmpty)
                Text(
                  '${task.verificationPhotos.length} Photos',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTokens.navyPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              Text(
                'Accepted: ${(task.acceptedProgress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTokens.emeraldDark,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}
