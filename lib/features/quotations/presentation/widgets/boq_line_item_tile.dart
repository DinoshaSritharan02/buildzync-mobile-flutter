import 'package:flutter/material.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../domain/models/boq_line_item.dart';

/// Itemized BOQ Line Item Tile for OWN-SCR-016 (QuotationDetailScreen).
/// Accurately flags unpriced items without treating null amounts as zero.
class BoqLineItemTile extends StatelessWidget {
  final BoqLineItem item;

  const BoqLineItemTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final isUnpriced = item.isUnpriced;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isUnpriced ? const Color(0xFFFFF7ED) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUnpriced ? const Color(0xFFFDBA74) : AppColors.cardBorder,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isUnpriced
                      ? const Color(0xFFFFEDD5)
                      : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isUnpriced
                      ? Icons.warning_amber_rounded
                      : Icons.receipt_long_outlined,
                  size: 16,
                  color: isUnpriced ? const Color(0xFFEA580C) : AppColors.navy,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.navy,
                      ),
                    ),
                    if (item.category.isNotEmpty && item.category != 'General') ...[
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.category,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              isUnpriced
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Unpriced',
                        style: TextStyle(
                          color: AppColors.error,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    )
                  : Text(
                      Formatters.formatLkr(item.amountMinorUnits),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.navy,
                      ),
                    ),
            ],
          ),
          if (item.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.description,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
          if (item.quantity != null && item.unit != null) ...[
            const SizedBox(height: 4),
            Text(
              'Qty: ${item.quantity} ${item.unit}'
              '${item.unitPriceMinorUnits != null ? ' @ ${Formatters.formatLkr(item.unitPriceMinorUnits)}' : ''}',
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (item.scopeNotes != null && item.scopeNotes!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Note: ${item.scopeNotes}',
              style: const TextStyle(
                fontSize: 10.5,
                color: Color(0xFFC2410C),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
