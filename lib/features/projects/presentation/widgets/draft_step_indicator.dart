import 'package:flutter/material.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_typography.dart';

/// 3-Step Wizard Navigation Indicator for Project Creation (M2-06 / OWN-SCR-010 to 012).
class DraftStepIndicator extends StatelessWidget {
  final int currentStep; // 1, 2, or 3

  const DraftStepIndicator({
    super.key,
    required this.currentStep,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          _buildStep(
            stepNumber: 1,
            title: '1. Basic & Scope',
            isActive: currentStep == 1,
            isCompleted: currentStep > 1,
          ),
          _buildDivider(isPassed: currentStep > 1),
          _buildStep(
            stepNumber: 2,
            title: '2. Budget & Time',
            isActive: currentStep == 2,
            isCompleted: currentStep > 2,
          ),
          _buildDivider(isPassed: currentStep > 2),
          _buildStep(
            stepNumber: 3,
            title: '3. Readiness',
            isActive: currentStep == 3,
            isCompleted: false,
          ),
        ],
      ),
    );
  }

  Widget _buildStep({
    required int stepNumber,
    required String title,
    required bool isActive,
    required bool isCompleted,
  }) {
    Color circleColor;
    Color textColor;
    Widget iconWidget;

    if (isCompleted) {
      circleColor = AppColors.success;
      textColor = Colors.white;
      iconWidget = const Icon(Icons.check, size: 14, color: Colors.white);
    } else if (isActive) {
      circleColor = AppColors.primary;
      textColor = AppColors.primary;
      iconWidget = Text(
        '$stepNumber',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      );
    } else {
      circleColor = const Color(0xFF334155);
      textColor = AppColors.textMuted;
      iconWidget = Text(
        '$stepNumber',
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: iconWidget,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              title,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: AppTypography.fontSizeMicro,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: textColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider({required bool isPassed}) {
    return Container(
      width: 14,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: isPassed ? AppColors.success : const Color(0xFF334155),
    );
  }
}
