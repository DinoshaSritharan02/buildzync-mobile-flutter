import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../domain/models/active_project_models.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../providers/workspace_providers.dart';

/// Displays actionable owner review items (variations, payment claims, finish decisions,
/// and site inspection tasks) on the Project Overview tab.
class PendingOwnerActionsCard extends ConsumerWidget {
  final ActiveProjectModel project;

  const PendingOwnerActionsCard({super.key, required this.project});

  static final NumberFormat _wholeLkrFormat = NumberFormat('#,##0', 'en_US');

  String _formatWholeLkr(int minorUnits) {
    final rupees = (minorUnits.abs() / 100.0).round();
    return 'LKR ${_wholeLkrFormat.format(rupees)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final variationsAsync = ref.watch(workspaceVariationsProvider(project.id));
    final claimsAsync = ref.watch(workspaceClaimsProvider(project.id));
    final decisionsAsync = ref.watch(workspaceDecisionsProvider(project.id));

    final items = <_OwnerPendingActionItem>[];

    final variations = variationsAsync.asData?.value ?? const [];
    for (final v in variations) {
      if (v.status.isPendingDecision || v.status.isInReview) {
        final impact = v.assessedCostImpactCents != null
            ? ' · ${_formatWholeLkr(v.assessedCostImpactCents!)} impact'
            : '';
        items.add(
          _OwnerPendingActionItem(
            title: v.title.toLowerCase().startsWith('approve')
                ? v.title
                : 'Approve ${v.title}',
            subtitle: '${v.workItem}$impact',
            icon: Icons.layers_outlined,
            iconColor: const Color(0xFF2563EB),
            iconBg: const Color(0xFFEFF6FF),
            routePath: '/project/${project.id}/actions/variations/${v.id}',
          ),
        );
      }
    }

    final claims = claimsAsync.asData?.value ?? const [];
    for (final c in claims) {
      if (c.status.isPending) {
        final ct = c.claimType.toLowerCase();
        final label = ct == 'materialadvance'
            ? 'Material Payment ${c.claimNumber}'
            : (ct == 'labourdraw' || ct == 'laboursalary')
                ? 'Salary Payment ${c.claimNumber}'
                : (c.variationAmountCents > 0 && c.plannedAmountCents == 0)
                    ? 'Variation Payment ${c.claimNumber}'
                    : 'Review Payment ${c.claimNumber}';
        items.add(
          _OwnerPendingActionItem(
            title: label,
            subtitle: '${c.milestoneTitle} · ${_formatWholeLkr(c.claimAmountCents)}',
            icon: Icons.payments_outlined,
            iconColor: const Color(0xFF10B981),
            iconBg: const Color(0xFFECFDF5),
            routePath: '/project/${project.id}/finance/claim/${c.id}',
          ),
        );
      }
    }

    final decisions = decisionsAsync.asData?.value ?? const [];
    for (final d in decisions) {
      if (d.status.isPending) {
        items.add(
          _OwnerPendingActionItem(
            title: 'Review ${d.title}',
            subtitle: '${d.workItem} · ${d.category}',
            icon: Icons.palette_outlined,
            iconColor: const Color(0xFFD97706),
            iconBg: const Color(0xFFFEF3C7),
            routePath: '/project/${project.id}/actions/decisions/${d.id}',
          ),
        );
      }
    }

    for (final ms in project.milestones) {
      if (ms.pendingOwnerReviewCount > 0) {
        final count = ms.pendingOwnerReviewCount;
        items.add(
          _OwnerPendingActionItem(
            title: 'Verify ${ms.title}',
            subtitle: '$count task${count == 1 ? '' : 's'} awaiting photo review',
            icon: Icons.fact_check_outlined,
            iconColor: AppTokens.constructionOrange,
            iconBg: const Color(0xFFFFF7ED),
            routePath: '/workspace/${project.id}/progress/${ms.id}',
          ),
        );
      }
    }

    final hasPending = items.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pending Owner Actions',
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.navyPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: hasPending
                      ? const Color(0xFFFFEDD5)
                      : const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${items.length} Pending',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: hasPending
                        ? const Color(0xFFEA580C)
                        : const Color(0xFF059669),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Text(
                'All owner approvals and reviews are up to date.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppTokens.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          else
            ...items.asMap().entries.map((entry) {
              final isLast = entry.key == items.length - 1;
              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                child: _buildActionRow(context, entry.value),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildActionRow(BuildContext context, _OwnerPendingActionItem item) {
    return Material(
      color: AppTokens.surfaceWhite,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => context.push(item.routePath),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: item.iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.icon, color: item.iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTokens.navyPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTokens.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Review',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerPendingActionItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String routePath;

  const _OwnerPendingActionItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.routePath,
  });
}
