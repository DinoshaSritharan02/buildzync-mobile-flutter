import 'package:flutter/material.dart';

import '../../../projects/presentation/widgets/tender_description_sheet.dart';

/// Voice to text composer for owner chat. The transcript remains editable.
class OwnerChatVoiceSheet extends StatelessWidget {
  final ValueChanged<String> onApplyDraft;

  const OwnerChatVoiceSheet({
    super.key,
    required this.onApplyDraft,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<String> onApplyDraft,
  }) => TenderDescriptionSheet.show(
        context,
        initialDescription: '',
        onApply: onApplyDraft,
        title: 'Speak or type a message',
        actionLabel: 'Use message',
      );

  @override
  Widget build(BuildContext context) => TenderDescriptionSheet(
        initialDescription: '',
        onApply: onApplyDraft,
        title: 'Speak or type a message',
        actionLabel: 'Use message',
      );
}
