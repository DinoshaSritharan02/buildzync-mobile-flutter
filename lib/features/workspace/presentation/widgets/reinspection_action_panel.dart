import 'package:flutter/material.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Action panel displayed on a published task card when Contractor PM has republished
/// rectified evidence and the task is awaiting Project Owner reinspection.
class ReinspectionActionPanel extends StatelessWidget {
  final int currentVersion;
  final bool isLoading;
  final bool isStale;
  final VoidCallback onCompareEvidence;
  final VoidCallback onAcceptReinspection;
  final VoidCallback onFlagFurtherIssue;
  final VoidCallback? onRefreshStale;

  const ReinspectionActionPanel({
    super.key,
    required this.currentVersion,
    required this.isLoading,
    this.isStale = false,
    required this.onCompareEvidence,
    required this.onAcceptReinspection,
    required this.onFlagFurtherIssue,
    this.onRefreshStale,
  });

  @override
  Widget build(BuildContext context) {
    if (isStale) {
      return Container(
        margin: const EdgeInsets.only(top: AppTokens.space12),
        padding: const EdgeInsets.all(AppTokens.space12),
        decoration: BoxDecoration(
          color: AppTokens.amberLight,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppTokens.amberDark),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppTokens.amberDark, size: 20),
                SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    'Stale Revision Detected',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.amberDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space4),
            const Text(
              'A newer evidence revision was published while viewing. Please refresh before deciding.',
              style: TextStyle(
                fontSize: 12,
                color: AppTokens.textPrimary,
              ),
            ),
            const SizedBox(height: AppTokens.space8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onRefreshStale,
                icon: const Icon(Icons.refresh, size: 17, color: Colors.white),
                label: const Text(
                  'Refresh to Latest Revision',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  backgroundColor: AppTokens.amberDark,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd + 2),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: AppTokens.space12),
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.constructionOrangeLight.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: AppTokens.constructionOrange.withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner Heading
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppTokens.constructionOrange,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.rate_review,
                  size: 14,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  'Reinspection Required — Revision v$currentVersion',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.navyDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          const Text(
            'Contractor PM published rectified photo evidence. Please inspect and confirm quality.',
            style: TextStyle(
              fontSize: 12,
              color: AppTokens.textSecondary,
            ),
          ),
          const SizedBox(height: AppTokens.space12),

          // Compare Evidence Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isLoading ? null : onCompareEvidence,
              icon: const Icon(Icons.compare, size: 17, color: AppTokens.navyPrimary),
              label: const Text(
                'Compare with Previous Evidence',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTokens.navyPrimary,
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                side: const BorderSide(color: AppTokens.navyPrimary),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd + 2),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space8),

          // Decision Actions Row
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Accept Work Button
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : onAcceptReinspection,
                    icon: isLoading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline, size: 17, color: Colors.white),
                    label: Text(
                      isLoading ? 'Processing...' : 'Accept Corrected Work',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      backgroundColor: AppTokens.emeraldDark,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd + 2),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space8),

                // Flag Further Issue Button
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: isLoading ? null : onFlagFurtherIssue,
                    icon: const Icon(Icons.flag_outlined, size: 17, color: AppTokens.dangerRed),
                    label: const Text(
                      'Flag Issue',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.dangerRed,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      side: const BorderSide(color: AppTokens.dangerRed),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd + 2),
                      ),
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
