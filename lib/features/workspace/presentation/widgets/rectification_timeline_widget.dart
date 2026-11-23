import 'package:flutter/material.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../domain/models/rectification_history_entry.dart';

/// Widget displaying a chronological timeline of task-linked rectification events.
/// Strictly excludes private supervisor drafts and internal contractor pricing/labor.
class RectificationTimelineWidget extends StatefulWidget {
  final List<RectificationHistoryEntry> entries;
  final bool initialExpanded;

  const RectificationTimelineWidget({
    super.key,
    required this.entries,
    this.initialExpanded = false,
  });

  @override
  State<RectificationTimelineWidget> createState() => _RectificationTimelineWidgetState();
}

class _RectificationTimelineWidgetState extends State<RectificationTimelineWidget> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initialExpanded;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceSecondary.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Expand / Collapse Header
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12,
                vertical: AppTokens.space8,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.history,
                    size: 18,
                    color: AppTokens.navyPrimary,
                  ),
                  const SizedBox(width: AppTokens.space8),
                  const Text(
                    'Rectification History',
                    style: TextStyle(
                      fontSize: AppTokens.fontSizeCaption,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.navyPrimary,
                    ),
                  ),
                  const SizedBox(width: AppTokens.space6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTokens.borderLight,
                      borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                    ),
                    child: Text(
                      '${widget.entries.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.navyDark,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    size: 20,
                    color: AppTokens.textSecondary,
                  ),
                ],
              ),
            ),
          ),

          // Timeline Content
          if (_isExpanded) ...[
            const Divider(height: 1, color: AppTokens.borderLight),
            Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: Column(
                children: List.generate(widget.entries.length, (index) {
                  final entry = widget.entries[index];
                  final isLast = index == widget.entries.length - 1;
                  return _buildTimelineItem(entry, isLast);
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineItem(RectificationHistoryEntry entry, bool isLast) {
    final config = _getEventConfig(entry.eventType);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator & connecting vertical line
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: config.backgroundColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: config.iconColor, width: 1.5),
                ),
                child: Icon(
                  config.icon,
                  size: 13,
                  color: config.iconColor,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: AppTokens.borderMedium,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppTokens.space12),

          // Event Details
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppTokens.space12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title and Actor Pill
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppTokens.space6,
                    runSpacing: 2,
                    children: [
                      Text(
                        entry.displayTitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.navyDark,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: config.backgroundColor,
                          borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                        ),
                        child: Text(
                          entry.actorRole,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: config.iconColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),

                  // Timestamp
                  Text(
                    _formatTimestamp(entry.timestamp),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTokens.textSecondary,
                    ),
                  ),

                  // Event Note Container
                  if (entry.note != null && entry.note!.isNotEmpty) ...[
                    const SizedBox(height: AppTokens.space4),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppTokens.space8),
                      decoration: BoxDecoration(
                        color: AppTokens.surfaceWhite,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                        border: Border.all(color: AppTokens.borderLight),
                      ),
                      child: Text(
                        entry.note!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.textPrimary,
                          height: 1.3,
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
    );
  }

  _EventVisualConfig _getEventConfig(RectificationEventType type) {
    switch (type) {
      case RectificationEventType.originalPublished:
        return const _EventVisualConfig(
          icon: Icons.cloud_upload_outlined,
          iconColor: AppTokens.infoBlue,
          backgroundColor: AppTokens.infoBlueLight,
        );
      case RectificationEventType.issueFlagged:
      case RectificationEventType.furtherIssueFlagged:
        return const _EventVisualConfig(
          icon: Icons.flag_outlined,
          iconColor: AppTokens.dangerRed,
          backgroundColor: AppTokens.dangerRedLight,
        );
      case RectificationEventType.correctionSubmitted:
        return const _EventVisualConfig(
          icon: Icons.build_outlined,
          iconColor: AppTokens.constructionOrange,
          backgroundColor: AppTokens.constructionOrangeLight,
        );
      case RectificationEventType.returnedForCorrection:
        return const _EventVisualConfig(
          icon: Icons.assignment_return_outlined,
          iconColor: AppTokens.amberDark,
          backgroundColor: AppTokens.amberLight,
        );
      case RectificationEventType.republished:
        return const _EventVisualConfig(
          icon: Icons.published_with_changes,
          iconColor: AppTokens.infoBlue,
          backgroundColor: AppTokens.infoBlueLight,
        );
      case RectificationEventType.reinspected:
        return const _EventVisualConfig(
          icon: Icons.find_in_page_outlined,
          iconColor: AppTokens.navyPrimary,
          backgroundColor: AppTokens.surfaceSecondary,
        );
      case RectificationEventType.accepted:
        return const _EventVisualConfig(
          icon: Icons.check_circle_outline,
          iconColor: AppTokens.emeraldDark,
          backgroundColor: AppTokens.emeraldLight,
        );
    }
  }

  String _formatTimestamp(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = _monthName(dt.month);
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month $year, $hour:$minute';
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return (month >= 1 && month <= 12) ? months[month - 1] : '';
  }
}

class _EventVisualConfig {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;

  const _EventVisualConfig({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
  });
}
