import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../domain/models/project_draft.dart';
import '../providers/project_draft_providers.dart';
import '../widgets/draft_step_indicator.dart';

const kDurationQuickChips = [6, 9, 12, 18, 24];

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
  final _budget = TextEditingController(text: '18500000');
  bool _initialized = false;
  bool _discloseBudget = false;
  int _durationMonths = 12;
  int _budgetMinorUnits = 1850000000;
  DateTime _targetStart = DateTime.now().add(const Duration(days: 30));

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  void _load(ProjectDraft draft) {
    if (_initialized) return;
    _initialized = true;
    _budgetMinorUnits = draft.budgetMinorUnits ?? _budgetMinorUnits;
    _budget.text = (_budgetMinorUnits ~/ 100).toString();
    _durationMonths = draft.durationMonths;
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
    setState(() => _durationMonths = months);
    ref
        .read(currentDraftNotifierProvider(widget.projectId).notifier)
        .updateDurationMonths(months);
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

  void _review() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _sync();
    final readinessPath = RoutePaths.projectDraftReadiness.replaceFirst(
      ':projectId',
      widget.projectId,
    );
    final directId = widget.directContractorId;
    final target = (directId != null && directId.isNotEmpty)
        ? '$readinessPath?contractorId=${Uri.encodeComponent(directId)}'
        : readinessPath;
    context.push(target);
  }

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
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: AppColors.cardBorder),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Budget & Construction Schedule',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Define your overall financial ceiling and targeted site mobilization date.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Owner Target Budget (LKR) *',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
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
                            const SizedBox(height: 5),
                            Text(
                              'Formatted: ${Formatters.formatLkr(_budgetMinorUnits)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 15),
                            const Text(
                              'Target Ground-Breaking Date *',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            InkWell(
                              onTap: _chooseDate,
                              child: InputDecorator(
                                decoration: _inputDecoration(
                                  'Tap to select project start date',
                                  Icons.calendar_today_outlined,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      DateFormat('dd MMM yyyy')
                                          .format(_targetStart),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Spacer(),
                                    const Icon(Icons.arrow_drop_down, size: 16),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Requested Handover Duration (Months) *',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Specify how many months from start you expect project handover.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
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
                                      fontSize: 12,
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
                            InputDecorator(
                              decoration: _inputDecoration(
                                'Expected Completion Duration',
                                Icons.event_available_outlined,
                              ),
                              child: Text(
                                '$_durationMonths months',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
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
                                  fontSize: 12,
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
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'Blind tender: Contractors submit independent quotations without seeing your budget.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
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
    prefixIcon: Icon(icon, size: 17, color: AppColors.primary),
    prefixText: prefix,
    filled: true,
    fillColor: const Color(0xFFFAFAFA),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: const BorderSide(color: AppColors.cardBorder),
    ),
  );
}
