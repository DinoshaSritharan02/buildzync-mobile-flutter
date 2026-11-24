import 'package:flutter/material.dart';
import '../../../../shared/theme/app_colors.dart';

const Color _kAiAccent = Color(0xFF4F46E5);
const Color _kAiSurface = Color(0xFFEEF2FF);
const Color _kAiBorder = Color(0xFFC7D2FE);

/// AI Suggestion Question chips bar that pre-fills the clarification input on tap.
/// Aligned with OWN-SCR-016 and OWN-UC-046.
class AiClarificationSuggestionsBar extends StatelessWidget {
  final List<String> suggestions;
  final void Function(String question) onSelectQuestion;

  const AiClarificationSuggestionsBar({
    super.key,
    required this.suggestions,
    required this.onSelectQuestion,
  });

  @override
  Widget build(BuildContext context) {
    if (suggestions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, size: 13, color: _kAiAccent),
            SizedBox(width: 5),
            Expanded(
              child: Text(
                'AI Suggested Questions (tap to draft):',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _kAiAccent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: suggestions.map((q) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () => onSelectQuestion(q),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 260),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _kAiSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _kAiBorder),
                    ),
                    child: Text(
                      q,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy,
                        height: 1.25,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
