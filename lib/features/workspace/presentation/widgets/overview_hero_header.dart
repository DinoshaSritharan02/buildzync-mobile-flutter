import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../domain/models/active_project_models.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/dual_progress_bar.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Project Hero Header Card for Active Workspace (OWN-SCR-018)
/// Displays contractor identification, site location, compact contract value,
/// lifecycle status, and dual reported vs accepted progress bars.
class OverviewHeroHeader extends StatelessWidget {
  final ActiveProjectModel project;
  final VoidCallback? onNotificationsTap;

  const OverviewHeroHeader({
    super.key,
    required this.project,
    this.onNotificationsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTokens.navyDark,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(AppTokens.radiusXl),
          bottomRight: Radius.circular(AppTokens.radiusXl),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space16,
        AppTokens.space16,
        AppTokens.space20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Contractor identification & Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppTokens.space6),
                      decoration: BoxDecoration(
                        color: AppTokens.navyLight,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      ),
                      child: const Icon(
                        Icons.apartment_outlined,
                        size: 20,
                        color: AppTokens.amber,
                      ),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            project.contractorName,
                            style: const TextStyle(
                              color: AppTokens.amber,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Grade: ${project.contractorGrade}',
                            style: const TextStyle(
                              color: AppTokens.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              StatusBadge(status: project.status),
            ],
          ),
          const SizedBox(height: AppTokens.space12),

          // Location and Contract Value
          Wrap(
            spacing: AppTokens.space12,
            runSpacing: AppTokens.space12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 18,
                color: AppTokens.textMuted,
              ),
              const SizedBox(width: AppTokens.space4),
              Text(
                project.siteLocation,
                style: const TextStyle(
                  color: AppTokens.textMuted,
                  fontSize: 14,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space8,
                  vertical: AppTokens.space4,
                ),
                decoration: BoxDecoration(
                  color: AppTokens.navyPrimary,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  border: Border.all(color: AppTokens.navyLight),
                ),
                child: Text(
                  Formatters.formatLkrCompact(project.contractAmountMinorUnits),
                  style: const TextStyle(
                    color: AppTokens.textOnNavy,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),

          // Dual Progress Bar Component
          DualProgressBar(
            reportedProgress: project.reportedProgress,
            acceptedProgress: project.acceptedProgress,
            height: 10,
          ),
        ],
      ),
    );
  }
}
