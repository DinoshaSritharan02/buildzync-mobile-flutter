import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Financial Health Overview KPI Card (OWN-SCR-018)
/// Displays Approved Contract, Verified Paid, and Remaining Balance
/// using strict integer minor units (LKR cents).
class FinancialKpiCard extends StatelessWidget {
  final int contractAmountMinorUnits;
  final int paidAmountMinorUnits;
  final VoidCallback? onDetailsTap;

  const FinancialKpiCard({
    super.key,
    required this.contractAmountMinorUnits,
    required this.paidAmountMinorUnits,
    this.onDetailsTap,
  });

  @override
  Widget build(BuildContext context) {
    final remainingMinorUnits =
        (contractAmountMinorUnits - paidAmountMinorUnits).clamp(
          0,
          contractAmountMinorUnits,
        );
    final paidFraction = contractAmountMinorUnits > 0
        ? (paidAmountMinorUnits / contractAmountMinorUnits).clamp(0.0, 1.0)
        : 0.0;
    final paidPercent = (paidFraction * 100).toStringAsFixed(1);

    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight),
        boxShadow: AppTokens.shadowSm,
      ),
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                    color: AppTokens.navyPrimary,
                  ),
                  SizedBox(width: AppTokens.space8),
                  Flexible(
                    child: Text(
                      'Financial Health',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (onDetailsTap != null)
                InkWell(
                  onTap: onDetailsTap,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppTokens.space8,
                      vertical: AppTokens.space4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Finance Tab',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTokens.infoBlue,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 10,
                          color: AppTokens.infoBlue,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),

          // Full amounts stay readable at mobile widths.
          Column(
            children: [
              _buildMetricRow(
                label: 'Approved Contract',
                value: Formatters.formatLkr(contractAmountMinorUnits),
                color: AppTokens.textPrimary,
              ),
              const SizedBox(height: AppTokens.space8),
              _buildMetricRow(
                label: 'Verified Paid',
                value: Formatters.formatLkr(paidAmountMinorUnits),
                color: AppTokens.emeraldDark,
              ),
              const SizedBox(height: AppTokens.space8),
              _buildMetricRow(
                label: 'Remaining Balance',
                value: Formatters.formatLkr(remainingMinorUnits),
                color: AppTokens.infoBlue,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),

          // Paid Progress Bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space2,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Disbursement: $paidPercent% of baseline',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '${Formatters.formatLkrCompact(paidAmountMinorUnits)} of ${Formatters.formatLkrCompact(contractAmountMinorUnits)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTokens.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space6),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                child: LinearProgressIndicator(
                  value: paidFraction,
                  minHeight: 6,
                  backgroundColor: AppTokens.surfaceSecondary,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTokens.emerald,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          const Text(
            'Pending payments are not included in the verified total.',
            style: TextStyle(fontSize: 13, color: AppTokens.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space12,
        vertical: AppTokens.space12,
      ),
      decoration: BoxDecoration(
        color: AppTokens.backgroundLight,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppTokens.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            softWrap: true,
          ),
        ],
      ),
    );
  }
}
