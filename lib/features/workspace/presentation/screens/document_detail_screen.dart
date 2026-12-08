import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../../../shared/widgets/owner_ui_kit.dart';
import '../../domain/models/project_document.dart';
import '../providers/workspace_providers.dart';
import '../widgets/modern_document_viewer_modal.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';

/// Document Detail, Preview & Revision Acknowledgment Screen (OWN-SCR-022).
/// Displays engineering metadata, interactive sheet zoom modal trigger,
/// exact-revision acknowledgment, and technical clarification comments.
class DocumentDetailScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String documentId;

  const DocumentDetailScreen({
    super.key,
    required this.projectId,
    required this.documentId,
  });

  @override
  ConsumerState<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends ConsumerState<DocumentDetailScreen> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _handleAcknowledge(ProjectDocument doc) async {
    final success = await ref
        .read(workspaceDocumentActionNotifierProvider.notifier)
        .acknowledgeRevision(
          projectId: widget.projectId,
          documentId: widget.documentId,
          revisionNumber: doc.currentRevisionNumber,
        );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Document revision acknowledged successfully.'),
          backgroundColor: AppTokens.emeraldDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      final actionState = ref.read(workspaceDocumentActionNotifierProvider);
      if (actionState is DocumentActionError) {
        if (actionState.isConflict) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const BzDialogHeader(
                title: 'Revision Conflict (409)',
                icon: Icons.warning_amber_rounded,
                iconColor: AppTokens.dangerRed,
                badgeColor: AppTokens.dangerRedLight,
              ),
              content: Text(actionState.message),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ref.invalidate(
                      documentDetailProvider(
                        DocumentQueryKey(
                          projectId: widget.projectId,
                          documentId: widget.documentId,
                        ),
                      ),
                    );
                  },
                  child: const Text('Refresh Document'),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(actionState.message),
              backgroundColor: AppTokens.dangerRed,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _handleSubmitComment(ProjectDocument doc) async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final success = await ref
        .read(workspaceDocumentActionNotifierProvider.notifier)
        .submitComment(
          projectId: widget.projectId,
          documentId: widget.documentId,
          comment: text,
          revisionNumber: doc.currentRevisionNumber,
        );

    if (!mounted) return;

    if (success) {
      _commentController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clarification question submitted.'),
          backgroundColor: AppTokens.navyPrimary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final docKey = DocumentQueryKey(
      projectId: widget.projectId,
      documentId: widget.documentId,
    );

    final docAsync = ref.watch(documentDetailProvider(docKey));
    final revisionsAsync = ref.watch(documentRevisionsProvider(docKey));
    final commentsAsync = ref.watch(documentCommentsProvider(docKey));
    final actionState = ref.watch(workspaceDocumentActionNotifierProvider);

    return docAsync.when(
      loading: () => const Scaffold(
        appBar: BzAppBar(title: 'Loading Document...'),
        body: WorkspaceLoadingView(),
      ),
      error: (err, stack) => Scaffold(
        appBar: const BzAppBar(title: 'Document Unavailable'),
        body: WorkspaceErrorView(
          title: 'Document Not Found',
          message: err,
          onRetry: () => ref.invalidate(documentDetailProvider(docKey)),
          onBack: () => context.pop(),
        ),
      ),
      data: (doc) {
        final isLoadingAction = actionState is DocumentActionLoading;

        return Scaffold(
          backgroundColor: AppTokens.backgroundLight,
          appBar: BzAppBar(
            title: doc.title,
            onBackPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/workspace/${widget.projectId}/documents');
              }
            },
          ),
          body: AppBackground(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.all(AppTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. PDF Document Viewer Hero Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                      border: Border.all(color: AppTokens.borderLight, width: 1.2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x06000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTokens.constructionOrangeLight,
                            borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                          ),
                          child: const Icon(
                            Icons.picture_as_pdf,
                            color: AppTokens.constructionOrange,
                            size: 40,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          doc.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppTokens.navyPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Revision ${doc.currentVersionLabel} · Published ${Formatters.formatDateShort(doc.publishedAt)}',
                          style: const TextStyle(
                            color: AppTokens.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        if (doc.description != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            doc.description!,
                            style: const TextStyle(
                              color: AppTokens.textSecondary,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  side: const BorderSide(color: AppTokens.constructionOrange),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                  ),
                                ),
                                onPressed: () {
                                  ModernDocumentViewerModal.show(
                                    context,
                                    title: doc.title,
                                    documentType: '${doc.category} Blueprint',
                                    subtitle:
                                        'Revision ${doc.currentVersionLabel} · Published ${Formatters.formatDateShort(doc.publishedAt)}',
                                    authorOrIssuer: doc.uploaderRole,
                                    publishedAt: doc.publishedAt,
                                    fileSize: doc.fileSize,
                                    isDownloadPermitted: doc.isDownloadPermitted,
                                    previewAssetPath: doc.previewAssetPath,
                                    previewType: doc.previewType,
                                    documentCode: doc.documentCode,
                                    revisionNumber: doc.currentRevisionNumber,
                                    onDownload: () async {
                                      final path = await ref
                                          .read(workspaceDocumentActionNotifierProvider.notifier)
                                          .downloadDocument(
                                            projectId: widget.projectId,
                                            documentId: doc.id,
                                            revisionNumber: doc.currentRevisionNumber,
                                          );
                                      if (path == null) {
                                        throw Exception('Download failed or restricted.');
                                      }
                                      return path;
                                    },
                                  );
                                },
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                  color: AppTokens.constructionOrange,
                                ),
                                label: const Text(
                                  'Preview Sheet',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppTokens.constructionOrange,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  backgroundColor: AppTokens.navyPrimary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                  ),
                                ),
                                onPressed: () {
                                  ModernDocumentViewerModal.show(
                                    context,
                                    title: doc.title,
                                    documentType: '${doc.category} Blueprint',
                                    subtitle:
                                        'Revision ${doc.currentVersionLabel} · Published ${Formatters.formatDateShort(doc.publishedAt)}',
                                    authorOrIssuer: doc.uploaderRole,
                                    publishedAt: doc.publishedAt,
                                    fileSize: doc.fileSize,
                                    isDownloadPermitted: doc.isDownloadPermitted,
                                    previewAssetPath: doc.previewAssetPath,
                                    previewType: doc.previewType,
                                    documentCode: doc.documentCode,
                                    revisionNumber: doc.currentRevisionNumber,
                                    onDownload: () async {
                                      final path = await ref
                                          .read(workspaceDocumentActionNotifierProvider.notifier)
                                          .downloadDocument(
                                            projectId: widget.projectId,
                                            documentId: doc.id,
                                            revisionNumber: doc.currentRevisionNumber,
                                          );
                                      if (path == null) {
                                        throw Exception('Download failed or restricted.');
                                      }
                                      return path;
                                    },
                                  );
                                },
                                icon: const Icon(
                                  Icons.download_rounded,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Download',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space16),

                  // 2. Revision Acknowledgment Banner (Required vs Acknowledged)
                  if (doc.requiresAcknowledgment && !doc.isAcknowledged) ...[
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                        border: Border.all(
                          color: const Color(0xFFFDE68A),
                          width: 1.2,
                        ),
                      ),
                      padding: const EdgeInsets.all(AppTokens.space16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.notification_important,
                                color: Color(0xFFD97706),
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Revision Acknowledgment Required',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'The Contractor published a new drawing revision. Please formally acknowledge inspection.',
                            style: TextStyle(fontSize: 12, color: AppTokens.navyPrimary),
                          ),
                          const SizedBox(height: 14),
                          BuildZyncButton(
                            isLoading: isLoadingAction,
                            onPressed: () => _handleAcknowledge(doc),
                            text: 'Acknowledge Revision ${doc.currentVersionLabel}',
                            icon: Icons.check_circle_outline,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.space16),
                  ] else if (doc.isAcknowledged) ...[
                    Container(
                      decoration: BoxDecoration(
                        color: AppTokens.emeraldLight,
                        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                        border: Border.all(
                          color: AppTokens.emerald,
                          width: 1.2,
                        ),
                      ),
                      padding: const EdgeInsets.all(AppTokens.space16),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: AppTokens.emeraldDark,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Revision ${doc.currentVersionLabel} Acknowledged',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppTokens.emeraldDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Formally acknowledged on ${Formatters.formatDateTime(doc.acknowledgedAt ?? DateTime.now())}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTokens.emeraldDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppTokens.space16),
                  ],

                  // 3. Revision History Timeline Card
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                      border: Border.all(color: AppTokens.borderLight, width: 1.2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x06000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Revision History',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.navyPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        revisionsAsync.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                          error: (err, _) => Text(
                            'Unable to load revision history: $err',
                            style: const TextStyle(fontSize: 12, color: AppTokens.dangerRed),
                          ),
                          data: (revisions) {
                            if (revisions.isEmpty) {
                              return const Text(
                                'No prior revisions recorded.',
                                style: TextStyle(fontSize: 12, color: AppTokens.textMuted),
                              );
                            }

                            return Column(
                              children: List.generate(revisions.length, (index) {
                                final rev = revisions[index];
                                final isCurrent = rev.isCurrent;
                                final isWithdrawn = rev.status == 'Withdrawn';

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (index > 0)
                                      const Divider(height: 18, color: AppTokens.borderLight),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Icon(
                                                isCurrent
                                                    ? Icons.check_circle
                                                    : (isWithdrawn
                                                        ? Icons.cancel_outlined
                                                        : Icons.history),
                                                size: 16,
                                                color: isCurrent
                                                    ? AppTokens.emerald
                                                    : (isWithdrawn
                                                        ? AppTokens.dangerRed
                                                        : AppTokens.textMuted),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'Revision ${rev.versionLabel} ${isCurrent ? "(Current Active)" : (isWithdrawn ? "(Withdrawn)" : "(Superseded)")}',
                                                  style: TextStyle(
                                                    fontWeight: isCurrent
                                                        ? FontWeight.bold
                                                        : FontWeight.w500,
                                                    color: isCurrent
                                                        ? AppTokens.navyPrimary
                                                        : AppTokens.textMuted,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          flex: 0,
                                          child: Text(
                                            Formatters.formatDateShort(rev.publishedAt),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTokens.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (rev.revisionNotes.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Padding(
                                        padding: const EdgeInsets.only(left: 24),
                                        child: Text(
                                          rev.revisionNotes,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTokens.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              }),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space16),

                  // 4. Version-Bound Comment Thread Card (Drawing Q&A)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                      border: Border.all(color: AppTokens.borderLight, width: 1.2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x06000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Document Q&A Thread',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppTokens.navyPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            commentsAsync.when(
                              data: (comments) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTokens.surfaceSecondary,
                                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                                ),
                                child: Text(
                                  '${comments.length} Entries',
                                  style: const TextStyle(
                                    color: AppTokens.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              loading: () => const SizedBox.shrink(),
                              error: (_, _) => const SizedBox.shrink(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        commentsAsync.when(
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (err, _) => Text(
                            'Unable to load questions: $err',
                            style: const TextStyle(fontSize: 12, color: AppTokens.dangerRed),
                          ),
                          data: (comments) {
                            if (comments.isEmpty) {
                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppTokens.backgroundLight,
                                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                  border: Border.all(color: AppTokens.borderLight),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.chat_bubble_outline,
                                      size: 18,
                                      color: AppTokens.textMuted,
                                    ),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'No questions on this drawing yet. Ask the contractor below.',
                                        style: TextStyle(
                                          color: AppTokens.textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return Column(
                              children: comments.map((c) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: c.isOwner
                                        ? const Color(0xFFF1F5F9)
                                        : const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                    border: Border.all(
                                      color: c.isOwner
                                          ? AppTokens.borderLight
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${c.authorName} (${c.authorRole})',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                                color: AppTokens.navyPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            flex: 0,
                                            child: Text(
                                              Formatters.formatDateTime(c.createdAt),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppTokens.textMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        c.comment,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTokens.navyPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _commentController,
                                style: const TextStyle(fontSize: 13),
                                decoration: InputDecoration(
                                  hintText: 'Ask question on this drawing...',
                                  hintStyle: const TextStyle(
                                    fontSize: 13,
                                    color: AppTokens.textMuted,
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                    borderSide: const BorderSide(color: AppTokens.borderLight),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                    borderSide: const BorderSide(color: AppTokens.borderLight),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                                    borderSide: const BorderSide(color: AppTokens.constructionOrange),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              decoration: BoxDecoration(
                                color: AppTokens.constructionOrange,
                                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.send,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                tooltip: 'Send Comment',
                                onPressed: () => _handleSubmitComment(doc),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space32),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
