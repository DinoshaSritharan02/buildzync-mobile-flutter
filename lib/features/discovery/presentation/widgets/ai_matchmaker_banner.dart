import 'package:flutter/material.dart';
import '../../domain/models/contractor.dart';

const Color kAiAccent = Color(0xFF4F46E5);
const Color kAiSurface = Color(0xFFEEF2FF);
const Color kAiBorder = Color(0xFFC7D2FE);

class AiCoPilotBadge extends StatelessWidget {
  final String label;
  final bool compact;

  const AiCoPilotBadge({
    super.key,
    this.label = 'AI Co-Pilot',
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: kAiSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kAiBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            size: compact ? 11 : 13,
            color: kAiAccent,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w700,
              color: kAiAccent,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }
}

class AiMatchmakerBanner extends StatelessWidget {
  final bool isEnabled;
  final String district;
  final int budgetMillions;
  final VoidCallback onToggle;
  final VoidCallback onConfigure;

  const AiMatchmakerBanner({
    super.key,
    required this.isEnabled,
    required this.district,
    required this.budgetMillions,
    required this.onToggle,
    required this.onConfigure,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: isEnabled ? kAiSurface : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isEnabled ? kAiBorder : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            size: 18,
            color: isEnabled ? kAiAccent : const Color(0xFF94A3B8),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEnabled ? 'AI Matchmaker Active' : 'AI Smart Contractor Match',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isEnabled ? kAiAccent : const Color(0xFF0F172A),
                    fontFamily: 'Inter',
                  ),
                ),
                Text(
                  isEnabled
                      ? '$district · ~LKR ${budgetMillions}M target'
                      : 'Rank firms by CIDA fit, location & on-time history',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    fontFamily: 'Inter',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (isEnabled)
            TextButton(
              onPressed: onConfigure,
              style: TextButton.styleFrom(
                foregroundColor: kAiAccent,
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Tune',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                ),
              ),
            ),
          Switch.adaptive(
            value: isEnabled,
            activeTrackColor: kAiAccent,
            onChanged: (_) => onToggle(),
          ),
        ],
      ),
    );
  }
}

class AiMatchReasonStrip extends StatelessWidget {
  final ContractorAiMatch match;

  const AiMatchReasonStrip({super.key, required this.match});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kAiSurface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kAiBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AiCoPilotBadge(label: 'Matchmaker', compact: true),
              const SizedBox(width: 8),
              Text(
                '${match.matchPercent}% Compatibility',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: kAiAccent,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...match.reasons.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('✓ ',
                      style: TextStyle(
                          color: kAiAccent,
                          fontWeight: FontWeight.w900,
                          fontSize: 11)),
                  Expanded(
                    child: Text(
                      r,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF334155),
                        height: 1.3,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (match.watchOut != null) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('⚠ ',
                    style: TextStyle(
                        color: Color(0xFFD97706),
                        fontWeight: FontWeight.w900,
                        fontSize: 11)),
                Expanded(
                  child: Text(
                    match.watchOut!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFB45309),
                      fontStyle: FontStyle.italic,
                      fontFamily: 'Inter',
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
