import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes/route_paths.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../../contractors/presentation/providers/contractor_providers.dart';
import '../../../projects/domain/models/project_draft.dart';
import '../../../projects/presentation/providers/project_draft_providers.dart';
import '../../../projects/presentation/widgets/ai_budget_sanity_card.dart';
import '../../../projects/presentation/widgets/ai_scope_writer_modal.dart';
import '../providers/tender_providers.dart';

/// Direct Contractor Quote Request & Draft Resume Screen (OWN-SCR-008).
/// Enforces direct private request targeted to EXACTLY ONE eligible contractor.
class DirectContractorIntakeScreen extends ConsumerStatefulWidget {
  final String contractorId;

  const DirectContractorIntakeScreen({
    super.key,
    required this.contractorId,
  });

  @override
  ConsumerState<DirectContractorIntakeScreen> createState() =>
      _DirectContractorIntakeScreenState();
}

class _DirectContractorIntakeScreenState
    extends ConsumerState<DirectContractorIntakeScreen> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedDraftId;
  bool _isInlineEditorExpanded = false;

  // New project brief controllers if creating fresh
  late final TextEditingController _titleController;
  late final TextEditingController _scopeController;
  late final TextEditingController _budgetController;
  String _selectedDistrict = 'Colombo';
  int _durationMonths = 12;
  bool _targetBudgetDisclosed = true;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _scopeController = TextEditingController();
    _budgetController = TextEditingController(text: '18500000');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _scopeController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _syncControllersFromDraft(ProjectDraft draft) {
    _titleController.text = draft.title;
    _scopeController.text = draft.scopeDescription;
    _selectedDistrict = draft.district.isNotEmpty ? draft.district : 'Colombo';
    _durationMonths = draft.durationMonths;
    _targetBudgetDisclosed = draft.targetBudgetDisclosed;
    if (draft.budgetMinorUnits != null) {
      _budgetController.text =
          (draft.budgetMinorUnits! / 100).toStringAsFixed(0);
    }
  }

  Future<void> _handleRequestQuotation(ProjectDraft activeDraft) async {
    final directNotifier = ref.read(directIntakeProvider.notifier);

    final result = await directNotifier.dispatchDirectQuotationRequest(
      draft: activeDraft,
      contractorId: widget.contractorId,
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Direct quotation request dispatched successfully!'),
          backgroundColor: AppColors.success,
        ),
      );

      // Navigate straight to Tender Tracking (OWN-SCR-014)
      context.go(
        RoutePaths.tenderTracking.replaceFirst(':projectId', activeDraft.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final contractorAsync =
        ref.watch(contractorDetailProvider(widget.contractorId));
    final draftsAsync = ref.watch(ownerDraftsListProvider);
    final directState = ref.watch(directIntakeProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const BzAppBar(
        title: 'Request Direct Quotation',
      ),
      body: contractorAsync.when(
        data: (contractor) {
          if (contractor == null) {
            return const Center(child: Text('Contractor not found'));
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.space16),
              children: [
                // Contractor Recipient Banner (Locked to 1 Firm)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          contractor.logoAsset,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            width: 44,
                            height: 44,
                            color: AppColors.primaryLight,
                            child: const Icon(Icons.business,
                                color: AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              contractor.companyName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${contractor.cidaGrade} • Direct Quotation Recipient',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Direct RFQ',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Error Message Banner if any
                if (directState.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      directState.errorMessage!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Section Header: Project Selection
                const Text(
                  '1. Select Project to Quote',
                  style: TextStyle(
                    fontSize: AppTokens.fontSizeSectionHeading,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),

                // Mode A: Existing Saved Drafts List
                draftsAsync.when(
                  data: (drafts) {
                    if (drafts.isNotEmpty && _selectedDraftId == null) {
                      // Pre-select first draft
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && _selectedDraftId == null) {
                          setState(() {
                            _selectedDraftId = drafts.first.id;
                            _syncControllersFromDraft(drafts.first);
                          });
                          ref
                              .read(directIntakeProvider.notifier)
                              .selectDraft(drafts.first);
                        }
                      });
                    }

                    return Column(
                      children: drafts.map((draft) {
                        final isSelected = _selectedDraftId == draft.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.cardBorder,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _selectedDraftId = draft.id;
                                _syncControllersFromDraft(draft);
                              });
                              ref
                                  .read(directIntakeProvider.notifier)
                                  .selectDraft(draft);
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textMuted,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          draft.title.isEmpty
                                              ? 'Untitled Draft'
                                              : draft.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: AppColors.navy,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${draft.district} • ${draft.buildingType} • Est. ${Formatters.formatLkr(draft.budgetMinorUnits ?? 0)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (err, _) => Text('Could not load drafts: $err'),
                ),
                const SizedBox(height: 16),

                // Inline Brief Editor Toggle Card
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () {
                          setState(() {
                            _isInlineEditorExpanded = !_isInlineEditorExpanded;
                          });
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(Icons.edit_note,
                                  color: AppColors.navy, size: 22),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Review & Customize Project Brief',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              Icon(
                                _isInlineEditorExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_isInlineEditorExpanded) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Project Title
                              const Text('Project Title *',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13)),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _titleController,
                                decoration: InputDecoration(
                                  hintText: 'e.g. Modern Two-Storey Residence',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Scope of Work with AI Drafter Button
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Scope of Work *',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13)),
                                  TextButton.icon(
                                    onPressed: () {
                                      AiScopeWriterModal.show(
                                        context,
                                        initialPrompt: _scopeController.text,
                                        onApplyScope: (scope) {
                                          setState(() =>
                                              _scopeController.text = scope);
                                        },
                                      );
                                    },
                                    icon: const Icon(Icons.auto_awesome,
                                        size: 14, color: AppColors.primary),
                                    label: const Text(
                                      'AI Scope Writer (AI 02)',
                                      style: TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _scopeController,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  hintText:
                                      'Describe structural specifications, rooms, and finishes...',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Budget & Sanity
                              const Text('Owner Target Budget (LKR) *',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13)),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _budgetController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  hintText: 'e.g. 18500000',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),

                              // AI Budget Sanity Card (AI 03)
                              AiBudgetSanityCard(
                                district: _selectedDistrict,
                                areaSqFt: 2500,
                                buildingType: 'Residential Two-Storey',
                                plannedBudgetMinorUnits:
                                    (int.tryParse(_budgetController.text) ??
                                            18500000) *
                                        100,
                              ),
                              const SizedBox(height: 14),

                              // Budget Disclosure Switch
                              Material(
                                color: Colors.transparent,
                                child: SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text(
                                    'Disclose Target Budget to Contractor',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  subtitle: const Text(
                                    'When enabled, contractor sees your target budget.',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                  value: _targetBudgetDisclosed,
                                  onChanged: (val) {
                                    setState(
                                        () => _targetBudgetDisclosed = val);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Submit Primary CTA
                ElevatedButton.icon(
                  onPressed: directState.isSubmitting
                      ? null
                      : () {
                          // Assemble draft entity
                          final budgetMinor =
                              (int.tryParse(_budgetController.text) ??
                                      18500000) *
                                  100;
                          final draft = ProjectDraft(
                            id: _selectedDraftId ??
                                'draft_${DateTime.now().millisecondsSinceEpoch}',
                            title: _titleController.text.trim().isEmpty
                                ? 'Residential Project'
                                : _titleController.text.trim(),
                            district: _selectedDistrict,
                            detailedLocation: '',
                            scopeDescription: _scopeController.text.trim(),
                            budgetMinorUnits: budgetMinor,
                            targetBudgetDisclosed: _targetBudgetDisclosed,
                            durationMonths: _durationMonths,
                            createdAt: DateTime.now(),
                            updatedAt: DateTime.now(),
                          );
                          _handleRequestQuotation(draft);
                        },
                  icon: directState.isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.send, color: Colors.white),
                  label: Text(
                    directState.isSubmitting
                        ? 'Dispatching Request...'
                        : 'Request Direct Quotation',
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: AppTypography.fontSizeButton,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
