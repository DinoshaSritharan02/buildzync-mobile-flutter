import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  late final TextEditingController _promptController;
  String _selectedLocale = 'en'; // 'en', 'ta', 'si'
  late String _selectedTier;
  AiScopeDraft? _generatedDraft;

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController(text: widget.initialPrompt);
    _selectedTier = widget.finishTier ?? 'Semi-Luxury';
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _insertQuickPromptTemplate() {
    setState(() {
      if (_selectedLocale == 'ta') {
        _promptController.text =
            '2 அடுக்கு மாடி வீடு, 4 படுக்கையறைகள், நவீன சமையலறை, தேக்கு மர வேலைப்பாடுகள் மற்றும் சோலார் வசதி.';
      } else if (_selectedLocale == 'si') {
        _promptController.text =
            'කාමර 4ක් සහිත දෙමහල් නිවසක්, ටයිල් ඇල්ලීම, තේක්ක ලී දොර ජනෙල් සහ සූර්ය බලශක්ති පද්ධතිය.';
      } else {
        _promptController.text =
            '2-storey contemporary residential villa with 4 bedrooms, open plan kitchen, titanium cement floors, and solar provision.';
      }
    });
  }

  Future<void> _handleGenerate() async {
    final prompt = _promptController.text.trim();
    final draft =
        await ref.read(aiScopeGeneratorProvider.notifier).generateScope(
              prompt: prompt.isEmpty ? 'Turnkey residential house' : prompt,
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

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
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
                      GestureDetector(
                        onTap: _insertQuickPromptTemplate,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.lightbulb_outline_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Use Sample Prompt',
                              style: TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: AppTypography.fontSizeCaption,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _promptController,
                    maxLines: 4,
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
                              aiState.error.toString().replaceFirst('Exception: ', ''),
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
    );
  }

  Widget _buildLocaleChip(String code, String label) {
    final isSelected = _selectedLocale == code;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedLocale = code);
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
