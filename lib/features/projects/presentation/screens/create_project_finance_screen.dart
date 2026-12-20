import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../../shared/widgets/owner_ui_kit.dart';
import '../../domain/models/project_draft.dart';
import '../providers/project_draft_providers.dart';
import '../widgets/draft_step_indicator.dart';

const kMinDurationMonths = 3;
const kDurationQuickChips = [3, 6, 9, 12, 18, 24, 36];

class CreateProjectFinanceScreen extends ConsumerStatefulWidget {
  const CreateProjectFinanceScreen({
    super.key,
    required this.projectId,
    this.directContractorId,
  });
  final String projectId;
  final String? directContractorId;

  @override
  ConsumerState<CreateProjectFinanceScreen> createState() =>
      _CreateProjectFinanceScreenState();
}

class _CreateProjectFinanceScreenState
    extends ConsumerState<CreateProjectFinanceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _budget = TextEditingController();
  final _durationController = TextEditingController(text: '12');
  bool _initialized = false;
  bool _discloseBudget = false;
  int _durationMonths = 12;
  int _budgetMinorUnits = 0;
  DateTime _targetStart = DateTime.now().add(const Duration(days: 30));

  @override
  void dispose() {
    _budget.dispose();
    _durationController.dispose();
    super.dispose();
  }

  void _load(ProjectDraft draft) {
    if (_initialized) return;
    _initialized = true;
    _budgetMinorUnits = draft.budgetMinorUnits ?? 0;
    _budget.text = _budgetMinorUnits > 0
        ? (_budgetMinorUnits ~/ 100).toString()
        : '';
    _durationMonths = draft.durationMonths < kMinDurationMonths
        ? kMinDurationMonths
        : draft.durationMonths;
    _durationController.text = _durationMonths.toString();
    _discloseBudget = draft.targetBudgetDisclosed;
    if (draft.targetStartDate != null) {
      _targetStart = draft.targetStartDate!;
    }
  }

  void _sync() {
    final notifier = ref.read(
      currentDraftNotifierProvider(widget.projectId).notifier,
    );
    notifier.updateBudget(_budgetMinorUnits);
    notifier.updateBudgetDisclosure(_discloseBudget);
    notifier.updateDurationMonths(_durationMonths);
    notifier.updateTargetStartDate(_targetStart);
  }

  void _budgetChanged(String value) {
    final amount = int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), ''));
    setState(() => _budgetMinorUnits = (amount ?? 0) * 100);
    ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .updateBudget(_budgetMinorUnits);
  }

  void _chooseDuration(int months) {
    final safeMonths =
        months < kMinDurationMonths ? kMinDurationMonths : months;
    setState(() => _durationMonths = safeMonths);
    final text = safeMonths.toString();
    if (_durationController.text != text) {
      _durationController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .updateDurationMonths(safeMonths);
  }

  void _durationTextChanged(String value) {
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < kMinDurationMonths) return;
    setState(() => _durationMonths = parsed);
    ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .updateDurationMonths(parsed);
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetStart,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null && mounted) {
      setState(() => _targetStart = picked);
      ref
          .read(currentDraftNotifierProvider(widget.projectId).notifier)
          .updateTargetStartDate(picked);
    }
  }

  Future<void> _saveAndExit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _sync();
    final saved = await ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .saveDraft();
    if (!mounted) return;
    if (saved) {
      final directId = widget.directContractorId;
      if (directId != null && directId.isNotEmpty) {
        final nav = Navigator.of(context);
        if (nav.canPop()) nav.pop();
        if (nav.canPop()) nav.pop();
      } else {
        context.go(RoutePaths.myProjects);
      }
    } else {
      final err = ref
          .read(currentDraftNotifierProvider(widget.projectId))
          .errorMessage;
      _message(
        (err != null && err.trim().isNotEmpty)
            ? err
            : 'Could not save this draft. Please try again.',
      );
    }
  }

  Future<void> _review() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _sync();
    final saved = await ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .saveDraft();
    if (!mounted) return;
    if (!saved) {
      final err = ref
          .read(currentDraftNotifierProvider(widget.projectId))
          .errorMessage;
      _message(
        (err != null && err.trim().isNotEmpty)
            ? err
            : 'Could not save this draft. Please try again.',
      );
      return;
    }
    final latestId = ref
        .read(currentDraftNotifierProvider(widget.projectId))
        .draft
        .id;
    final routeProjectId = (latestId.isNotEmpty &&
            latestId != 'new' &&
            !latestId.startsWith('draft_') &&
            !latestId.startsWith('direct_'))
        ? latestId
        : widget.projectId;
    final readinessPath = RoutePaths.projectDraftReadiness.replaceFirst(
      ':projectId',
      routeProjectId,
    );
    final directId = widget.directContractorId;
    final target = (directId != null && directId.isNotEmpty)
        ? '$readinessPath?contractorId=${Uri.encodeComponent(directId)}'
        : readinessPath;
    context.push(target);
  }

  static const TextStyle _formLabelStyle = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontFamilyFallback: AppTypography.fontFamilyFallback,
    fontSize: AppTypography.fontSizeFormLabel,
    fontWeight: FontWeight.w700,
    color: AppTokens.navyDark,
  );

  static const TextStyle _helperTextStyle = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontFamilyFallback: AppTypography.fontFamilyFallback,
    fontSize: AppTypography.fontSizeCaption,
    height: 1.4,
    color: AppTokens.textSecondary,
  );

  void _message(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(currentDraftNotifierProvider(widget.projectId));
    if (!state.isLoading) _load(state.draft);
    final targetHandover = DateTime(
      _targetStart.year,
      _targetStart.month + _durationMonths,
      _targetStart.day,
    );
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Financial Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            _sync();
            context.pop();
          },
        ),
      ),
      body: AppBackground(
        blueprintOpacity: .04,
        child: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const DraftStepIndicator(currentStep: 2),
                      const SizedBox(height: 14),
                      BzSurfaceCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const BzSectionHeader(
                              title: 'Budget & Construction Schedule',
                              subtitle:
                                  'Define your overall financial ceiling and targeted site mobilization date.',
                              icon: Icons.account_balance_wallet_outlined,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Owner Target Budget (LKR) *',
                              style: _formLabelStyle,
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              controller: _budget,
                              keyboardType: TextInputType.number,
                              decoration: _inputDecoration(
                                'e.g. 18,500,000',
                                Icons.payments_outlined,
                                prefix: 'LKR ',
                              ),
                              validator: (_) => _budgetMinorUnits <= 0
                                  ? 'Enter a positive budget amount'
                                  : null,
                              onChanged: _budgetChanged,
                            ),
                            if (_budgetMinorUnits > 0) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Formatted: ${Formatters.formatLkr(_budgetMinorUnits)}',
                                style: const TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontFamilyFallback:
                                      AppTypography.fontFamilyFallback,
                                  fontSize: AppTypography.fontSizeCaption,
                                  color: AppTokens.accentOrange,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            const Text(
                              'Target Ground-Breaking Date *',
                              style: _formLabelStyle,
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              borderRadius: BorderRadius.circular(AppTokens.innerRadius),
                              onTap: _chooseDate,
                              child: InputDecorator(
                                decoration: _inputDecoration(
                                  'Tap to select project start date',
                                  Icons.calendar_today_outlined,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        DateFormat('dd MMM yyyy')
                                            .format(_targetStart),
                                        style: const TextStyle(
                                          fontFamily: AppTypography.fontFamily,
                                          fontFamilyFallback:
                                              AppTypography.fontFamilyFallback,
                                          fontSize: AppTypography.fontSizePrimaryBody,
                                          fontWeight: FontWeight.w700,
                                          color: AppTokens.navyDark,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.arrow_drop_down_rounded,
                                      size: 20,
                                      color: AppTokens.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Requested Handover Duration (Months) *',
                              style: _formLabelStyle,
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Specify how many months from start you expect project handover (minimum 3 months, no maximum limit).',
                              style: _helperTextStyle,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final months in kDurationQuickChips)
                                  ChoiceChip(
                                    label: Text('$months mo'),
                                    selected: _durationMonths == months,
                                    showCheckmark: false,
                                    selectedColor: const Color(0xFFFFE9D2),
                                    labelStyle: TextStyle(
                                      fontFamily: AppTypography.fontFamily,
                                      fontFamilyFallback:
                                          AppTypography.fontFamilyFallback,
                                      fontSize: AppTypography.fontSizeCaption,
                                      fontWeight: FontWeight.w700,
                                      color: _durationMonths == months
                                          ? AppColors.primary
                                          : AppColors.textPrimary,
                                    ),
                                    onSelected: (_) => _chooseDuration(months),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  height: 48,
                                  width: 44,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      side: const BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                    ),
                                    onPressed:
                                        _durationMonths > kMinDurationMonths
                                            ? () => _chooseDuration(
                                                  _durationMonths - 1,
                                                )
                                            : null,
                                    child: const Icon(Icons.remove, size: 18),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    controller: _durationController,
                                    keyboardType: TextInputType.number,
                                    autovalidateMode:
                                        AutovalidateMode.onUserInteraction,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: _inputDecoration(
                                      'Enter duration (min 3 months)',
                                      Icons.event_available_outlined,
                                    ).copyWith(
                                      suffixText: 'months',
                                      suffixStyle: const TextStyle(
                                        fontFamily: AppTypography.fontFamily,
                                        fontFamilyFallback:
                                            AppTypography.fontFamilyFallback,
                                        fontSize: AppTypography.fontSizeCaption,
                                        fontWeight: FontWeight.w600,
                                        color: AppTokens.textSecondary,
                                      ),
                                    ),
                                    validator: (value) {
                                      final parsed =
                                          int.tryParse((value ?? '').trim());
                                      if (parsed == null ||
                                          parsed < kMinDurationMonths) {
                                        return 'Minimum duration is $kMinDurationMonths months';
                                      }
                                      return null;
                                    },
                                    onChanged: _durationTextChanged,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 48,
                                  width: 44,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      side: const BorderSide(
                                        color: AppColors.cardBorder,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                    ),
                                    onPressed: () =>
                                        _chooseDuration(_durationMonths + 1),
                                    child: const Icon(Icons.add, size: 18),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF7ED),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Target Handover: ${DateFormat('dd MMM yyyy').format(targetHandover)} ($_durationMonths months)',
                                style: const TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontFamilyFallback:
                                      AppTypography.fontFamilyFallback,
                                  fontSize: AppTypography.fontSizeCaption,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const Divider(height: 25),
                            Row(
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Disclose budget to bidders?',
                                        style: _formLabelStyle,
                                      ),
                                      SizedBox(height: 3),
                                      Text(
                                        'Blind tender: Contractors submit independent quotations without seeing your budget.',
                                        style: _helperTextStyle,
                                      ),
                                    ],
                                  ),
                                ),
                                Switch.adaptive(
                                  value: _discloseBudget,
                                  onChanged: (value) =>
                                      setState(() => _discloseBudget = value),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 15),
                      BuildZyncButton(
                        text: (widget.directContractorId != null &&
                                widget.directContractorId!.isNotEmpty)
                            ? 'Review & Direct Request'
                            : 'Review & Tender Readiness',
                        icon: Icons.checklist_outlined,
                        onPressed: _review,
                      ),
                      const SizedBox(height: 8),
                      BuildZyncButton(
                        text: state.isSaving
                            ? 'Saving...'
                            : 'Save Draft & Exit',
                        icon: Icons.save_outlined,
                        isOutlined: true,
                        onPressed: state.isSaving ? null : _saveAndExit,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    String hint,
    IconData icon, {
    String? prefix,
  }) => InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, size: 18, color: AppTokens.accentOrange),
    prefixText: prefix,
    filled: true,
    fillColor: AppTokens.backgroundLight,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.innerRadius),
      borderSide: const BorderSide(color: AppTokens.borderLight),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.innerRadius),
      borderSide: const BorderSide(color: AppTokens.borderLight),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.innerRadius),
      borderSide: const BorderSide(color: AppTokens.navyPrimary, width: 1.5),
    ),
  );
}
