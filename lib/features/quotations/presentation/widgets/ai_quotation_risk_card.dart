import 'package:flutter/material.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../domain/models/ai_quotation_analysis.dart';

const Color _kAiAccent = Color(0xFF4F46E5);
const Color _kAiSurface = Color(0xFFEEF2FF);
const Color _kAiBorder = Color(0xFFC7D2FE);

/// Detailed AI Risk & Hidden-Cost Analysis Card for OWN-SCR-016 (QuotationDetailScreen).
/// Matches the approved Second Brain prototype presentation.
class AiQuotationRiskCard extends StatelessWidget {
  final AiQuotationAnalysis analysis;

  const AiQuotationRiskCard({super.key, required this.analysis});

  @override
  Widget build(BuildContext context) {
    final Color riskColor;
    final Color riskBg;
    final String riskLabel;
    switch (analysis.riskLevel) {
      case AiRiskLevel.low:
        riskColor = AppColors.success;
        riskBg = AppColors.successLight;
        riskLabel = 'Low Hidden-Cost Risk';
        break;
      case AiRiskLevel.medium:
        riskColor = AppColors.warning;
        riskBg = AppColors.warningLight;
        riskLabel = 'Medium Clarification Needed';
        break;
      case AiRiskLevel.high:
        riskColor = AppColors.error;
        riskBg = AppColors.errorLight;
        riskLabel = 'High Pricing Gap Risk';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kAiBorder, width: 1.3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x064F46E5),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kAiSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _kAiBorder),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 13,
                        color: _kAiAccent,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'AI Bid Audit',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _kAiAccent,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: riskBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$riskLabel · ${analysis.completenessScore}%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: riskColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            analysis.summaryText,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              height: 1.35,
            ),
          ),
          if (analysis.riskAlerts.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...analysis.riskAlerts.map(
              (alert) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 15,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        alert,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (analysis.positivePoints.isNotEmpty) ...[
            const SizedBox(height: 6),
            ...analysis.positivePoints.map(
              (positive) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 15,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        positive,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (analysis.attachmentNotes != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Text(
                analysis.attachmentNotes!,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
