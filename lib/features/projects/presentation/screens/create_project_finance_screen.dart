import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/routes/route_paths.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../domain/models/project_draft.dart';
import '../providers/project_draft_providers.dart';
import '../widgets/ai_budget_sanity_card.dart';
import '../widgets/draft_step_indicator.dart';

const List<int> kDurationQuickChips = [6, 9, 12, 18, 24];

/// OWN-SCR-011: Project Intake — Step 2: Budget & Timeline
class CreateProjectFinanceScreen extends ConsumerStatefulWidget {
  final String projectId;

  const CreateProjectFinanceScreen({
    super.key,
    required this.projectId,
  });

  @override
  ConsumerState<CreateProjectFinanceScreen> createState() =>
      _CreateProjectFinanceScreenState();
}

class _CreateProjectFinanceScreenState
    extends ConsumerState<CreateProjectFinanceScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _budgetController;
  late final TextEditingController _durationController;

  bool _discloseBudget = true;
  int _selectedDurationMonths = 12;
  int _currentBudgetMinorUnits = 1850000000;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _budgetController = TextEditingController(text: '18500000');
    _durationController = TextEditingController(text: '12');
  }

  @override
  void dispose() {
    _budgetController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  void _syncFromDraft(ProjectDraft draft) {
    if (_initialized) return;
    _initialized = true;

    final minorUnits = draft.budgetMinorUnits ?? 1850000000;
    _currentBudgetMinorUnits = minorUnits;
    _budgetController.text = (minorUnits ~/ 100).toString();

    _selectedDurationMonths = draft.durationMonths;
    _durationController.text = _selectedDurationMonths.toString();

    _discloseBudget = draft.targetBudgetDisclosed;
  }

  void _updateBudgetFromText(String text) {
    final clean = text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(clean);
    if (amount != null && amount > 0) {
      final minorUnits = amount * 100;
      setState(() {
        _currentBudgetMinorUnits = minorUnits;
      });
      ref
          .read(currentDraftNotifierProvider(widget.projectId).notifier)
          .updateBudget(minorUnits);
    }
  }

  void _updateDuration(int months) {
    if (months < 3) months = 3;
    if (months > 36) months = 36;
    setState(() {
      _selectedDurationMonths = months;
      _durationController.text = months.toString();
    });
    ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .updateDurationMonths(months);
  }

  Future<void> _handleSaveDraft() async {
    final notifier =
        ref.read(currentDraftNotifierProvider(widget.projectId).notifier);
    notifier.updateBudget(_currentBudgetMinorUnits);
    notifier.updateBudgetDisclosure(_discloseBudget);
    notifier.updateDurationMonths(_selectedDurationMonths);

    final success = await notifier.saveDraft();
    if (mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? (l10n?.projectDraftSaveSuccess ??
                    'Project draft saved successfully')
                : (l10n?.projectDraftSaveFailed ??
                    'Failed to save project draft'),
          ),
          backgroundColor:
              success ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  void _handleReviewReadiness() {
    if (_formKey.currentState?.validate() ?? false) {
      final notifier =
          ref.read(currentDraftNotifierProvider(widget.projectId).notifier);
      notifier.updateBudget(_currentBudgetMinorUnits);
      notifier.updateBudgetDisclosure(_discloseBudget);
      notifier.updateDurationMonths(_selectedDurationMonths);

      context.push(
        RoutePaths.projectDraftReadiness
            .replaceFirst(':projectId', widget.projectId),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draftState =
        ref.watch(currentDraftNotifierProvider(widget.projectId));

    if (!draftState.isLoading && !_initialized) {
      _syncFromDraft(draftState.draft);
    }

    final targetHandoverDate = DateTime.now().add(
      Duration(days: _selectedDurationMonths * 30),
    );
    final formattedHandoverDate =
        DateFormat('MMMM yyyy').format(targetHandoverDate);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Save state and pop back to step 1
            final notifier = ref
                .read(currentDraftNotifierProvider(widget.projectId).notifier);
            notifier.updateBudget(_currentBudgetMinorUnits);
            notifier.updateBudgetDisclosure(_discloseBudget);
            notifier.updateDurationMonths(_selectedDurationMonths);
            context.pop();
          },
        ),
        title: Text(
          l10n?.projectFinanceTitle ?? 'Project Budget',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: draftState.isSaving ? null : _handleSaveDraft,
            icon: draftState.isSaving
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.save_outlined, color: Colors.white, size: 18),
            label: Text(
              l10n?.projectSaveDraftAction ?? 'Save Draft',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: AppTypography.fontSizeButton,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Step indicator
            const DraftStepIndicator(currentStep: 2),

            // Form content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Target Budget Input
                      _buildLabel(l10n?.projectFieldTargetBudget ?? 'Owner Target Budget (LKR) *'),
                      TextFormField(
                        controller: _budgetController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          prefixIcon: const Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 12, vertical: 14),
                            child: Text(
                              'LKR',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                                fontSize: AppTypography.fontSizeInput,
                              ),
                            ),
                          ),
                          hintText: l10n?.projectFieldTargetBudgetHint ?? 'e.g. 18,500,000',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return l10n?.projectValidationBudgetRequired ?? 'Please enter a target budget';
                          }
                          final parsed = int.tryParse(
                              value.replaceAll(RegExp(r'[^0-9]'), ''));
                          if (parsed == null || parsed <= 0) {
                            return l10n?.projectValidationBudgetPositive ?? 'Please enter a valid positive budget amount';
                          }
                          return null;
                        },
                        onChanged: _updateBudgetFromText,
                      ),
                      const SizedBox(height: 6),

                      // Formatted LKR preview pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          l10n?.projectFormattedBudgetPill(
                                  Formatters.formatLkr(_currentBudgetMinorUnits)) ??
                              'Formatted: ${Formatters.formatLkr(_currentBudgetMinorUnits)}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: AppTypography.fontSizeCaption,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // AI Budget Sanity Card Component
                      AiBudgetSanityCard(
                        district: draftState.draft.district,
                        areaSqFt: draftState.draft.estimatedAreaSqFt ?? 2500,
                        buildingType: draftState.draft.buildingType,
                        plannedBudgetMinorUnits: _currentBudgetMinorUnits,
                      ),
                      const SizedBox(height: 20),

                      // Budget Disclosure Switch
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              l10n?.projectBudgetDiscloseTitle ??
                                  'Disclose Target Budget to Contractors',
                              style: TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontSize: AppTypography.fontSizeSecondaryBody,
                                fontWeight: FontWeight.w600,
                                color: AppColors.navy,
                              ),
                            ),
                            subtitle: Text(
                              l10n?.projectBudgetDiscloseSubtitle ??
                                  'When enabled, invited contractors see your target budget envelope to prepare aligned BOQ pricing.',
                              style: const TextStyle(
                                fontSize: AppTypography.fontSizeCaption,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            activeThumbColor: AppColors.primary,
                            value: _discloseBudget,
                            onChanged: (val) {
                              setState(() => _discloseBudget = val);
                              ref
                                  .read(currentDraftNotifierProvider(
                                          widget.projectId)
                                      .notifier)
                                  .updateBudgetDisclosure(val);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Expected Completion Duration
                      _buildLabel(l10n?.projectFieldDuration ?? 'Expected Completion Duration'),
                      Wrap(
                        spacing: 8,
                        children: kDurationQuickChips.map((months) {
                          final isSelected = _selectedDurationMonths == months;
                          return ChoiceChip(
                            label: Text(l10n?.projectDurationMonthsQuickChip(months) ?? '$months mo'),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                _updateDuration(months);
                              }
                            },
                            selectedColor: AppColors.primaryLight,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: AppTypography.fontSizeCaption,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.cardBorder,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      // Duration Stepper / Number input
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline,
                                color: AppColors.navy, size: 28),
                            onPressed: () =>
                                _updateDuration(_selectedDurationMonths - 1),
                          ),
                          SizedBox(
                            width: 80,
                            child: TextFormField(
                              controller: _durationController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    vertical: 8, horizontal: 8),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              onChanged: (val) {
                                final parsed = int.tryParse(val);
                                if (parsed != null) {
                                  _updateDuration(parsed);
                                }
                              },
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline,
                                color: AppColors.navy, size: 28),
                            onPressed: () =>
                                _updateDuration(_selectedDurationMonths + 1),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n?.projectDurationMonthsWithDate(formattedHandoverDate) ??
                                'Months ($formattedHandoverDate)',
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: AppTypography.fontSizeSecondaryBody,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Live Target Handover Date Card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.event_available,
                                color: AppColors.success, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n?.projectProjectedHandoverHeading ?? 'Projected Handover Target',
                                    style: const TextStyle(
                                      fontSize: AppTypography.fontSizeMicro,
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n?.projectProjectedHandoverSummary(
                                            formattedHandoverDate,
                                            _selectedDurationMonths) ??
                                        '$formattedHandoverDate (~$_selectedDurationMonths months from start)',
                                    style: const TextStyle(
                                      fontSize:
                                          AppTypography.fontSizeSecondaryBody,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Bottom Action Buttons
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: OutlinedButton(
                              onPressed: () => context.pop(),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                side: const BorderSide(
                                    color: AppColors.cardBorder),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                l10n?.projectBackToScopeAction ?? 'Back to Scope',
                                style: TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontSize: AppTypography.fontSizeButton,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: BuildZyncButton(
                              text: l10n?.projectReviewReadinessAction ?? 'Review Readiness',
                              icon: Icons.check_circle_outline,
                              onPressed: _handleReviewReadiness,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: AppTypography.fontSizeFormLabel,
          fontWeight: FontWeight.w600,
          color: AppColors.navy,
        ),
      ),
    );
  }
}
