import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/formatters.dart';
import '../../domain/models/active_project_models.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../milestone_detail_screen.dart';
import '../providers/workspace_providers.dart';
import '../screens/project_messages_screen.dart';
import 'workspace_error_view.dart';
import 'workspace_loading_view.dart';

/// Owner Construction Progress Tab View (`OWN-SCR-019`)
///
/// Implements M5-09:
/// - Replaces placeholder in Project Workspace Tab 1
/// - Construction Milestones & Stages Tracked counter
/// - Dual progress breakdown (Reported vs Accepted)
/// - Prototype-matched Milestone Cards with progress gauges
/// - AI Visual Photo Check badge & readiness score
/// - Pending Owner review alerts
/// - Compact task preview rows with status pills
/// - Tapping opens [MilestoneDetailScreen] (`OWN-SCR-020`)
/// - "Ask Contractor Progress Clarification" entry point
class OwnerProgressTabView extends ConsumerWidget {
  final String projectId;

  const OwnerProgressTabView({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectAsync = ref.watch(workspaceProjectProvider(projectId));

    return projectAsync.when(
      loading: () => const WorkspaceLoadingView(
        message: 'Loading construction milestones...',
      ),
      error: (err, _) => WorkspaceErrorView(
        title: 'Unable to Load Progress',
        message: err,
        onRetry: () => ref.invalidate(workspaceProjectProvider(projectId)),
      ),
      data: (project) => _buildProgressBody(context, ref, project),
    );
  }

  Widget _buildProgressBody(
    BuildContext context,
    WidgetRef ref,
    ActiveProjectModel project,
  ) {
    final milestones = project.milestones;

    return RefreshIndicator(
      color: AppTokens.navyPrimary,
      onRefresh: () async {
        ref.invalidate(workspaceProjectProvider(projectId));
        await ref.read(workspaceProjectProvider(projectId).future);
      },
      child: ListView(
        padding: const EdgeInsets.all(AppTokens.space16),
        children: [
          // 1. Header with Stages Tracked Pill
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Construction Milestones',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyPrimary,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: AppTokens.space4,
                ),
                decoration: BoxDecoration(
                  color: AppTokens.surfaceSecondary,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: Text(
                  '${milestones.length} Stages Tracked',
                  style: const TextStyle(
                    color: AppTokens.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),

          // 2. Dual Progress Compact Banner
          _buildDualProgressBanner(project),
          const SizedBox(height: AppTokens.space16),

          // 3. Milestone Cards List
          if (milestones.isEmpty)
            _buildEmptyMilestonesCard()
          else
            ...milestones.map((ms) => _buildMilestoneCard(context, ms)),

          const SizedBox(height: AppTokens.space16),

          // 4. Contractor Progress Clarification Button
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: AppTokens.space12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
              side: const BorderSide(
                color: AppTokens.constructionOrange,
                width: 1.25,
              ),
            ),
            onPressed: () {
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.push('/workspace/$projectId/actions/messages');
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProjectMessagesScreen(projectId: projectId),
                  ),
                );
              }
            },
            icon: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppTokens.constructionOrange,
              size: 16,
            ),
            label: const Text(
              'Ask Contractor Progress Clarification',
              style: TextStyle(
                color: AppTokens.constructionOrange,
                fontWeight: FontWeight.bold,
                fontSize: 12.5,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space32),
        ],
      ),
    );
  }

  Widget _buildDualProgressBanner(ActiveProjectModel project) {
    final reportedPct = (project.reportedProgress * 100).toInt();
    final acceptedPct = (project.acceptedProgress * 100).toInt();
    final deltaPct = (reportedPct - acceptedPct).clamp(0, 100);

    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.borderLight),
        boxShadow: AppTokens.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.space6,
            runSpacing: AppTokens.space4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Icon(
                Icons.trending_up,
                color: AppTokens.infoBlue,
                size: 16,
              ),
              const SizedBox(width: AppTokens.space6),
              RichText(
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTokens.textSecondary,
                  ),
                  children: [
                    const TextSpan(text: 'Contractor: '),
                    TextSpan(
                      text: '$reportedPct%',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTokens.infoBlue,
                      ),
                    ),
                    const TextSpan(text: ' · Accepted: '),
                    TextSpan(
                      text: '$acceptedPct%',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTokens.emeraldDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (deltaPct > 0)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppTokens.amberLight,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Text(
                '+$deltaPct% Pending Review',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.amberDark,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyMilestonesCard() {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space24),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.borderLight),
      ),
      child: const Center(
        child: Column(
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 36,
              color: AppTokens.textMuted,
            ),
            SizedBox(height: AppTokens.space8),
            Text(
              'No milestones currently scheduled for this project.',
              style: TextStyle(fontSize: 13, color: AppTokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMilestoneCard(BuildContext context, ActiveMilestoneModel ms) {
    final allDisplayTasks = ms.displayAllTasks;
    final totalTasksCount = ms.displayTotalTasksCount;
    final acceptedTasksCount = ms.displayAcceptedTasksCount;
    final pendingReviewCount = ms.pendingOwnerReviewCount;
    final totalPhotos = ms.totalPhotosCount;
    final acceptedPct = (ms.acceptedProgress * 100).round();
    final isFullyCompleted =
        ms.status == 'Accepted' ||
        (totalTasksCount > 0 && acceptedTasksCount >= totalTasksCount) ||
        ms.acceptedProgress >= 1.0;
    final phaseLabel =
        ms.phase ?? 'PHASE ${ms.order.toString().padLeft(2, '0')}';
    final targetDateStr = ms.targetDate != null
        ? Formatters.formatDateShort(ms.targetDate!)
        : 'Scheduled';

    Color badgeBg;
    Color badgeColor;
    String statusTitle;
    IconData statusIcon;

    if (isFullyCompleted) {
      badgeBg = AppTokens.emeraldLight;
      badgeColor = AppTokens.emeraldDark;
      statusTitle = '100% Completed';
      statusIcon = Icons.check_circle_rounded;
    } else if (ms.status == 'Blocked') {
      badgeBg = AppTokens.dangerRedLight;
      badgeColor = AppTokens.dangerRed;
      statusTitle = 'Delay Notice';
      statusIcon = Icons.warning_amber_rounded;
    } else if (ms.status == 'Reported' || pendingReviewCount > 0) {
      badgeBg = AppTokens.infoBlueLight;
      badgeColor = AppTokens.infoBlue;
      statusTitle = 'Pending Owner Review';
      statusIcon = Icons.pending_actions_rounded;
    } else if (ms.status == 'Pending' ||
        (totalTasksCount > 0 &&
            allDisplayTasks.every((t) => t.status == 'Pending'))) {
      badgeBg = AppTokens.surfaceSecondary;
      badgeColor = AppTokens.textSecondary;
      statusTitle = 'Pending';
      statusIcon = Icons.schedule;
    } else {
      badgeBg = const Color(0xFFFEF3C7);
      badgeColor = AppTokens.amberDark;
      statusTitle = 'In Progress';
      statusIcon = Icons.engineering_outlined;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight, width: 1.2),
        boxShadow: AppTokens.shadowSm,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        onTap: () {
          // Navigate to Milestone Detail Screen (OWN-SCR-020)
          try {
            context.push('/workspace/$projectId/progress/${ms.id}');
          } catch (_) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MilestoneDetailScreen(
                  projectId: projectId,
                  milestoneId: ms.id,
                ),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Phase & Status Badge Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      phaseLabel.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTokens.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  Flexible(
                    flex: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space8,
                        vertical: AppTokens.space4,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 12, color: badgeColor),
                          const SizedBox(width: AppTokens.space4),
                          Text(
                            statusTitle,
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space8),

              // Title
              Text(
                ms.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.navyPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.space8),

              // Planned Date
              Wrap(
                spacing: AppTokens.space6,
                runSpacing: AppTokens.space4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: AppTokens.textMuted,
                  ),
                  const SizedBox(width: AppTokens.space6),
                  Text(
                    'Planned Stage Date: $targetDateStr',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTokens.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10.0),

              // Progress Bar (Owner-accepted progress determines real milestone completion %)
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                child: LinearProgressIndicator(
                  value: (isFullyCompleted ? 1.0 : ms.acceptedProgress).clamp(0.0, 1.0),
                  backgroundColor: AppTokens.surfaceSecondary,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isFullyCompleted
                        ? AppTokens.emeraldDark
                        : AppTokens.constructionOrange,
                  ),
                  minHeight: 7,
                ),
              ),
              const SizedBox(height: AppTokens.space8),

              // Accepted Progress & Task Count
              Row(
                children: [
                  Expanded(
                    child: Text(
                      totalTasksCount == 0
                          ? '${isFullyCompleted ? 100 : acceptedPct}% Complete · 0 Tasks Scheduled'
                          : '${isFullyCompleted ? 100 : acceptedPct}% Complete · $acceptedTasksCount/$totalTasksCount Tasks Accepted',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: AppTokens.navyPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.photo_camera_outlined,
                        size: 13,
                        color: AppTokens.textMuted,
                      ),
                      const SizedBox(width: AppTokens.space4),
                      Text(
                        '$totalPhotos Site Photos',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppTokens.space2),
                      const Icon(
                        Icons.chevron_right,
                        size: 16,
                        color: AppTokens.textMuted,
                      ),
                    ],
                  ),
                ],
              ),

              // Pending Review Alert Banner
              if (pendingReviewCount > 0) ...[
                const SizedBox(height: 10.0),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: AppTokens.space6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTokens.amberLight,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: AppTokens.amberDark.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.fact_check_outlined,
                        size: 14,
                        color: AppTokens.amberDark,
                      ),
                      const SizedBox(width: AppTokens.space6),
                      Expanded(
                        child: Text(
                          '$pendingReviewCount completed ${pendingReviewCount == 1 ? 'task' : 'tasks'} awaiting your site photo review',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.amberDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Task Preview Rows (shows ALL tasks in milestone with real live statuses)
              if (allDisplayTasks.isNotEmpty) ...[
                const SizedBox(height: 10.0),
                const Divider(height: 1, color: AppTokens.borderLight),
                const SizedBox(height: AppTokens.space8),
                ...allDisplayTasks
                    .take(5)
                    .map((task) => _buildCompactTaskPreviewRow(task)),
                if (allDisplayTasks.length > 5)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '+${allDisplayTasks.length - 5} more tasks — tap milestone to view all',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactTaskPreviewRow(WbsTaskStatusItem task) {
    IconData icon;
    Color iconColor;
    String tagText;
    Color tagBg;
    Color tagColor;

    if (task.ownerAccepted || task.status == 'Accepted') {
      icon = Icons.check_circle_rounded;
      iconColor = AppTokens.emeraldDark;
      tagText = task.photoCount > 0 ? '${task.photoCount} Photos · Accepted' : 'Accepted';
      tagBg = AppTokens.emeraldLight;
      tagColor = AppTokens.emeraldDark;
    } else if (task.hasOpenIssue) {
      icon = Icons.report_problem_rounded;
      iconColor = AppTokens.dangerRed;
      tagText = 'Issue Raised';
      tagBg = AppTokens.dangerRedLight;
      tagColor = AppTokens.dangerRed;
    } else if (task.status == 'ReinspectionRequired') {
      icon = Icons.refresh_rounded;
      iconColor = AppTokens.constructionOrange;
      tagText = 'Reinspect';
      tagBg = AppTokens.constructionOrangeLight;
      tagColor = AppTokens.constructionOrange;
    } else if (task.publishedToOwner) {
      icon = Icons.photo_library_outlined;
      iconColor = AppTokens.infoBlue;
      tagText = task.photoCount > 0 ? '${task.photoCount} Photos · Review' : 'Awaiting Review';
      tagBg = AppTokens.infoBlueLight;
      tagColor = AppTokens.infoBlue;
    } else if (task.status == 'PendingPMVerification') {
      icon = Icons.fact_check_outlined;
      iconColor = AppTokens.navyPrimary;
      tagText = 'PM Reviewing';
      tagBg = const Color(0xFFE0E7FF);
      tagColor = const Color(0xFF3730A3);
    } else if (task.status == 'InProgress') {
      icon = Icons.engineering_outlined;
      iconColor = AppTokens.amberDark;
      tagText = 'In Progress';
      tagBg = const Color(0xFFFEF3C7);
      tagColor = AppTokens.amberDark;
    } else {
      icon = Icons.schedule_rounded;
      iconColor = AppTokens.textMuted;
      tagText = 'Pending';
      tagBg = AppTokens.surfaceSecondary;
      tagColor = AppTokens.textSecondary;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: AppTokens.space6),
          Expanded(
            child: Text(
              task.title,
              style: const TextStyle(
                fontSize: 12,
                color: AppTokens.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppTokens.space6),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space6,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: tagBg,
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Text(
              tagText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: tagColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
