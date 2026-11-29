import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../../shared/theme/app_colors.dart';

/// Editable tender description with optional device speech recognition.
class TenderDescriptionSheet extends StatefulWidget {
  final String initialDescription;
  final ValueChanged<String> onApply;
  final String title;
  final String actionLabel;

  const TenderDescriptionSheet({
    super.key,
    required this.initialDescription,
    required this.onApply,
    this.title = 'Tender description',
    this.actionLabel = 'Use description',
  });

  static Future<void> show(
    BuildContext context, {
    required String initialDescription,
    required ValueChanged<String> onApply,
    String title = 'Tender description',
    String actionLabel = 'Use description',
  }) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => TenderDescriptionSheet(
          initialDescription: initialDescription,
          onApply: onApply,
          title: title,
          actionLabel: actionLabel,
        ),
      );

  @override
  State<TenderDescriptionSheet> createState() => _TenderDescriptionSheetState();
}

class _TenderDescriptionSheetState extends State<TenderDescriptionSheet> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  late final TextEditingController _controller;
  String _language = 'en';
  String? _voiceError;
  bool _listening = false;
  String _textBeforeVoice = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialDescription);
  }

  @override
  void dispose() {
    _speech.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }

    setState(() => _voiceError = null);
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted && status != 'listening') {
            setState(() => _listening = false);
          }
        },
        onError: (_) {
          if (mounted) {
            setState(() {
              _listening = false;
              _voiceError = 'Voice input stopped. You can type your description.';
            });
          }
        },
      );
      if (!available) {
        setState(() => _voiceError =
            'Voice input is unavailable. Check microphone permission or type your description.');
        return;
      }

      final locales = await _speech.locales();
      final matching = locales.where((locale) =>
          locale.localeId.toLowerCase().startsWith(_language)).toList();
      if (matching.isEmpty) {
        setState(() => _voiceError =
            'The selected voice language is unavailable on this device. You can type instead.');
        return;
      }

      _textBeforeVoice = _controller.text.trim();
      await _speech.listen(
        listenOptions: stt.SpeechListenOptions(
          localeId: matching.first.localeId,
        ),
        onResult: (result) {
          if (!mounted) return;
          final words = result.recognizedWords.trim();
          if (words.isEmpty) return;
          _controller.text = _textBeforeVoice.isEmpty
              ? words
              : '$_textBeforeVoice $words';
          _controller.selection = TextSelection.collapsed(
            offset: _controller.text.length,
          );
          setState(() {});
        },
      );
      if (mounted) setState(() => _listening = _speech.isListening);
    } catch (_) {
      if (mounted) {
        setState(() => _voiceError =
            'Voice input could not start. You can type your description.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Type your project requirements or use voice input.'),
            const SizedBox(height: 16),
            const Text('Voice language'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final (code, label) in [
                  ('en', 'English'),
                  ('ta', 'தமிழ்'),
                  ('si', 'සිංහල'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _language == code,
                    onSelected: (_) => setState(() => _language = code),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              minLines: 4,
              maxLines: 7,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Describe the work you want the contractor to quote.',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (_voiceError != null) ...[
              const SizedBox(height: 8),
              Text(_voiceError!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _toggleVoice,
              icon: Icon(_listening ? Icons.stop : Icons.mic),
              label: Text(_listening ? 'Stop listening' : 'Speak description'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _controller.text.trim().isEmpty
                    ? null
                    : () {
                        widget.onApply(_controller.text.trim());
                        Navigator.of(context).pop();
                      },
                child: Text(widget.actionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
