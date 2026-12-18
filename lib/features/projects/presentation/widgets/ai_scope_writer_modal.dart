import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../domain/models/ai_scope_draft.dart';
import '../providers/project_draft_providers.dart';

/// Modal F17: AI Scope Writer Bottom Sheet (AI 02: Trilingual Scope Writer).
/// Supports typing or voice dictation in EN, தமிழ், and සිංහල to generate structured scope.
class AiScopeWriterModal extends ConsumerStatefulWidget {
  final String initialPrompt;
  final String? finishTier;
  final String? buildingType;
  final ValueChanged<String> onApplyScope;

  const AiScopeWriterModal({
    super.key,
    this.initialPrompt = '',
    this.finishTier,
    this.buildingType,
    required this.onApplyScope,
  });

  static Future<void> show(
    BuildContext context, {
    String initialPrompt = '',
    String? finishTier,
    String? buildingType,
    required ValueChanged<String> onApplyScope,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AiScopeWriterModal(
        initialPrompt: initialPrompt,
        finishTier: finishTier,
        buildingType: buildingType,
        onApplyScope: onApplyScope,
      ),
    );
  }

  @override
  ConsumerState<AiScopeWriterModal> createState() => _AiScopeWriterModalState();
}

class _AiScopeWriterModalState extends ConsumerState<AiScopeWriterModal> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  late final TextEditingController _promptController;
  String _selectedLocale = 'en'; // 'en', 'ta', 'si'
  late String _selectedTier;
  AiScopeDraft? _generatedDraft;
  bool _speechInitialized = false;
  bool _isListening = false;
  String _textBeforeVoice = '';
  String? _voiceMessage;

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController(text: widget.initialPrompt);
    _selectedTier = widget.finishTier ?? 'Semi-Luxury';
  }

  @override
  void dispose() {
    _speech.cancel();
    _promptController.dispose();
    super.dispose();
  }

  String _resolveSpeechLocaleId(List<stt.LocaleName> locales) {
    final normalized = locales
        .map((l) => (id: l.localeId, norm: l.localeId.toLowerCase().replaceAll('-', '_')))
        .toList();

    List<String> preferred;
    String fallback;
    switch (_selectedLocale) {
      case 'ta':
        preferred = ['ta_lk', 'ta_in', 'ta'];
        fallback = 'ta_LK';
        break;
      case 'si':
        preferred = ['si_lk', 'si'];
        fallback = 'si_LK';
        break;
      default:
        preferred = ['en_lk', 'en_gb', 'en_us', 'en'];
        fallback = 'en_US';
        break;
    }

    for (final target in preferred) {
      for (final entry in normalized) {
        if (entry.norm == target || entry.norm.startsWith('${target}_')) {
          return entry.id;
        }
      }
    }
    return fallback;
  }

  Future<void> _stopVoiceIfListening() async {
    if (!_isListening) return;
    await _speech.stop();
    if (mounted) {
      setState(() => _isListening = false);
    }
  }

  Future<void> _toggleVoiceDictation() async {
    if (_isListening) {
      await _stopVoiceIfListening();
      return;
    }

    setState(() => _voiceMessage = null);

    try {
      if (!_speechInitialized) {
        _speechInitialized = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            final active = status == 'listening';
            if (_isListening != active) {
              setState(() => _isListening = active);
            }
          },
          onError: (error) {
            if (!mounted) return;
            setState(() {
              _isListening = false;
              _voiceMessage =
                  'Voice dictation paused (${error.errorMsg}). Tap Speak to continue or edit the text.';
            });
          },
        );
      }

      if (!_speechInitialized) {
        if (mounted) {
          setState(() {
            _voiceMessage =
                'Microphone is unavailable. Please allow microphone permission in Settings or type your requirements.';
          });
        }
        return;
      }

      final locales = await _speech.locales();
      final localeId = _resolveSpeechLocaleId(locales);
      _textBeforeVoice = _promptController.text.trim();

      if (mounted) {
        setState(() => _isListening = true);
      }

      await _speech.listen(
        listenOptions: stt.SpeechListenOptions(
          localeId: localeId,
          listenFor: const Duration(minutes: 2),
          pauseFor: const Duration(seconds: 6),
          partialResults: true,
          cancelOnError: false,
          listenMode: stt.ListenMode.dictation,
        ),
        onResult: (result) {
          if (!mounted) return;
          final spoken = result.recognizedWords.trim();
          if (spoken.isEmpty) return;
          final combined =
              _textBeforeVoice.isEmpty ? spoken : '$_textBeforeVoice $spoken';
          _promptController.value = TextEditingValue(
            text: combined,
            selection: TextSelection.collapsed(offset: combined.length),
          );
          if (result.finalResult) {
            _textBeforeVoice = combined;
          }
          setState(() {});
        },
      );

      if (mounted && !_speech.isListening) {
        setState(() => _isListening = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isListening = false;
          _voiceMessage =
              'Could not start voice dictation. Please check microphone permission or type your requirements.';
        });
      }
    }
  }

  Future<void> _handleGenerate() async {
    await _stopVoiceIfListening();
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      setState(() {
        _voiceMessage =
            'Please speak or type your house requirements before generating the scope.';
      });
      return;
    }

    setState(() => _voiceMessage = null);
    final draft =
        await ref.read(aiScopeGeneratorProvider.notifier).generateScope(
              prompt: prompt,
              locale: _selectedLocale,
              finishTier: _selectedTier,
              buildingType: widget.buildingType,
            );
    if (mounted && draft != null) {
      setState(() {
        _generatedDraft = draft;
      });
    }
  }

  void _handleApply() {
    if (_generatedDraft != null) {
      widget.onApplyScope(_generatedDraft!.generatedScope);
      Navigator.of(context).pop();
    }
  }

  String _localizedTierName(String tier, AppLocalizations? l10n) {
    switch (tier) {
      case 'Standard Economy':
        return l10n?.projectFinishTierStandard ?? 'Standard Economy';
      case 'Semi-Luxury':
        return l10n?.projectFinishTierSemiLuxury ?? 'Semi-Luxury';
      case 'Luxury High-End':
        return l10n?.projectFinishTierLuxury ?? 'Luxury High-End';
      default:
        return tier;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aiState = ref.watch(aiScopeGeneratorProvider);
    final isLoading = aiState.isLoading;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n?.projectAiScopeModalTitle ??
                            'AI Scope Writer',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: AppTypography.fontSizeCardTitle,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                        ),
                      ),
                      Text(
                        l10n?.projectAiScopeModalSubtitle ??
                            'Trilingual construction scope generator',
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: AppTypography.fontSizeCaption,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textMuted),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Modal content
          Flexible(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Language chips
                  Text(
                    l10n?.projectAiScopeLanguageLabel ??
                        'Voice & Input Language',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: AppTypography.fontSizeFormLabel,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildLocaleChip('en', 'English'),
                      _buildLocaleChip('ta', 'தமிழ்'),
                      _buildLocaleChip('si', 'සිංහල'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Finish Tier selector
                  Text(
                    l10n?.projectFieldFinishTier ??
                        'Finish Quality Tier',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: AppTypography.fontSizeFormLabel,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildTierChip('Standard Economy', l10n),
                      _buildTierChip('Semi-Luxury', l10n),
                      _buildTierChip('Luxury High-End', l10n),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Prompt input
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          l10n?.projectAiScopeRequirementsLabel ??
                              'Describe Requirements or Desired Features',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: AppTypography.fontSizeFormLabel,
                            fontWeight: FontWeight.w600,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: _isListening
                            ? const Color(0xFFFEF2F2)
                            : AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          onTap: isLoading ? null : _toggleVoiceDictation,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _isListening
                                    ? AppColors.error
                                    : AppColors.primary,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isListening
                                      ? Icons.stop_circle_rounded
                                      : Icons.mic_rounded,
                                  size: 16,
                                  color: _isListening
                                      ? AppColors.error
                                      : AppColors.primary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _isListening ? 'Stop' : 'Speak',
                                  style: TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontSize: AppTypography.fontSizeCaption,
                                    fontWeight: FontWeight.w700,
                                    color: _isListening
                                        ? AppColors.error
                                        : AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_isListening) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.graphic_eq_rounded,
                            size: 18,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selectedLocale == 'ta'
                                  ? 'தமிழில் கேட்கிறது... உங்கள் வீட்டின் தேவைகளைப் பேசுங்கள்'
                                  : _selectedLocale == 'si'
                                      ? 'සිංහලෙන් සවන් දෙමින්... ඔබේ අවශ්‍යතා කතා කරන්න'
                                      : 'Listening live... Speak your project requirements',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_voiceMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _voiceMessage!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFFB91C1C),
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextField(
                    controller: _promptController,
                    maxLines: 4,
                    onChanged: (_) {
                      if (_voiceMessage != null) {
                        setState(() => _voiceMessage = null);
                      }
                    },
                    scrollPadding: const EdgeInsets.only(bottom: 120),
                    decoration: InputDecoration(
                      hintText: _getHintText(),
                      hintStyle: const TextStyle(
                        fontSize: AppTypography.fontSizeSecondaryBody,
                        color: AppColors.textMuted,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: AppColors.primary, width: 1.5),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Generate Button
                  BuildZyncButton(
                    text: _generatedDraft == null
                        ? (l10n?.projectAiScopeGenerateAction ??
                            'Generate Structured Scope')
                        : (l10n?.projectAiScopeRegenerateAction ??
                            'Regenerate Scope'),
                    icon: Icons.auto_awesome,
                    isLoading: isLoading,
                    onPressed: isLoading ? null : _handleGenerate,
                  ),

                  if (aiState.hasError) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.error,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _formatAiError(aiState.error),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF991B1B),
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Generated Draft Preview
                  if (_generatedDraft != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.check_circle_outline,
                                  size: 18, color: AppColors.success),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n?.projectAiScopePreviewTitle ??
                                      'Generated Scope Preview (CIDA Standard)',
                                  style: TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontSize:
                                        AppTypography.fontSizeSecondaryBody,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _localizedTierName(_selectedTier, l10n),
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontSizeMicro,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _generatedDraft!.generatedScope,
                            style: const TextStyle(
                              fontSize: AppTypography.fontSizeSecondaryBody,
                              height: 1.45,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _handleApply,
                              icon: const Icon(Icons.check, size: 18),
                              label: Text(
                                l10n?.projectAiScopeApplyAction ??
                                    'Apply to Project Scope',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.navy,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildLocaleChip(String code, String label) {
    final isSelected = _selectedLocale == code;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected && _selectedLocale != code) {
          _stopVoiceIfListening();
          setState(() {
            _selectedLocale = code;
            _voiceMessage = null;
          });
        }
      },
      selectedColor: AppColors.primaryLight,
      backgroundColor: Colors.grey.shade100,
      labelStyle: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: AppTypography.fontSizeCaption,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primary : Colors.grey.shade300,
      ),
    );
  }

  Widget _buildTierChip(String tier, AppLocalizations? l10n) {
    final isSelected = _selectedTier == tier;
    return ChoiceChip(
      label: Text(_localizedTierName(tier, l10n)),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedTier = tier);
        }
      },
      selectedColor: const Color(0xFFE0E7FF),
      backgroundColor: Colors.grey.shade100,
      labelStyle: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontSize: AppTypography.fontSizeCaption,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? AppColors.navy : AppColors.textSecondary,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.navy : Colors.grey.shade300,
      ),
    );
  }

  String _formatAiError(Object? error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      if (status == 503 || status == 429 || status == 502 || status == 504) {
        return 'AI service is temporarily busy due to high demand. Please try again in a few seconds.';
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return 'AI request timed out. Please try again.';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'Unable to connect. Please check your internet connection and try again.';
      }
      if (status == 401 || status == 403) {
        return 'Your session has expired. Please sign in again.';
      }
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        final code = data['error']?.toString().toLowerCase() ?? '';
        final msg = data['message']?.toString().trim() ?? '';
        if (code == 'ai-provider-failed' || code == 'ai-unavailable') {
          return 'AI service is temporarily unavailable. Please try again in a few seconds.';
        }
        if (msg.isNotEmpty && msg.length <= 160) {
          return msg;
        }
      }
      return 'Unable to generate scope right now. Please try again.';
    }

    final raw = error?.toString().replaceFirst('Exception: ', '').trim() ?? '';
    if (raw.contains('503') ||
        raw.contains('ai-provider-failed') ||
        raw.contains('high demand')) {
      return 'AI service is temporarily busy due to high demand. Please try again in a few seconds.';
    }
    if (raw.isEmpty || raw.contains('DioException')) {
      return 'Unable to generate scope right now. Please try again.';
    }
    return raw;
  }

  String _getHintText() {
    switch (_selectedLocale) {
      case 'ta':
        return 'எ.கா: 2 அடுக்கு மாடி வீடு, 4 படுக்கையறைகள், தேக்கு மர கதவுகள், நவீன சமையலறை மற்றும் டைல்ஸ் வேலைப்பாடுகள்...';
      case 'si':
        return 'උදා: කාමර 4ක් සහිත දෙමහල් නිවසක්, ටයිල් ඇල්ලීම, තේක්ක ලී දොර ජනෙල් සහ සූර්ය බලශක්ති පද්ධතිය...';
      default:
        return 'e.g. 2-storey contemporary residential villa, 4 bedrooms, open kitchen, titanium cement floors, solar provision...';
    }
  }
}
