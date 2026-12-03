import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';

/// The intake has two editable steps; readiness is its own summary page.
class DraftStepIndicator extends StatelessWidget {
  const DraftStepIndicator({super.key, required this.currentStep});
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    if (currentStep > 2) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _step(1, 'Basic Details'),
          Expanded(
            child: Container(
              height: 2,
              color: currentStep == 2
                  ? AppColors.primary
                  : const Color(0xFFE5E7EB),
            ),
          ),
          _step(2, 'Financials'),
        ],
      ),
    );
  }

  Widget _step(int step, String label) {
    final active = currentStep == step;
    final done = currentStep > step;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active || done ? AppColors.primary : const Color(0xFFE9EDF2),
            shape: BoxShape.circle,
          ),
          child: done
              ? const Icon(Icons.check, size: 13, color: Colors.white)
              : Text(
                  '$step',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : AppColors.textMuted,
                  ),
                ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            color: active ? AppColors.navy : AppColors.textMuted,
          ),
        ),
        const SizedBox(width: 5),
      ],
    );
  }
}
