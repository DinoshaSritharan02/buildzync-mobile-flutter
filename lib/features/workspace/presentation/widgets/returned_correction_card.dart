import 'package:flutter/material.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Card displayed when Contractor PM has returned a corrective submission to the
/// site supervisor for internal rework, preventing false Owner acceptance.
class ReturnedCorrectionCard extends StatelessWidget {
  final String? returnReason;

  const ReturnedCorrectionCard({
    super.key,
    this.returnReason,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppTokens.space12),
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.amberLight.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.amberDark.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppTokens.amberDark,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.assignment_return_outlined,
                  size: 14,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              const Expanded(
                child: Text(
                  'Correction Returned for Internal Rework',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.amberDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space6),
          const Text(
            'Contractor PM returned supervisor evidence for further site rectification. Awaiting new published revision.',
            style: TextStyle(
              fontSize: 11.5,
              color: AppTokens.textSecondary,
              height: 1.3,
            ),
          ),
          if (returnReason != null && returnReason!.isNotEmpty) ...[
            const SizedBox(height: AppTokens.space6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTokens.space8),
              decoration: BoxDecoration(
                color: AppTokens.surfaceWhite,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                border: Border.all(color: AppTokens.borderLight),
              ),
              child: Text(
                'PM Guidance: $returnReason',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontStyle: FontStyle.italic,
                  color: AppTokens.textPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
