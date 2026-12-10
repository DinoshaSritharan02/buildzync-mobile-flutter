import 'package:flutter/material.dart';

import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';

/// Voice dictation entry for the message composer.
class AiChatComposeTools extends StatelessWidget {
  final bool isEnabled;
  final VoidCallback onVoiceNoteTap;

  const AiChatComposeTools({
    super.key,
    required this.isEnabled,
    required this.onVoiceNoteTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: OutlinedButton.icon(
          onPressed: isEnabled ? onVoiceNoteTap : null,
          icon: const Icon(Icons.mic_none),
          label: const Text('Speak message'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTokens.navyPrimary,
            textStyle: AppTypography.buttonLabel,
          ),
        ),
      );
}
