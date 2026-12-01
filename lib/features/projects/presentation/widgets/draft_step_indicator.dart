import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_typography.dart';

/// Three-step project intake progress indicator.
class DraftStepIndicator extends StatelessWidget {
  final int currentStep;

  const DraftStepIndicator({super.key, required this.currentStep});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titles = [
      l10n?.projectStepBasicScope ?? 'Basic & Scope',
      l10n?.projectStepBudgetTime ?? 'Budget & Time',
      l10n?.projectStepReadiness ?? 'Readiness',
    ].map(_removeNumberPrefix).toList();

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      decoration: const BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _buildStepDot(1),
              _buildDivider(isPassed: currentStep > 1),
              _buildStepDot(2),
              _buildDivider(isPassed: currentStep > 2),
              _buildStepDot(3),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: List.generate(3, (index) {
              final step = index + 1;
              final active = currentStep == step;
              final completed = currentStep > step;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    titles[index],
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 12,
                      height: 1.15,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      color: active
                          ? const Color(0xFFFF8A1F)
                          : completed
                          ? Colors.white
                          : const Color(0xFFB8C4D3),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  String _removeNumberPrefix(String title) =>
      title.replaceFirst(RegExp(r'^\s*\d+\.\s*'), '');

  Widget _buildStepDot(int step) {
    final completed = currentStep > step;
    final active = currentStep == step;
    final color = completed
        ? AppColors.success
        : active
        ? AppColors.primary
        : const Color(0xFF334155);

    return SizedBox(
      width: 30,
      child: Center(
        child: Container(
          width: 27,
          height: 27,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: completed
              ? const Icon(Icons.check, size: 15, color: Colors.white)
              : Text(
                  '$step',
                  style: TextStyle(
                    color: active ? Colors.white : const Color(0xFFCBD5E1),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildDivider({required bool isPassed}) => Expanded(
    child: Container(
      height: 2,
      color: isPassed ? AppColors.success : const Color(0xFF334155),
    ),
  );
}
