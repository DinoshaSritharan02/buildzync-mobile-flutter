import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
import '../../../contractors/domain/models/contractor.dart';
import '../../../contractors/presentation/providers/contractor_providers.dart';
import '../../../projects/domain/models/project_draft.dart';
import '../../../projects/presentation/providers/project_draft_providers.dart';
import '../providers/tender_providers.dart';

class TenderComposerScreen extends ConsumerStatefulWidget {
  const TenderComposerScreen({super.key, required this.projectId});
  final String projectId;

  @override
  ConsumerState<TenderComposerScreen> createState() =>
      _TenderComposerScreenState();
}

class _TenderComposerScreenState extends ConsumerState<TenderComposerScreen> {
  bool _initialized = false;
  int _contractorTab = 0;

  void _init(ProjectDraft draft) {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(contractorFilterProvider.notifier).resetFilters();
      ref.read(tenderComposerProvider.notifier).initFromDraft(draft);
    });
  }

  Future<void> _send(ProjectDraft draft) async {
    final result = await ref
        .read(tenderComposerProvider.notifier)
        .sendTenderInvitations(draft: draft);
    if (!mounted) return;
    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tender invitations sent successfully'),
          backgroundColor: AppColors.success,
        ),
      );
      context.go(
        RoutePaths.tenderTracking.replaceFirst(':projectId', result.projectId),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draftState = ref.watch(
      currentDraftNotifierProvider(widget.projectId),
    );
    final draft = draftState.draft;
    _init(draft);
    final composer = ref.watch(tenderComposerProvider);
    final contractors = ref.watch(contractorListProvider);
    final allLoaded = contractors.value ?? const <Contractor>[];
    final districtEligible = allLoaded
        .where((c) => c.servesDistrict(draft.district))
        .toList();
    final savedEligible = districtEligible.where((c) => c.isSaved).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const BzAppBar(title: 'Tender Invitation Composer'),
      body: AppBackground(
        blueprintOpacity: .04,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
          children: [
            _card(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  color: AppColors.primaryLight,
                  child: const Text(
                    'SCOPE BASELINE V1',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  draft.title.isEmpty ? 'New Project' : draft.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${draft.district} & Suburbs · Category: ${_category(draft.buildingType)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    border: Border.all(color: AppColors.cardBorder),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tender Response & Acceptance Deadlines',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Quotation Submission Deadline:',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final days in const [3, 5, 7, 14])
                            _daysChip(
                              '$days Days${days == 5 ? ' (Standard)' : ''}',
                              days == composer.submissionDeadlineDays,
                              () => ref
                                  .read(tenderComposerProvider.notifier)
                                  .setSubmissionDeadlineDays(days),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Owner Award / Acceptance Closing Window:',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final days in const [5, 10, 14, 30])
                            _daysChip(
                              '$days Days${days == 10 ? ' (Standard)' : ''}',
                              days == composer.awardWindowDays,
                              () => ref
                                  .read(tenderComposerProvider.notifier)
                                  .setAwardWindowDays(days),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Contractors must quote within ${composer.submissionDeadlineDays} days. Acceptance window expires in ${composer.awardWindowDays} days after dispatch.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.warning,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _card(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Select Contractors',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    Text(
                      '${composer.selectedContractorsCount} of 3 Selected',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Invite 2 or 3 verified contractors for comparative bidding (Min 2 required). For a single contractor, use Direct Quote Request on their profile.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _tab(
                        'Serving ${draft.district} (${districtEligible.length})',
                        0,
                      ),
                      _tab('Saved in ${draft.district} (${savedEligible.length})', 1),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                contractors.when(
                  data: (items) {
                    final eligible = items
                        .where((c) => c.servesDistrict(draft.district))
                        .toList();
                    final visible = _contractorTab == 1
                        ? eligible.where((c) => c.isSaved).toList()
                        : eligible;
                    if (visible.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          _contractorTab == 1
                              ? 'No saved contractors currently operate in ${draft.district}. Switch to "Serving ${draft.district}" to view eligible firms.'
                              : 'No verified contractors currently operate in ${draft.district}. Only contractors whose service area covers ${draft.district} can be invited to this tender.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final contractor in visible)
                          _contractorCard(
                            contractor,
                            composer.selectedContractorIds.contains(
                              contractor.id,
                            ),
                          ),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (error, _) => Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('Could not load contractors: $error'),
                  ),
                ),
              ],
            ),
            if (draft.attachments.isNotEmpty) ...[
              const SizedBox(height: 12),
              _card(
                children: [
                  Text(
                    'Documents Shared · ${draft.attachments.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  for (final attachment in draft.attachments)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.description_outlined,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              attachment.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: AppColors.cardBorder, width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (composer.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      composer.errorMessage!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (composer.validationWarning != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      composer.validationWarning!,
                      style: const TextStyle(
                        color: AppColors.warning,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                BuildZyncButton(
                  text: composer.isSubmitting
                      ? 'Sending invitations...'
                      : composer.canSendTender
                          ? 'Send Tender Invitations (${composer.selectedContractorsCount}/3)'
                          : 'Select at least 2 Contractors (${composer.selectedContractorsCount}/3)',
                  icon: Icons.send_outlined,
                  isLoading: composer.isSubmitting,
                  onPressed: composer.canSendTender && !composer.isSubmitting
                      ? () => _send(draft)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _category(String type) {
    if (type.contains('Renovation')) return 'Renovation';
    if (type.contains('Commercial')) return 'Commercial';
    return 'Residential';
  }

  Widget _tab(String label, int index) => Padding(
    padding: const EdgeInsets.only(right: 5),
    child: ChoiceChip(
      label: Text(label),
      selected: _contractorTab == index,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: const Color(0xFFF3F5F7),
      labelStyle: TextStyle(
        fontSize: 12,
        color: _contractorTab == index ? Colors.white : AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) => setState(() => _contractorTab = index),
    ),
  );

  Widget _daysChip(String label, bool selected, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(6),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : Colors.white,
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.cardBorder,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.textSecondary,
        ),
      ),
    ),
  );

  Widget _contractorCard(Contractor contractor, bool selected) => InkWell(
    onTap: () => ref
        .read(tenderComposerProvider.notifier)
        .toggleContractorSelection(contractor.id),
    child: Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFFF7ED) : Colors.white,
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.cardBorder,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Checkbox(
            value: selected,
            activeColor: AppColors.primary,
            visualDensity: VisualDensity.compact,
            onChanged: (_) => ref
                .read(tenderComposerProvider.notifier)
                .toggleContractorSelection(contractor.id),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SafeAssetImage(
              assetPath: contractor.coverAsset,
              width: 42,
              height: 42,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contractor.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${contractor.district} · ${contractor.cidaGrade}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Text(
                  'Location Match',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.star, size: 12, color: AppColors.warning),
          Text(
            contractor.rating.toStringAsFixed(1),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );

  Widget _card({required List<Widget> children}) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.cardBorder),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}
