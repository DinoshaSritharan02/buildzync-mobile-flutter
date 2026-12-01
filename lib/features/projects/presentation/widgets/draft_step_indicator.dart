import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context);
    final compact = MediaQuery.sizeOf(context).width < 430;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
      ),
      child: Row(
        children: [
          _buildStep(
            stepNumber: 1,
            title: l10n?.projectStepBasicScope ?? (compact ? 'Scope' : '1. Basic & Scope'),
            isActive: currentStep == 1,
            isCompleted: currentStep > 1,
          ),
          _buildDivider(isPassed: currentStep > 1),
          _buildStep(
            stepNumber: 2,
            title: l10n?.projectStepBudgetTime ?? (compact ? 'Budget' : '2. Budget & Time'),
            isActive: currentStep == 2,
            isCompleted: currentStep > 2,
          ),
          _buildDivider(isPassed: currentStep > 2),
          _buildStep(
            stepNumber: 3,
            title: l10n?.projectStepReadiness ?? (compact ? 'Review' : '3. Readiness'),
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
      iconWidget = const Icon(Icons.check, size: 15, color: Colors.white);
    } else if (isActive) {
      circleColor = AppColors.primary;
      textColor = const Color(0xFFFF8A1F);
      iconWidget = Text(
        '$stepNumber',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      );
    } else {
      circleColor = const Color(0xFF334155);
      textColor = const Color(0xFF94A3B8);
      iconWidget = Text(
        '$stepNumber',
        style: const TextStyle(
          color: Color(0xFFCBD5E1),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: iconWidget,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              title,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 13.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                color: textColor,
                letterSpacing: 0.1,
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
