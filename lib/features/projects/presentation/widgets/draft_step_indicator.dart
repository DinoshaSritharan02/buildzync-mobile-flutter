import 'package:flutter/material.dart';

import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/owner_ui_kit.dart';

/// The intake has two editable steps; readiness is its own summary page.
class DraftStepIndicator extends StatelessWidget {
  const DraftStepIndicator({super.key, required this.currentStep});
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    if (currentStep > 2) return const SizedBox.shrink();
    return BzSurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Flexible(child: _step(1, 'Basic Details')),
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: currentStep > 1
                    ? AppTokens.accentOrange
                    : AppTokens.borderLight,
                borderRadius: BorderRadius.circular(AppTokens.radiusFull),
              ),
            ),
          ),
          Flexible(child: _step(2, 'Financials')),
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
            color: active || done
                ? AppTokens.accentOrange
                : AppTokens.borderLight,
            shape: BoxShape.circle,
          ),
          child: done
              ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
              : Text(
                  '$step',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontFamilyFallback: AppTypography.fontFamilyFallback,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : AppTokens.textSecondary,
                  ),
                ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontFamilyFallback: AppTypography.fontFamilyFallback,
              fontSize: 14,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? AppTokens.navyDark : AppTokens.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
