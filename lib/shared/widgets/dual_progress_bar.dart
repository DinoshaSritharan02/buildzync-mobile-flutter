import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Dual Progress Bar component displaying:
/// 1. PM-Published Progress (reported site work)
/// 2. Owner-Accepted Progress (inspected and signed off quality work)
/// Enforces BZ-RULE-FLUTTER-001 progress separation invariants.
class DualProgressBar extends StatelessWidget {
  final double reportedProgress; // e.g. 0.65 (65%)
  final double acceptedProgress; // e.g. 0.45 (45%)
  final double height;
  final bool showLabels;

  const DualProgressBar({
    super.key,
    required this.reportedProgress,
    required this.acceptedProgress,
    this.height = 10.0,
    this.showLabels = true,
  });

  @override
  Widget build(BuildContext context) {
    final clampedReported = reportedProgress.clamp(0.0, 1.0);
    final clampedAccepted = acceptedProgress.clamp(0.0, 1.0);

    final reportedPct = (clampedReported * 100).toStringAsFixed(0);
    final acceptedPct = (clampedAccepted * 100).toStringAsFixed(0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLabels) ...[
          Wrap(
            spacing: AppTokens.space12,
            runSpacing: AppTokens.space6,
            alignment: WrapAlignment.spaceBetween,
            children: [
              _buildProgressLabel(
                title: 'Reported',
                value: '$reportedPct%',
                indicatorColor: AppTokens.infoBlue,
              ),
              _buildProgressLabel(
                title: 'Accepted',
                value: '$acceptedPct%',
                indicatorColor: AppTokens.emerald,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTokens.radiusFull),
          child: Container(
            height: height,
            width: double.infinity,
            color: AppTokens.borderLight,
            child: Stack(
              children: [
                // Reported Progress Bar (Light Blue)
                FractionallySizedBox(
                  widthFactor: clampedReported,
                  child: Container(color: AppTokens.infoBlue),
                ),
                // Accepted Progress Bar (Emerald Green overlay)
                FractionallySizedBox(
                  widthFactor: clampedAccepted,
                  child: Container(color: AppTokens.emerald),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressLabel({
    required String title,
    required String value,
    required Color indicatorColor,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: indicatorColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppTokens.space4),
        Text(
          '$title: ',
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontFamilyFallback: AppTypography.fontFamilyFallback,
            fontSize: AppTokens.fontSizeCaption,
            color: AppTokens.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontFamilyFallback: AppTypography.fontFamilyFallback,
            fontSize: AppTokens.fontSizeCaption,
            color: indicatorColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
