import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../domain/models/active_project_models.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/dual_progress_bar.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Active Construction Stage Card (OWN-SCR-018)
/// Highlights the current active WBS milestone, planned target date,
/// task breakdown summary, and gives direct navigation into the Progress tab.
class CurrentStageCard extends StatelessWidget {
  final ActiveMilestoneModel? currentMilestone;
  final VoidCallback? onInspectStageTap;

  const CurrentStageCard({
    super.key,
    required this.currentMilestone,
    this.onInspectStageTap,
  });

  @override
  Widget build(BuildContext context) {
    if (currentMilestone == null) {
      return Container(
        decoration: BoxDecoration(
          color: AppTokens.surfaceWhite,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          border: Border.all(color: AppTokens.borderLight),
        ),
        padding: const EdgeInsets.all(AppTokens.space16),
        child: const Text('No active construction stage scheduled.'),
      );
    }

    final ms = currentMilestone!;
    final phaseLabel =
        ms.phase ?? 'PHASE ${ms.order.toString().padLeft(2, '0')}';
    final targetDateStr = ms.targetDate != null
        ? Formatters.formatDateShort(ms.targetDate!)
        : 'In Progress';
    final flaggedCount = ms.flaggedTasksCount;
    final totalTasks = ms.tasks.length;

    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight),
        boxShadow: AppTokens.shadowSm,
      ),
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8,
                      vertical: AppTokens.space4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTokens.navyPrimary,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    ),
                    child: Text(
                      phaseLabel,
                      style: const TextStyle(
                        color: AppTokens.amber,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  const Text(
                    'Active Stage',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.textPrimary,
                    ),
                  ),
                ],
              ),
              StatusBadge(status: ms.status),
            ],
          ),
          const SizedBox(height: AppTokens.space12),

          // Milestone Title
          Text(
            ms.title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppTokens.navyDark,
            ),
          ),
          if (ms.description != null && ms.description!.isNotEmpty) ...[
            const SizedBox(height: AppTokens.space4),
            Text(
              ms.description!,
              style: const TextStyle(
                fontSize: 14,
                color: AppTokens.textSecondary,
                height: 1.3,
              ),
            ),
          ],
          const SizedBox(height: AppTokens.space12),

          // Target Date & Budget Value
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.event_outlined,
                    size: 14,
                    color: AppTokens.textMuted,
                  ),
                  const SizedBox(width: AppTokens.space4),
                  Text(
                    'Target: $targetDateStr',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Text(
                'Allocation: ${Formatters.formatLkrCompact(ms.targetAmountMinorUnits)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTokens.navyPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),

          // Dual Progress for this milestone
          DualProgressBar(
            reportedProgress: ms.reportedProgress,
            acceptedProgress: ms.acceptedProgress,
            height: 8,
          ),
          const SizedBox(height: AppTokens.space12),

          // Task Summary and Action
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8,
                      vertical: AppTokens.space2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTokens.surfaceSecondary,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    ),
                    child: Text(
                      '$totalTasks Tasks Tracked',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTokens.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (flaggedCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space8,
                        vertical: AppTokens.space2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTokens.dangerRedLight,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            size: 12,
                            color: AppTokens.dangerRed,
                          ),
                          const SizedBox(width: AppTokens.space2),
                          Text(
                            '$flaggedCount Issue Flagged',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTokens.dangerRed,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              if (onInspectStageTap != null)
                TextButton(
                  onPressed: onInspectStageTap,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View Tasks',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 10,
                        color: AppTokens.navyPrimary,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
