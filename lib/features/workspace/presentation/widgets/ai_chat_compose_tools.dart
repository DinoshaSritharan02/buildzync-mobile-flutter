import 'package:flutter/material.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Compose Assistant Bar matching prototype `AiChatComposeTools`.
/// Exposes 'Voice Note' and 'Translate & Formalize EN' quick action buttons.
class AiChatComposeTools extends StatelessWidget {
  final bool isEnabled;
  final bool isPolishing;
  final VoidCallback onVoiceNoteTap;
  final VoidCallback onFormalizeEnTap;

  const AiChatComposeTools({
    super.key,
    required this.isEnabled,
    this.isPolishing = false,
    required this.onVoiceNoteTap,
    required this.onFormalizeEnTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: AppTokens.surfaceWhite,
      child: Row(
        children: [
          // Voice Note Tool (Form F18)
          InkWell(
            borderRadius: BorderRadius.circular(AppTokens.radius8),
            onTap: isEnabled ? onVoiceNoteTap : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isEnabled
                    ? AppTokens.navyPrimary.withValues(alpha: 0.08)
                    : AppTokens.borderLight.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppTokens.radius8),
                border: Border.all(
                  color: isEnabled
                      ? AppTokens.navyPrimary.withValues(alpha: 0.2)
                      : AppTokens.borderLight,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mic_none,
                    size: 15,
                    color: isEnabled ? AppTokens.navyPrimary : AppTokens.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Voice Note (F18)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isEnabled ? AppTokens.navyPrimary : AppTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Translate & Formalize EN Tool
          InkWell(
            borderRadius: BorderRadius.circular(AppTokens.radius8),
            onTap: (isEnabled && !isPolishing) ? onFormalizeEnTap : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: (isEnabled && !isPolishing)
                    ? AppTokens.constructionOrange.withValues(alpha: 0.1)
                    : AppTokens.borderLight.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppTokens.radius8),
                border: Border.all(
                  color: (isEnabled && !isPolishing)
                      ? AppTokens.constructionOrange.withValues(alpha: 0.3)
                      : AppTokens.borderLight,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isPolishing)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: AppTokens.constructionOrange,
                      ),
                    )
                  else
                    Icon(
                      Icons.auto_awesome,
                      size: 14,
                      color: isEnabled
                          ? AppTokens.constructionOrange
                          : AppTokens.textSecondary,
                    ),
                  const SizedBox(width: 4),
                  Text(
                    'Translate & Formalize EN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isEnabled
                          ? AppTokens.constructionOrange
                          : AppTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
