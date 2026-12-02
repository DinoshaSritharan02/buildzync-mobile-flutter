import 'package:flutter/material.dart';

import '../../../../shared/theme/app_tokens.dart';

/// Dual Progress Overview Card (OWN-SCR-018)
/// Details the exact split between contractor-reported progress and owner-accepted progress.
class DualProgressCard extends StatelessWidget {
  final double reportedProgress;
  final double acceptedProgress;

  const DualProgressCard({
    super.key,
    required this.reportedProgress,
    required this.acceptedProgress,
  });

  @override
  Widget build(BuildContext context) {
    final clampedReported = reportedProgress.clamp(0.0, 1.0);
    final clampedAccepted = acceptedProgress.clamp(0.0, 1.0);
    final reportedPct = (clampedReported * 100).round();
    final acceptedPct = (clampedAccepted * 100).round();
    final deltaPct = (clampedReported - clampedAccepted) * 100;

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
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.trending_up,
                    size: 18,
                    color: AppTokens.navyPrimary,
                  ),
                  SizedBox(width: AppTokens.space8),
                  Flexible(
                    child: Text(
                      'Progress Breakdown',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (deltaPct > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space8,
                    vertical: AppTokens.space2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTokens.amberLight,
                    borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                  ),
                  child: Text(
                    '+${deltaPct.round()}% Pending Review',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.amberDark,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),

          // Dual Column Gauge
          Row(
            children: [
              // Contractor Reported
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppTokens.space12),
                  decoration: BoxDecoration(
                    color: AppTokens.constructionOrangeLight.withValues(
                      alpha: 0.3,
                    ),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(
                      color: AppTokens.constructionOrange.withValues(
                        alpha: 0.3,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.engineering_outlined,
                            size: 14,
                            color: AppTokens.constructionOrange,
                          ),
                          SizedBox(width: AppTokens.space4),
                          Expanded(
                            child: Text(
                              'Reported',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppTokens.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        '$reportedPct%',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.constructionOrange,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space2),
                      const Text(
                        'Site execution logged',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space12),

              // Owner Accepted
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppTokens.space12),
                  decoration: BoxDecoration(
                    color: AppTokens.emeraldLight.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(
                      color: AppTokens.emerald.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.verified_outlined,
                            size: 14,
                            color: AppTokens.emeraldDark,
                          ),
                          SizedBox(width: AppTokens.space4),
                          Expanded(
                            child: Text(
                              'Accepted',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppTokens.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        '$acceptedPct%',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.emeraldDark,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space2),
                      const Text(
                        'Inspected & sign-off',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),

          // Informational caption per BuildZync business invariant
          Container(
            padding: const EdgeInsets.all(AppTokens.space8),
            decoration: BoxDecoration(
              color: AppTokens.surfaceSecondary,
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 14,
                  color: AppTokens.textSecondary,
                ),
                SizedBox(width: AppTokens.space6),
                Expanded(
                  child: Text(
                    'Contractor reports site progress. The owner accepts completed work after review.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTokens.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
