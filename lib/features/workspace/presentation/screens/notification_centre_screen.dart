import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../../auth/domain/auth_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/models/app_notification_item.dart';
import '../providers/workspace_providers.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';
import 'access_denied_screen.dart';

/// Screen implementing OWN-SCR-032: Notification Centre.
/// Features guest authentication gating, category tabs, unread badges, mark-read,
/// and secure deep-link authorization resolution.
class NotificationCentreScreen extends ConsumerWidget {
  final String? projectId;

  const NotificationCentreScreen({
    super.key,
    this.projectId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);

    // GUEST VIEW GATE: If user is not authenticated, prompt sign-in
    if (authState is! AuthAuthenticated) {
      return _buildGuestGate(context);
    }

    final activeFilter = ref.watch(appNotificationFilterProvider);
    final notificationsAsync = ref.watch(filteredAppNotificationsProvider(null));
    final unreadCountAsync = ref.watch(unreadAppNotificationsCountProvider(null));
    final unreadCount = unreadCountAsync.asData?.value ?? 0;

    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: BzAppBar(
        title: 'Notification Centre',
        showBackButton: true,
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              onPressed: () {
                ref
                    .read(workspaceNotificationActionNotifierProvider.notifier)
                    .markAllRead();
              },
              icon: const Icon(Icons.done_all, size: 16, color: AppTokens.infoBlue),
              label: const Text(
                'Mark All Read',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.infoBlue,
                ),
              ),
            ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const WorkspaceLoadingView(
          message: 'Loading notifications...',
        ),
        error: (err, stack) => WorkspaceErrorView(
          title: 'Notifications Unavailable',
          message: err.toString(),
          onRetry: () => ref.invalidate(appNotificationsProvider(projectId)),
        ),
        data: (notifications) {
          return Column(
            children: [
              // 1. Category Filter Tabs
              _buildFilterBar(ref, activeFilter),
              const Divider(height: 1, color: AppTokens.borderLight),

              // 2. Notification Cards List
              Expanded(
                child: notifications.isEmpty
                    ? _buildEmptyState(activeFilter)
                    : RefreshIndicator(
                        color: AppTokens.constructionOrange,
                        onRefresh: () async {
                          ref.invalidate(appNotificationsProvider(null));
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space16,
                            vertical: AppTokens.space12,
                          ),
                          itemCount: notifications.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final item = notifications[index];
                            return _buildNotificationCard(context, ref, item);
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGuestGate(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: const BzAppBar(
        title: 'Notification Centre',
        showBackButton: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.notifications_paused_outlined,
                size: 64,
                color: AppTokens.navyPrimary.withValues(alpha: 0.3),
              ),
              const SizedBox(height: AppTokens.space16),
              const Text(
                'Sign In to View Notifications',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.navyPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              const Text(
                'Project notices, decision requests, and claim updates are securely delivered to registered Owner accounts.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppTokens.textSecondary, height: 1.4),
              ),
              const SizedBox(height: AppTokens.space24),
              ElevatedButton(
                onPressed: () => context.push('/auth'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTokens.constructionOrange,
                  foregroundColor: AppTokens.surfaceWhite,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radius8),
                  ),
                ),
                child: const Text('Sign In / Register'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar(WidgetRef ref, NotificationFilterOption activeFilter) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppTokens.surfaceWhite,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: NotificationFilterOption.values.map((opt) {
            final isSelected = opt == activeFilter;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                selected: isSelected,
                label: Text(opt.label),
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? AppTokens.surfaceWhite : AppTokens.navyPrimary,
                ),
                selectedColor: AppTokens.navyPrimary,
                backgroundColor: AppTokens.backgroundLight,
                side: BorderSide(
                  color: isSelected ? AppTokens.navyPrimary : AppTokens.borderLight,
                ),
                onSelected: (_) {
                  ref.read(appNotificationFilterProvider.notifier).setFilter(opt);
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    WidgetRef ref,
    AppNotificationItem item,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        side: BorderSide(
          color: item.isRead ? AppTokens.borderLight : AppTokens.constructionOrange.withValues(alpha: 0.5),
          width: item.isRead ? 1 : 1.5,
        ),
      ),
      color: item.isRead ? AppTokens.surfaceWhite : const Color(0xFFFFF9F5),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radius12),
        onTap: () => _handleNotificationTap(context, ref, item),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category Icon
              Container(
                padding: const EdgeInsets.all(AppTokens.space8),
                decoration: BoxDecoration(
                  color: _getCategoryColor(item.category).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getCategoryIcon(item.category),
                  size: 18,
                  color: _getCategoryColor(item.category),
                ),
              ),
              const SizedBox(width: AppTokens.space12),

              // Title, preview, timestamp
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getCategoryColor(item.category).withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.category.displayName.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: _getCategoryColor(item.category),
                            ),
                          ),
                        ),
                        if (!item.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppTokens.constructionOrange,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: item.isRead ? FontWeight.w600 : FontWeight.bold,
                        color: AppTokens.navyPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.message,
                      style: const TextStyle(fontSize: 12, color: AppTokens.textSecondary, height: 1.3),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatDate(item.createdAt),
                      style: const TextStyle(fontSize: 10, color: AppTokens.textSecondary),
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

  Future<void> _handleNotificationTap(
    BuildContext context,
    WidgetRef ref,
    AppNotificationItem item,
  ) async {
    final currentProjId = projectId ?? item.projectId;
    final result = await ref
        .read(workspaceNotificationActionNotifierProvider.notifier)
        .resolveDeepLink(
          currentProjectId: currentProjId,
          notification: item,
        );

    if (!context.mounted) return;

    if (result.isAuthorized) {
      context.push(result.targetRoute);
    } else if (result.isDeniedWrongProject) {
      // Display dedicated Access Denied screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AccessDeniedScreen(
            attemptedRoute: item.targetRoute,
            denialReason: result.denialReason,
            currentProjectId: currentProjId,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.denialReason ?? 'Invalid destination link.'),
          backgroundColor: AppTokens.dangerRed,
        ),
      );
    }
  }

  Color _getCategoryColor(NotificationCategory cat) {
    switch (cat) {
      case NotificationCategory.finance:
        return AppTokens.successGreen;
      case NotificationCategory.approvals:
        return AppTokens.amberDark;
      case NotificationCategory.tender:
        return AppTokens.infoBlue;
      case NotificationCategory.chat:
        return AppTokens.constructionOrange;
      case NotificationCategory.general:
        return AppTokens.navyPrimary;
    }
  }

  IconData _getCategoryIcon(NotificationCategory cat) {
    switch (cat) {
      case NotificationCategory.finance:
        return Icons.payments_outlined;
      case NotificationCategory.approvals:
        return Icons.fact_check_outlined;
      case NotificationCategory.tender:
        return Icons.assignment_outlined;
      case NotificationCategory.chat:
        return Icons.chat_bubble_outline;
      case NotificationCategory.general:
        return Icons.notifications_none;
    }
  }

  String _formatDate(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }

  Widget _buildEmptyState(NotificationFilterOption filter) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_none,
              size: 48,
              color: AppTokens.navyPrimary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              filter == NotificationFilterOption.all
                  ? 'No Notifications'
                  : 'No ${filter.label} Notifications',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTokens.navyPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Your inbox is up to date. Relevant project notices will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
