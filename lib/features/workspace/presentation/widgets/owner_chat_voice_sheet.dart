import 'package:flutter/material.dart';
import '../../../../shared/theme/app_tokens.dart';

/// Modal bottom sheet implementing Form F18: AI Owner Chat Voice Sheet.
/// Supports EN, தமிழ், and සිංහල speech intake simulation and generates a polite
/// formal construction English draft for manual review.
class OwnerChatVoiceSheet extends StatefulWidget {
  final ValueChanged<String> onApplyDraft;

  const OwnerChatVoiceSheet({
    super.key,
    required this.onApplyDraft,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<String> onApplyDraft,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => OwnerChatVoiceSheet(onApplyDraft: onApplyDraft),
    );
  }

  @override
  State<OwnerChatVoiceSheet> createState() => _OwnerChatVoiceSheetState();
}

class _OwnerChatVoiceSheetState extends State<OwnerChatVoiceSheet> {
  String _selectedVoiceLang = 'ta'; // 'ta', 'si', 'en'
  bool _isListening = false;
  final TextEditingController _transcriptController = TextEditingController();

  final Map<String, String> _sampleTranscripts = {
    'ta': 'வணக்கம் நுவான், மாஸ்டர் பாத்ரூம் டைல்ஸ் மாதிரி 1 ஐ இறுதி செய்ய விரும்புகிறேன்.',
    'si': 'ආයුබෝවන් නුවන්, ප්‍රධාන නාන කාමරයේ ටයිල් සාම්පල අංක 1 තහවුරු කිරීමට කැමතියි.',
    'en': 'Hello Nuwan, I would like to finalize sample option 1 for the master bathroom tiles.',
  };

  @override
  void initState() {
    super.initState();
    _transcriptController.text = _sampleTranscripts[_selectedVoiceLang]!;
  }

  @override
  void dispose() {
    _transcriptController.dispose();
    super.dispose();
  }

  void _onLangChanged(String lang) {
    setState(() {
      _selectedVoiceLang = lang;
      _transcriptController.text = _sampleTranscripts[lang] ?? '';
    });
  }

  void _toggleListening() {
    setState(() {
      _isListening = !_isListening;
      if (_isListening) {
        _transcriptController.text = _sampleTranscripts[_selectedVoiceLang] ?? '';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: bottomInset + 20,
      ),
      decoration: const BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.mic, color: AppTokens.constructionOrange, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Voice Note & Translation (F18)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.navyPrimary,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Language Selector Chips
          const Text(
            'Speaking Language:',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTokens.textSecondary),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _buildLangChip('ta', 'தமிழ் (Tamil)'),
              const SizedBox(width: 8),
              _buildLangChip('si', 'සිංහල (Sinhala)'),
              const SizedBox(width: 8),
              _buildLangChip('en', 'English'),
            ],
          ),
          const SizedBox(height: 16),

          // Mic Simulation Box
          Center(
            child: GestureDetector(
              onTap: _toggleListening,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isListening ? AppTokens.constructionOrange : AppTokens.navyPrimary,
                  boxShadow: _isListening
                      ? [
                          BoxShadow(
                            color: AppTokens.constructionOrange.withValues(alpha: 0.4),
                            blurRadius: 16,
                            spreadRadius: 4,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: AppTokens.surfaceWhite,
                  size: 32,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              _isListening ? 'Listening... Tap to pause' : 'Tap to speak or edit transcript below',
              style: TextStyle(
                fontSize: 11,
                color: _isListening ? AppTokens.constructionOrange : AppTokens.textSecondary,
                fontWeight: _isListening ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Editable Transcript
          const Text(
            'Voice Transcript (Editable):',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTokens.navyPrimary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _transcriptController,
            maxLines: 3,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppTokens.backgroundLight,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTokens.radius8),
                borderSide: const BorderSide(color: AppTokens.borderLight),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Bottom Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radius8),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final text = _transcriptController.text.trim();
                    if (text.isNotEmpty) {
                      widget.onApplyDraft(text);
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTokens.constructionOrange,
                    foregroundColor: AppTokens.surfaceWhite,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radius8),
                    ),
                  ),
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Apply Draft'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLangChip(String code, String label) {
    final isSelected = _selectedVoiceLang == code;
    return FilterChip(
      selected: isSelected,
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? AppTokens.surfaceWhite : AppTokens.navyPrimary,
      ),
      selectedColor: AppTokens.navyPrimary,
      backgroundColor: AppTokens.backgroundLight,
      onSelected: (_) => _onLangChanged(code),
      visualDensity: VisualDensity.compact,
    );
  }
}
