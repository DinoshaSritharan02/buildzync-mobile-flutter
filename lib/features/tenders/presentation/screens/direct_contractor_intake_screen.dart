import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
import '../../../contractors/presentation/providers/contractor_providers.dart';
import '../../../projects/domain/models/project_draft.dart';
import '../../../projects/presentation/providers/project_draft_providers.dart';
import '../../../projects/presentation/widgets/tender_description_sheet.dart';
import '../providers/tender_providers.dart';

/// Direct Contractor Quote Request & Draft Resume Screen (OWN-SCR-008).
/// Enforces direct private request targeted to EXACTLY ONE eligible contractor.
class DirectContractorIntakeScreen extends ConsumerStatefulWidget {
  final String contractorId;

  const DirectContractorIntakeScreen({super.key, required this.contractorId});

  @override
  ConsumerState<DirectContractorIntakeScreen> createState() =>
      _DirectContractorIntakeScreenState();
}

class _DirectContractorIntakeScreenState
    extends ConsumerState<DirectContractorIntakeScreen> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedDraftId;
  late final TextEditingController _scopeController;

  @override
  void initState() {
    super.initState();
    _scopeController = TextEditingController();
  }

  @override
  void dispose() {
    _scopeController.dispose();
    super.dispose();
  }

  void _syncControllersFromDraft(ProjectDraft draft) {
    _scopeController.text = draft.scopeDescription;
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

      // Navigate straight to Tender Tracking (OWN-SCR-014) using real server projectId
      context.go(
        RoutePaths.tenderTracking.replaceFirst(':projectId', result.projectId),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final contractorAsync = ref.watch(
      contractorDetailProvider(widget.contractorId),
    );
    final draftsAsync = ref.watch(ownerDraftsListProvider);
    final directState = ref.watch(directIntakeProvider);
    final selectedDraft = draftsAsync.value
        ?.where((draft) => draft.id == _selectedDraftId)
        .firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const BzAppBar(title: 'Request Direct Quotation'),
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
                        child: SafeAssetImage(
                          assetPath: contractor.logoAsset,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          fallbackIcon: Icons.business,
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
                          horizontal: 8,
                          vertical: 4,
                        ),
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
                    if (drafts.isEmpty) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Create and save a project draft before requesting a quotation.',
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () => context.push(
                              RoutePaths.projectIntakeBasic.replaceFirst(
                                ':projectId',
                                'draft_${DateTime.now().millisecondsSinceEpoch}',
                              ),
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('Create Project'),
                          ),
                        ],
                      );
                    }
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
                  error: (_, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Could not load project drafts. Please try again.',
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            ref.invalidate(ownerDraftsListProvider),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Tender description *',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: AppTypography.fontSizeFormLabel,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => TenderDescriptionSheet.show(
                              context,
                              initialDescription: _scopeController.text,
                              onApply: (text) =>
                                  setState(() => _scopeController.text = text),
                            ),
                            icon: const Icon(Icons.mic_none),
                            label: const Text('Voice / Language'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _scopeController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Describe the work you want quoted.',
                        ),
                        validator: (value) => (value?.trim().length ?? 0) < 10
                            ? 'Add at least 10 characters.'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Submit Primary CTA
                ElevatedButton.icon(
                  onPressed: directState.isSubmitting || selectedDraft == null
                      ? null
                      : () {
                          if (!(_formKey.currentState?.validate() ?? false)) {
                            return;
                          }
                          _handleRequestQuotation(
                            selectedDraft.copyWith(
                              scopeDescription: _scopeController.text.trim(),
                            ),
                          );
                        },
                  icon: directState.isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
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
