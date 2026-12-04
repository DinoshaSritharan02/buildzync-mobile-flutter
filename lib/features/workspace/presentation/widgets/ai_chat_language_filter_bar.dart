import 'package:flutter/material.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Top Read-Language Filter Bar matching the prototype `AiChatLanguageFilterBar`.
/// Exposes 'Original', 'EN', 'தமிழ்', and 'සිංහල' filter chips for trilingual site communication.
class AiChatLanguageFilterBar extends StatelessWidget {
  final String activeLanguage;
  final ValueChanged<String> onLanguageChanged;

  const AiChatLanguageFilterBar({
    super.key,
    required this.activeLanguage,
    required this.onLanguageChanged,
  });

  static const List<_LangOption> _languages = [
    _LangOption(code: 'original', label: 'Original'),
    _LangOption(code: 'en', label: 'EN (English)'),
    _LangOption(code: 'ta', label: 'தமிழ் (Tamil)'),
    _LangOption(code: 'si', label: 'සිංහල (Sinhala)'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space16,
        vertical: AppTokens.space8,
      ),
      color: AppTokens.surfaceWhite,
      child: Row(
        children: [
          const Icon(Icons.translate, size: 16, color: AppTokens.textSecondary),
          const SizedBox(width: AppTokens.space8),
          const Text(
            'Read in:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTokens.textSecondary,
            ),
          ),
          const SizedBox(width: AppTokens.space8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _languages.map((lang) {
                  final isSelected = activeLanguage == lang.code;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      selected: isSelected,
                      label: Text(lang.label),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? AppTokens.surfaceWhite : AppTokens.navyPrimary,
                      ),
                      selectedColor: AppTokens.navyPrimary,
                      backgroundColor: AppTokens.backgroundLight,
                      side: BorderSide(
                        color: isSelected ? AppTokens.navyPrimary : AppTokens.borderLight,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => onLanguageChanged(lang.code),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LangOption {
  final String code;
  final String label;
  const _LangOption({required this.code, required this.label});
}
