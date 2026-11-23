import 'package:flutter/material.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../domain/models/published_revision_notification.dart';

/// Card displaying an Owner-facing notification for newly PM-published evidence revisions.
class RevisionNotificationCard extends StatelessWidget {
  final PublishedRevisionNotification notification;
  final VoidCallback onTap;

  const RevisionNotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space12),
      decoration: BoxDecoration(
        color: notification.isRead
            ? AppTokens.surfaceWhite
            : AppTokens.constructionOrangeLight.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: notification.isRead
              ? AppTokens.borderLight
              : AppTokens.constructionOrange.withValues(alpha: 0.4),
          width: notification.isRead ? 1.0 : 1.2,
        ),
        boxShadow: AppTokens.shadowSm,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon or Unread Dot
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: notification.isRead
                        ? AppTokens.surfaceSecondary
                        : AppTokens.constructionOrangeLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    notification.isRead
                        ? Icons.notifications_none
                        : Icons.notifications_active,
                    size: 18,
                    color: notification.isRead
                        ? AppTokens.textSecondary
                        : AppTokens.constructionOrange,
                  ),
                ),
                const SizedBox(width: AppTokens.space12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification.title,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: notification.isRead
                                    ? FontWeight.w600
                                    : FontWeight.bold,
                                color: AppTokens.navyDark,
                              ),
                            ),
                          ),
                          if (!notification.isRead) ...[
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppTokens.constructionOrange,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppTokens.space4),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppTokens.space4),
                      if (notification.milestoneTitle != null)
                        Text(
                          '${notification.milestoneTitle} • ${notification.taskTitle ?? ""}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppTokens.infoBlue,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        notification.message,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.textPrimary,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppTokens.space6),
                      Text(
                        _formatTimestamp(notification.createdAt),
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppTokens.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = _monthName(dt.month);
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month, $hour:$minute';
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return (month >= 1 && month <= 12) ? months[month - 1] : '';
  }
}
