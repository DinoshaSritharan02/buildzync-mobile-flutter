import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../providers/workspace_providers.dart';
import '../widgets/revision_notification_card.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';

/// Screen displaying task evidence revision notifications (OWN-SCR-032).
/// Supports unread filtering, marking as read, and deep-linking to task inspection.
class WorkspaceNotificationsScreen extends ConsumerStatefulWidget {
  final String projectId;

  const WorkspaceNotificationsScreen({
    super.key,
    required this.projectId,
  });

  @override
  ConsumerState<WorkspaceNotificationsScreen> createState() =>
      _WorkspaceNotificationsScreenState();
}

class _WorkspaceNotificationsScreenState
    extends ConsumerState<WorkspaceNotificationsScreen> {
  bool _filterUnreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final notifsAsync = ref.watch(revisionNotificationsProvider(widget.projectId));
    final unreadCount = ref.watch(unreadRevisionNotificationsCountProvider(widget.projectId));

    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: BzAppBar(
        title: 'Evidence Notifications',
        showBackButton: true,
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              onPressed: () => _markAllAsRead(context),
              icon: const Icon(Icons.done_all, size: 16, color: AppTokens.infoBlue),
              label: const Text(
                'Mark Read',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.infoBlue,
                ),
              ),
            ),
        ],
      ),
      body: notifsAsync.when(
        loading: () => const WorkspaceLoadingView(
          message: 'Loading revision notifications...',
        ),
        error: (err, stack) => WorkspaceErrorView(
          title: 'Notifications Unavailable',
          message: err.toString(),
          onRetry: () => ref.invalidate(revisionNotificationsProvider(widget.projectId)),
        ),
        data: (allNotifs) {
          final displayList = _filterUnreadOnly
              ? allNotifs.where((n) => !n.isRead).toList()
              : allNotifs;

          return Column(
            children: [
              // Filter bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space16,
                  vertical: AppTokens.space8,
                ),
                color: AppTokens.surfaceWhite,
                child: Row(
                  children: [
                    FilterChip(
                      selected: !_filterUnreadOnly,
                      label: Text('All (${allNotifs.length})'),
                      onSelected: (_) => setState(() => _filterUnreadOnly = false),
                      selectedColor: AppTokens.navyPrimary.withValues(alpha: 0.15),
                      checkmarkColor: AppTokens.navyPrimary,
                    ),
                    const SizedBox(width: AppTokens.space8),
                    FilterChip(
                      selected: _filterUnreadOnly,
                      label: Text('Unread ($unreadCount)'),
                      onSelected: (_) => setState(() => _filterUnreadOnly = true),
                      selectedColor: AppTokens.constructionOrange.withValues(alpha: 0.15),
                      checkmarkColor: AppTokens.constructionOrange,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppTokens.borderLight),

              // Notification List
              Expanded(
                child: displayList.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppTokens.space16),
                        itemCount: displayList.length,
                        itemBuilder: (ctx, idx) {
                          final notif = displayList[idx];
                          return RevisionNotificationCard(
                            notification: notif,
                            onTap: () => _onNotificationTap(context, notif),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppTokens.space16),
            decoration: const BoxDecoration(
              color: AppTokens.surfaceSecondary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_off_outlined,
              size: 40,
              color: AppTokens.textSecondary,
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          const Text(
            'No Revision Notifications',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTokens.navyDark,
            ),
          ),
          const SizedBox(height: AppTokens.space6),
          const Text(
            'You are up to date on all published site evidence.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onNotificationTap(BuildContext context, notif) async {
    // 1. Mark notification as read
    await ref.read(workspaceInspectionNotifierProvider.notifier).markNotificationRead(
          projectId: widget.projectId,
          notificationId: notif.id,
        );

    if (!context.mounted) return;

    // 2. Navigate to the task inspection in MilestoneDetailScreen
    final path = '/workspace/${widget.projectId}/progress/${notif.milestoneId}';
    context.push(path);
  }

  Future<void> _markAllAsRead(BuildContext context) async {
    final notifs = ref.read(revisionNotificationsProvider(widget.projectId)).value ?? [];
    for (final n in notifs) {
      if (!n.isRead) {
        await ref.read(workspaceInspectionNotifierProvider.notifier).markNotificationRead(
              projectId: widget.projectId,
              notificationId: n.id,
            );
      }
    }
  }
}
