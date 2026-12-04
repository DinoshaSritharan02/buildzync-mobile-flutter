import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../providers/workspace_providers.dart';
import 'document_card.dart';
import 'workspace_error_view.dart';

/// Workspace Tab 2 — Drawings & Documents (OWN-SCR-021).
/// Displays PM-published architectural, structural, MEP drawings, lab QA reports,
/// with horizontal category filtering, revision badges, and preview/download modals.
class DocumentsTabView extends ConsumerStatefulWidget {
  final String projectId;

  const DocumentsTabView({
    super.key,
    required this.projectId,
  });

  @override
  ConsumerState<DocumentsTabView> createState() => _DocumentsTabViewState();
}

class _DocumentsTabViewState extends ConsumerState<DocumentsTabView> {
  final List<String> _categories = const [
    'All',
    'Architectural',
    'Structural',
    'MEP',
    'Lab Reports',
    'Contracts',
  ];

  @override
  Widget build(BuildContext context) {
    final selectedCategory = ref.watch(workspaceDocumentCategoryFilterProvider);

    // Filtered documents
    final filteredAsync = ref.watch(
      projectDocumentsProvider(
        DocumentFilterQueryKey(
          projectId: widget.projectId,
          category: selectedCategory == 'All' ? null : selectedCategory,
        ),
      ),
    );

    // Total documents count for badge
    final allDocsAsync = ref.watch(
      projectDocumentsProvider(
        DocumentFilterQueryKey(
          projectId: widget.projectId,
          category: null,
        ),
      ),
    );

    final totalCount = allDocsAsync.asData?.value.length ?? 0;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(projectDocumentsProvider);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Row: Title & Total Count Badge
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Published Documents',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTokens.navyPrimary,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppTokens.space8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTokens.surfaceSecondary,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                  child: Text(
                    '$totalCount Official Files',
                    style: const TextStyle(
                      color: AppTokens.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space12),

            // Horizontal Category Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              child: Row(
                children: _categories.map((cat) {
                  final isSelected = selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      selectedColor: AppTokens.constructionOrange,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: isSelected ? AppTokens.constructionOrange : AppTokens.borderLight,
                      ),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppTokens.navyPrimary,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 12,
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          ref
                              .read(workspaceDocumentCategoryFilterProvider.notifier)
                              .setCategory(cat);
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppTokens.space16),

            // Document List Async Rendering
            filteredAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, stack) => WorkspaceErrorView(
                title: 'Unable to Load Documents',
                message: err,
                onRetry: () => ref.invalidate(projectDocumentsProvider),
              ),
              data: (docs) {
                if (docs.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                      border: Border.all(color: AppTokens.borderLight),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.folder_open_outlined,
                          size: 40,
                          color: AppTokens.textMuted,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No documents published in this category.',
                          style: TextStyle(
                            color: AppTokens.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: docs
                      .map(
                        (doc) => DocumentCard(
                          document: doc,
                          onDownload: () => ref
                              .read(workspaceRepositoryProvider)
                              .downloadDocumentRevision(
                                projectId: widget.projectId,
                                documentId: doc.id,
                                revisionNumber: doc.currentRevisionNumber,
                              ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: AppTokens.space32),
          ],
        ),
      ),
    );
  }
}
