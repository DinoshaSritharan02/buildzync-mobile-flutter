import 'package:flutter/material.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../domain/models/owner_quotation.dart';

/// Horizontally scrollable Side-by-Side Comparison Matrix Table for OWN-SCR-015.
/// Matches the approved Second Brain prototype presentation.
class QuotationComparisonTable extends StatelessWidget {
  final List<OwnerQuotation> quotes;
  final void Function(String quoteId) onInspectQuote;
  final void Function(OwnerQuotation quote) onSelectBid;
  final bool isSelectLocked;

  const QuotationComparisonTable({
    super.key,
    required this.quotes,
    required this.onInspectQuote,
    required this.onSelectBid,
    this.isSelectLocked = false,
  });

  @override
  Widget build(BuildContext context) {
    if (quotes.isEmpty) return const SizedBox.shrink();

    // Find lowest total bid
    int lowestTotal = quotes.first.totalAmountMinorUnits;
    for (final q in quotes) {
      if (q.totalAmountMinorUnits < lowestTotal) {
        lowestTotal = q.totalAmountMinorUnits;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.compare_arrows_rounded,
                color: AppColors.navy,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Side-by-Side Comparison Matrix',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.blueLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${quotes.length} Bids',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 22,
              headingRowColor: WidgetStateProperty.all(
                const Color(0xFFF8FAFC),
              ),
              columns: [
                const DataColumn(
                  label: Text(
                    'Evaluation Metric',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                ...quotes.map(
                  (q) => DataColumn(
                    label: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          q.contractorName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          q.contractorGrade,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              rows: [
                // Row 1: Total Quoted Amount
                DataRow(
                  cells: [
                    const DataCell(
                      Text(
                        'Total Bid (LKR)',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    ...quotes.map((q) {
                      final isLowest = q.totalAmountMinorUnits == lowestTotal;
                      return DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              Formatters.formatLkr(q.totalAmountMinorUnits),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: isLowest ? AppColors.success : AppColors.primary,
                              ),
                            ),
                            if (isLowest) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.successLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Lowest',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                ),

                // Row 2: Duration
                DataRow(
                  cells: [
                    const DataCell(Text('Execution Duration')),
                    ...quotes.map(
                      (q) => DataCell(Text('${q.durationMonths} Months')),
                    ),
                  ],
                ),

                // Row 3: Proposed Start Date
                DataRow(
                  cells: [
                    const DataCell(Text('Proposed Start Date')),
                    ...quotes.map(
                      (q) => DataCell(
                        Text(Formatters.formatDateShort(q.proposedStartDate)),
                      ),
                    ),
                  ],
                ),

                // Row 4: Estimated Handover Date
                DataRow(
                  cells: [
                    const DataCell(Text('Estimated Handover')),
                    ...quotes.map(
                      (q) => DataCell(
                        Text(Formatters.formatDateShort(q.proposedEndDate)),
                      ),
                    ),
                  ],
                ),

                // Row 5: Bid Validity Until
                DataRow(
                  cells: [
                    const DataCell(Text('Bid Validity Until')),
                    ...quotes.map(
                      (q) => DataCell(
                        Text(Formatters.formatDateShort(q.validityDate)),
                      ),
                    ),
                  ],
                ),

                // Row 6: Version
                DataRow(
                  cells: [
                    const DataCell(Text('Quotation Version')),
                    ...quotes.map(
                      (q) => DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'v${q.version}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Row 7: Unpriced BOQ Scope
                DataRow(
                  cells: [
                    const DataCell(Text('BOQ Completeness')),
                    ...quotes.map((q) {
                      final unpriced = q.unpricedLineItemsCount;
                      if (unpriced == 0) {
                        return const DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 14,
                                color: AppColors.success,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Fully Priced',
                                style: TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        );
                      } else {
                        return DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                size: 14,
                                color: AppColors.error,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$unpriced Unpriced',
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                    }),
                  ],
                ),

                // Row 8: Supporting Attachments
                DataRow(
                  cells: [
                    const DataCell(Text('Quotation Attachments')),
                    ...quotes.map(
                      (q) => DataCell(
                        Text(
                          '${q.attachments.length} ${q.attachments.length == 1 ? 'Doc' : 'Docs'}',
                        ),
                      ),
                    ),
                  ],
                ),

                // Row 9: Quick Actions
                DataRow(
                  cells: [
                    const DataCell(
                      Text(
                        'Actions',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    ...quotes.map(
                      (q) => DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(90, 32),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => onInspectQuote(q.id),
                              child: const Text(
                                'Inspect',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            if (!isSelectLocked && q.status != QuotationStatus.rejected) ...[
                              const SizedBox(width: 6),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(80, 32),
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () => onSelectBid(q),
                                child: const Text(
                                  'Select',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
