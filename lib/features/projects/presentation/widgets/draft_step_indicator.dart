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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _step(1, 'Basic Details'),
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              color: AppColors.primary,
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
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active || done ? AppColors.primary : const Color(0xFFE2E8F0),
            shape: BoxShape.circle,
          ),
          child: done
              ? const Icon(Icons.check, size: 15, color: Colors.white)
              : Text(
                  '$step',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : AppColors.textSecondary,
                  ),
                ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? AppColors.navy : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
