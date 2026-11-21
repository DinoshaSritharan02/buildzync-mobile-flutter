import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/dual_progress_bar.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Reusable Active Project Card (OWN-SCR-009)
/// Renders an active project within the Owner's portfolio list with
/// dual progress, location, value, and triggers navigation into the workspace.
class ActiveProjectCard extends StatelessWidget {
  final ActiveProjectModel project;
  final VoidCallback onTap;

  const ActiveProjectCard({
    super.key,
    required this.project,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight),
        boxShadow: AppTokens.shadowSm,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        project.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    StatusBadge(status: project.status),
                  ],
                ),
                const SizedBox(height: AppTokens.space4),
                Text(
                  '${project.contractorName} (${project.contractorGrade})',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTokens.space8),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: AppTokens.textMuted),
                    const SizedBox(width: AppTokens.space4),
                    Expanded(
                      child: Text(
                        project.siteLocation,
                        style: const TextStyle(fontSize: 12, color: AppTokens.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space12),

                // Dual Progress Bar
                DualProgressBar(
                  reportedProgress: project.reportedProgress,
                  acceptedProgress: project.acceptedProgress,
                  height: 8,
                ),
                const SizedBox(height: AppTokens.space12),
                const Divider(height: 1),
                const SizedBox(height: AppTokens.space8),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Value: ${Formatters.formatLkr(project.contractAmountMinorUnits)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTokens.navyPrimary,
                      ),
                    ),
                    const Row(
                      children: [
                        Text(
                          'Open Workspace',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTokens.infoBlue,
                          ),
                        ),
                        SizedBox(width: AppTokens.space4),
                        Icon(Icons.arrow_forward_ios, size: 12, color: AppTokens.infoBlue),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
