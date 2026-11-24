import 'package:flutter/material.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../domain/models/ai_quotation_analysis.dart';

const Color _kAiAccent = Color(0xFF4F46E5);
const Color _kAiSurface = Color(0xFFEEF2FF);
const Color _kAiBorder = Color(0xFFC7D2FE);

/// AI Quotation Comparator Summary Card for OWN-SCR-015 (QuotationInboxScreen).
/// Matches the approved Second Brain prototype presentation.
class AiQuotationComparatorCard extends StatelessWidget {
  final AiQuotationComparisonSummary summary;
  final int bidsScannedCount;
  final void Function(String quoteId)? onInspectTopPick;

  const AiQuotationComparatorCard({
    super.key,
    required this.summary,
    required this.bidsScannedCount,
    this.onInspectTopPick,
  });

  @override
  Widget build(BuildContext context) {
    if (bidsScannedCount == 0) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kAiBorder, width: 1.3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x084F46E5),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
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
                      'AI Bid Intelligence',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _kAiAccent,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$bidsScannedCount ${bidsScannedCount == 1 ? 'Bid' : 'Bids'} Scanned',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            summary.summaryText,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          ...summary.comparisonHighlights.map(
            (line) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '• ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _kAiAccent,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      line,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (summary.recommendedInspectFirstId.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                const Text(
                  'Advisory only — Owner controls final bid selection.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                TextButton(
                  onPressed: onInspectTopPick != null
                      ? () => onInspectTopPick!(summary.recommendedInspectFirstId)
                      : null,
                  style: TextButton.styleFrom(
                    foregroundColor: _kAiAccent,
                    backgroundColor: _kAiSurface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Inspect Top Pick →',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
