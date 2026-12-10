import 'package:flutter/material.dart';

import '../../domain/models/active_project_models.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Compact horizontal milestone stepper card matching the prototype Project Overview.
class MilestoneSequenceCard extends StatelessWidget {
  final List<ActiveMilestoneModel> milestones;
  final ValueChanged<ActiveMilestoneModel>? onMilestoneTap;

  const MilestoneSequenceCard({
    super.key,
    required this.milestones,
    this.onMilestoneTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasFlagged = milestones.any(
      (m) => m.flaggedTasksCount > 0 || m.status == 'Blocked',
    );
    final allAccepted =
        milestones.isNotEmpty && milestones.every((m) => m.status == 'Accepted');

    final Color badgeBg;
    final Color badgeTextColor;
    final String badgeLabel;

    if (hasFlagged) {
      badgeBg = const Color(0xFFFEF2F2);
      badgeTextColor = const Color(0xFFDC2626);
      badgeLabel = 'Issues Flagged';
    } else if (allAccepted) {
      badgeBg = const Color(0xFFECFDF5);
      badgeTextColor = const Color(0xFF059669);
      badgeLabel = '✓ Completed';
    } else {
      badgeBg = const Color(0xFFECFDF5);
      badgeTextColor = const Color(0xFF059669);
      badgeLabel = '✓ On Track';
    }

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
                  'Milestone Sequence',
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
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (milestones.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No milestones scheduled yet.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppTokens.textSecondary,
                  ),
                ),
              ),
            )
          else if (milestones.length <= 4)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _buildStepperChildren(expandItems: true),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _buildStepperChildren(expandItems: false),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildStepperChildren({required bool expandItems}) {
    final children = <Widget>[];
    for (var i = 0; i < milestones.length; i++) {
      final ms = milestones[i];
      final node = _buildMilestoneNode(ms);
      children.add(
        expandItems
            ? Expanded(child: node)
            : SizedBox(width: 92, child: node),
      );

      if (i < milestones.length - 1) {
        final next = milestones[i + 1];
        final Color lineColor;
        if (next.status == 'Accepted') {
          lineColor = const Color(0xFF10B981);
        } else if (ms.status == 'Accepted' &&
            (next.status == 'InProgress' || next.status == 'Reported')) {
          lineColor = AppTokens.constructionOrange;
        } else {
          lineColor = const Color(0xFFE2E8F0);
        }

        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 15),
            child: Container(
              width: 18,
              height: 2.5,
              decoration: BoxDecoration(
                color: lineColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        );
      }
    }
    return children;
  }

  Widget _buildMilestoneNode(ActiveMilestoneModel ms) {
    final isAccepted = ms.status == 'Accepted';
    final isInProgress = ms.status == 'InProgress' || ms.status == 'Reported';
    final isBlocked = ms.status == 'Blocked' || ms.flaggedTasksCount > 0;

    return InkWell(
      onTap: onMilestoneTap != null ? () => onMilestoneTap!(ms) : null,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isAccepted ? const Color(0xFF10B981) : Colors.white,
                border: isAccepted
                    ? null
                    : Border.all(
                        color: isBlocked
                            ? AppTokens.dangerRed
                            : isInProgress
                                ? const Color(0xFFCBD5E1)
                                : const Color(0xFFE2E8F0),
                        width: 1.5,
                      ),
              ),
              child: isAccepted
                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                  : isBlocked
                      ? const Icon(
                          Icons.priority_high_rounded,
                          size: 16,
                          color: AppTokens.dangerRed,
                        )
                      : null,
            ),
            const SizedBox(height: 8),
            Text(
              _shortMilestoneTitle(ms.title),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTokens.navyPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _statusText(ms.status),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: isBlocked
                    ? AppTokens.dangerRed
                    : AppTokens.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortMilestoneTitle(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return 'Stage';
    final beforeAmp = trimmed.split('&').first.trim();
    final lower = beforeAmp.toLowerCase();
    if (lower.contains('superstructure')) return 'Structure';
    if (lower.contains('finishing') || lower.contains('finishes')) {
      return 'Finishing';
    }
    if (lower.contains('foundation')) return 'Foundation';
    if (beforeAmp.length <= 14) return beforeAmp;
    return beforeAmp.split(RegExp(r'\s+')).first;
  }

  String _statusText(String status) {
    switch (status) {
      case 'Accepted':
        return 'Completed';
      case 'InProgress':
        return 'In Progress';
      case 'Reported':
        return 'Review';
      case 'Blocked':
        return 'Flagged';
      default:
        return 'Pending';
    }
  }
}
