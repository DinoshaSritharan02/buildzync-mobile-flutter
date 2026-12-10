import 'package:flutter/material.dart';

import '../../../../shared/theme/app_tokens.dart';

/// Dual Progress Overview Card (OWN-SCR-018)
/// Displays overall contractor-reported vs owner-accepted progress
/// matching the streamlined Project Overview prototype.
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

    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Overall Progress',
            style: TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              color: AppTokens.navyPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),

          // Dual Progress Bar (Contractor Reported + Verified Accepted)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTokens.radiusFull),
            child: Container(
              height: 9,
              width: double.infinity,
              color: const Color(0xFFE2E8F0),
              child: Stack(
                children: [
                  FractionallySizedBox(
                    widthFactor: clampedReported,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTokens.constructionOrange,
                        borderRadius: BorderRadius.circular(
                          AppTokens.radiusFull,
                        ),
                      ),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: clampedAccepted,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTokens.emerald,
                        borderRadius: BorderRadius.circular(
                          AppTokens.radiusFull,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Legend Row
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _buildLegendDot(
                color: AppTokens.emerald,
                label: 'Verified Accepted',
              ),
              _buildLegendDot(
                color: AppTokens.constructionOrange,
                label: 'Contractor Reported',
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Dual KPI Sub-Cards
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Contractor Reported',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTokens.textSecondary,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$reportedPct%',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Owner Accepted',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTokens.emeraldDark,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$acceptedPct%',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppTokens.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
