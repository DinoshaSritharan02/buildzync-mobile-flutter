import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Project Notices & Activity Feed Section (OWN-SCR-018)
/// Displays published quality, schedule, and financial notices for the active project.
class ProjectNoticesSection extends StatelessWidget {
  final List<ActiveProjectNotice> notices;

  const ProjectNoticesSection({
    super.key,
    required this.notices,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.campaign_outlined, size: 18, color: AppTokens.navyPrimary),
            SizedBox(width: AppTokens.space8),
            Text(
              'Project Notices & Alerts',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTokens.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        if (notices.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppTokens.space16),
            decoration: BoxDecoration(
              color: AppTokens.surfaceWhite,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppTokens.borderLight),
            ),
            child: const Center(
              child: Text(
                'No pending notices or alerts for this project.',
                style: TextStyle(fontSize: 12, color: AppTokens.textSecondary),
              ),
            ),
          )
        else
          ...notices.map((notice) => _buildNoticeCard(notice)),
      ],
    );
  }

  Widget _buildNoticeCard(ActiveProjectNotice notice) {
    Color accentColor;
    Color bgColor;
    IconData icon;

    switch (notice.severity) {
      case 'warning':
        accentColor = AppTokens.dangerRed;
        bgColor = AppTokens.dangerRedLight.withValues(alpha: 0.3);
        icon = Icons.warning_amber_rounded;
        break;
      case 'success':
        accentColor = AppTokens.emeraldDark;
        bgColor = AppTokens.emeraldLight.withValues(alpha: 0.3);
        icon = Icons.check_circle_outline;
        break;
      case 'info':
      default:
        accentColor = AppTokens.infoBlue;
        bgColor = AppTokens.infoBlueLight.withValues(alpha: 0.3);
        icon = Icons.info_outline;
        break;
    }

    final dateStr = Formatters.formatDateTime(notice.timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space8),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.borderLight),
        boxShadow: AppTokens.shadowSm,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: accentColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, size: 14, color: accentColor),
                  const SizedBox(width: AppTokens.space4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space6,
                      vertical: AppTokens.space2,
                    ),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    ),
                    child: Text(
                      notice.category.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                dateStr,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTokens.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space6),
          Text(
            notice.title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppTokens.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space2),
          Text(
            notice.message,
            style: const TextStyle(
              fontSize: 12,
              color: AppTokens.textSecondary,
              height: 1.3,
            ),
          ),
        ],
      ),
    ),
  ),
],
),
),
);
  }
}
