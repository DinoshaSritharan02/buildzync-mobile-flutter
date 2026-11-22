import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/routes/route_paths.dart';
import '../../../core/utils/formatters.dart';
import '../../../mock/fixtures/active_project_fixture.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/bz_app_bar.dart';
import '../../../shared/widgets/bz_card.dart';
import '../../../shared/widgets/dual_progress_bar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../domain/models/project_draft.dart';
import 'providers/project_draft_providers.dart';

/// My Projects Screen (OWN-SCR-009)
/// Displays Owner's Active Projects (Dev6) alongside Drafts & Tenders (Dev5 M2-06).
class MyProjectsScreen extends ConsumerWidget {
  const MyProjectsScreen({super.key});

  void _createNewDraft(BuildContext context) {
    final newDraftId = 'draft_${DateTime.now().millisecondsSinceEpoch}';
    context.push(
      RoutePaths.projectIntakeBasic.replaceFirst(':projectId', newDraftId),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeProject = ActiveProjectFixture.colomboVilla;
    final draftsAsync = ref.watch(ownerDraftsListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: BzAppBar(
        title: 'My Projects',
        showBackButton: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Account & Profile',
            onPressed: () => context.push(RoutePaths.profile),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Create New Project Draft',
            onPressed: () => _createNewDraft(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createNewDraft(context),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Create Project',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(ownerDraftsListProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.all(AppTokens.space16),
          children: [
            const Text(
              'Active Projects',
              style: TextStyle(
                fontSize: AppTokens.fontSizeSectionHeading,
                fontWeight: FontWeight.bold,
                color: AppTokens.textPrimary,
              ),
            ),
            const SizedBox(height: AppTokens.space12),

            // Active Project Card -> Navigates to Dev6's Workspace
            BzCard(
              onTap: () {
                context.go(
                  RoutePaths.workspace
                      .replaceFirst(':projectId', activeProject.id),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          activeProject.title,
                          style: const TextStyle(
                            fontSize: AppTokens.fontSizeCardTitle,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.textPrimary,
                          ),
                        ),
                      ),
                      StatusBadge(status: activeProject.status),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space4),
                  Text(
                    '${activeProject.contractorName} (${activeProject.contractorGrade})',
                    style: const TextStyle(
                      fontSize: AppTokens.fontSizeSecondaryBody,
                      color: AppTokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 14, color: AppTokens.textMuted),
                      const SizedBox(width: AppTokens.space4),
                      Text(
                        activeProject.siteLocation,
                        style: const TextStyle(
                          fontSize: AppTokens.fontSizeCaption,
                          color: AppTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space12),
                  DualProgressBar(
                    reportedProgress: activeProject.reportedProgress,
                    acceptedProgress: activeProject.acceptedProgress,
                  ),
                  const SizedBox(height: AppTokens.space12),
                  const Divider(),
                  const SizedBox(height: AppTokens.space8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Value: ${Formatters.formatLkr(activeProject.contractAmountMinorUnits)}',
                        style: const TextStyle(
                          fontSize: AppTokens.fontSizeSecondaryBody,
                          fontWeight: FontWeight.w600,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                      const Row(
                        children: [
                          Text(
                            'Open Workspace',
                            style: TextStyle(
                              fontSize: AppTokens.fontSizeCaption,
                              fontWeight: FontWeight.w600,
                              color: AppTokens.infoBlue,
                            ),
                          ),
                          Icon(Icons.arrow_forward_ios,
                              size: 12, color: AppTokens.infoBlue),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space24),

            // Tenders & Drafts Section (Dev5 M2-06)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tenders & Drafts',
                  style: TextStyle(
                    fontSize: AppTokens.fontSizeSectionHeading,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.textPrimary,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _createNewDraft(context),
                  icon: const Icon(Icons.add, size: 16, color: AppColors.primary),
                  label: const Text(
                    'New Draft',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: AppTypography.fontSizeCaption,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space8),

            // Dynamic Drafts List from Repository
            draftsAsync.when(
              data: (drafts) {
                if (drafts.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.folder_open_outlined,
                            size: 40, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        const Text(
                          'No saved project drafts yet',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppTypography.fontSizeSecondaryBody,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Start your construction project draft with AI-assisted scope and budget benchmarks.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppTypography.fontSizeCaption,
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => _createNewDraft(context),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Create First Project Draft'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: drafts
                      .map((draft) => _buildDraftCard(context, draft))
                      .toList(),
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('Failed to load drafts: $err'),
              ),
            ),
            const SizedBox(height: 80), // Padding for FAB
          ],
        ),
      ),
    );
  }

  Widget _buildDraftCard(BuildContext context, ProjectDraft draft) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: BzCard(
        onTap: () {
          // Open Draft Readiness or Wizard directly
          context.push(
            RoutePaths.projectDraftReadiness
                .replaceFirst(':projectId', draft.id),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    draft.title.isEmpty ? 'Untitled Draft' : draft.title,
                    style: const TextStyle(
                      fontSize: AppTokens.fontSizeCardTitle,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                const StatusBadge(status: 'DRAFT'),
              ],
            ),
            const SizedBox(height: AppTokens.space4),
            Text(
              '${draft.district} • ${draft.buildingType} (${draft.finishTier})',
              style: const TextStyle(
                fontSize: AppTokens.fontSizeCaption,
                color: AppTokens.textSecondary,
              ),
            ),
            if (draft.scopeDescription.isNotEmpty) ...[
              const SizedBox(height: AppTokens.space8),
              Text(
                draft.scopeDescription,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: AppTokens.fontSizeCaption,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: AppTokens.space12),
            const Divider(height: 1),
            const SizedBox(height: AppTokens.space8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Est. Budget: ${Formatters.formatLkr(draft.budgetMinorUnits ?? 0)}',
                  style: const TextStyle(
                    fontSize: AppTokens.fontSizeSecondaryBody,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.navyPrimary,
                  ),
                ),
                Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        context.push(
                          RoutePaths.projectIntakeBasic
                              .replaceFirst(':projectId', draft.id),
                        );
                      },
                      child: const Text('Edit'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        context.push(
                          RoutePaths.projectDraftReadiness
                              .replaceFirst(':projectId', draft.id),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: const Text('Resume Draft'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
