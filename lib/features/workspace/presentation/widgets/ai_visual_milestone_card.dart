import 'package:flutter/material.dart';

import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Embedded AI Visual Milestone Pre-Check Presentation Widget (M5-12 / M5-09)
/// Matches prototype `AiVisualMilestoneCard`.
///
/// NOTE: Purely advisory aid. Does not certify structural integrity and cannot
/// automatically accept work. Final acceptance authority remains exclusively with the Project Owner.
class AiVisualMilestoneCard extends StatelessWidget {
  final ActiveMilestoneModel milestone;
  final int photoCount;
  final int approvedTasksCount;
  final int totalTasksCount;

  const AiVisualMilestoneCard({
    super.key,
    required this.milestone,
    required this.photoCount,
    required this.approvedTasksCount,
    required this.totalTasksCount,
  });

  @override
  Widget build(BuildContext context) {
    final aiCheck = milestone.aiCheck ??
        AiPhotoCheckModel(
          readinessScore: photoCount > 0 ? 82 : 40,
          summary: 'Automated photographic readiness pre-check based on $photoCount uploaded site photos.',
          checkItems: [
            AiInspectionItem(
              category: 'Rebar Spacing & Cover',
              observation: 'Reinforcement bar pitch and spacing visually detected within tolerance.',
              passed: photoCount > 0,
            ),
            AiInspectionItem(
              category: 'Formwork & Shuttering',
              observation: 'Support scaffolding and vertical props detected in place.',
              passed: photoCount > 1,
            ),
            AiInspectionItem(
              category: 'Conduits & Wall Chasing',
              observation: 'Electrical rough-in conduits visible across partition lines.',
              passed: false,
            ),
            AiInspectionItem(
              category: 'Site Safety & PPE Clearances',
              observation: 'Perimeter caution tape and safety helmets detected on site personnel.',
              passed: true,
            ),
          ],
        );

    final scoreColor = aiCheck.readinessScore >= 80
        ? AppTokens.infoBlue
        : (aiCheck.readinessScore >= 50 ? AppTokens.amberDark : AppTokens.dangerRed);

    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.infoBlueLight.withValues(alpha: 0.6)),
        boxShadow: AppTokens.shadowSm,
      ),
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with AI Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppTokens.space6),
                    decoration: BoxDecoration(
                      color: AppTokens.infoBlueLight,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: AppTokens.infoBlue,
                    ),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  const Text(
                    'AI Visual Photo Pre-Check',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.navyPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space8,
                  vertical: AppTokens.space4,
                ),
                decoration: BoxDecoration(
                  color: AppTokens.infoBlueLight,
                  borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                  border: Border.all(color: AppTokens.infoBlue.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '${aiCheck.readinessScore}% Readiness',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: scoreColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),

          // Summary observation
          Text(
            aiCheck.summary,
            style: const TextStyle(
              fontSize: 12,
              color: AppTokens.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppTokens.space12),

          // 4 Visual Check Categories
          const Divider(height: 1, color: AppTokens.borderLight),
          const SizedBox(height: 10.0),
          const Text(
            'VISUAL CHECK CATEGORIES (ADVISORY)',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppTokens.textMuted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: AppTokens.space8),

          ...aiCheck.checkItems.map((item) => _buildCheckItemRow(item)),

          const SizedBox(height: AppTokens.space12),
          // Mandatory Advisory Disclaimer Box
          Container(
            padding: const EdgeInsets.all(10.0),
            decoration: BoxDecoration(
              color: AppTokens.surfaceSecondary,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppTokens.borderLight),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 14,
                  color: AppTokens.textMuted,
                ),
                const SizedBox(width: AppTokens.space6),
                Expanded(
                  child: Text(
                    aiCheck.disclaimer,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppTokens.textSecondary,
                      height: 1.3,
                      fontStyle: FontStyle.italic,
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

  Widget _buildCheckItemRow(AiInspectionItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            item.passed ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
            size: 14,
            color: item.passed ? AppTokens.emeraldDark : AppTokens.amberDark,
          ),
          const SizedBox(width: AppTokens.space6),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 11.5, color: AppTokens.textPrimary),
                children: [
                  TextSpan(
                    text: '${item.category}: ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(
                    text: item.observation,
                    style: const TextStyle(color: AppTokens.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

