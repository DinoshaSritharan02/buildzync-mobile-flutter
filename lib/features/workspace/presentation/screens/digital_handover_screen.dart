import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../domain/models/digital_handover_package.dart';
import '../providers/workspace_providers.dart';
import '../widgets/modern_document_viewer_modal.dart';
import '../widgets/workspace_error_view.dart';
import '../widgets/workspace_loading_view.dart';
import 'access_denied_screen.dart';

/// Screen implementing OWN-SCR-031: Digital Handover & Contractor Review Portal (M8-03).
/// Allows Project Owners to review completion checklists, warranty documents,
/// as-built drawings, return packages for rectification (Form F11), acknowledge
/// final handover packages with exact versioning, and rate contractors (Form F15).
class DigitalHandoverScreen extends ConsumerStatefulWidget {
  final String projectId;
  final bool enableSimulationToolbar;

  const DigitalHandoverScreen({
    super.key,
    required this.projectId,
    this.enableSimulationToolbar = false,
  });

  @override
  ConsumerState<DigitalHandoverScreen> createState() => _DigitalHandoverScreenState();
}

class _DigitalHandoverScreenState extends ConsumerState<DigitalHandoverScreen> {
  bool _isActionInProgress = false;

  Future<String> _downloadHandoverDocument(String title, String downloadUrl) async {
    final trimmed = downloadUrl.trim();
    if (trimmed.isEmpty) {
      throw StateError('No download URL is attached to this handover document.');
    }
    final dio = ref.read(dioProvider);
    final resolvedUrl = trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : '${dio.options.baseUrl.replaceFirst(RegExp(r'/+$'), '')}/${trimmed.replaceFirst(RegExp(r'^/+'), '')}';
    final response = await dio.get<List<int>>(
      resolvedUrl,
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw StateError('Downloaded file was empty.');
    }
    final safeName = title.replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
    final file = File('${Directory.systemTemp.path}/$safeName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Widget build(BuildContext context) {
    final handoverAsync = ref.watch(workspaceHandoverProvider(widget.projectId));
    final historyAsync = ref.watch(workspaceHandoverHistoryProvider(widget.projectId));

    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: const BzAppBar(
        title: 'Digital Handover Review',
        showBackButton: true,
      ),
      body: handoverAsync.when(
        loading: () => const WorkspaceLoadingView(
          message: 'Loading handover dossier & completion records...',
        ),
        error: (err, stack) {
          if (err is ForbiddenException ||
              err.toString().contains('Access denied') ||
              err.toString().contains('Forbidden')) {
            return AccessDeniedScreen(
              attemptedRoute: '/project/${widget.projectId}/actions/handover',
              denialReason: 'Access denied. You do not have permission to view this project or action.',
              currentProjectId: widget.projectId,
            );
          }
          if (err is NotFoundException) {
            return _buildHandoverAwaitingPublishView();
          }
          return WorkspaceErrorView(
            title: 'Unable to Load Handover Package',
            message: err,
            onRetry: () {
              ref.invalidate(workspaceHandoverProvider(widget.projectId));
              ref.invalidate(workspaceHandoverHistoryProvider(widget.projectId));
            },
          );
        },
        data: (package) {
          final history = historyAsync.asData?.value ?? [];

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(workspaceHandoverProvider(widget.projectId));
              ref.invalidate(workspaceHandoverHistoryProvider(widget.projectId));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppTokens.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Handover Package Header Card
                  _buildPackageHeaderCard(package),
                  const SizedBox(height: AppTokens.space16),

                  // 2. Returned for Rectification Notice (if returned)
                  if (package.status == HandoverStatus.returnedForCompletion) ...[
                    _buildReturnedAlertBanner(package),
                    const SizedBox(height: AppTokens.space16),
                  ],

                  // 3. Completion & Closeout Checklist Card
                  _buildChecklistCard(package),
                  const SizedBox(height: AppTokens.space16),

                  // 4. Warranty & Guarantee Documents Card
                  _buildDocumentSectionCard(
                    title: 'Warranties & Guarantees',
                    count: package.warrantyDocuments.length,
                    icon: Icons.shield_outlined,
                    iconColor: AppTokens.infoBlue,
                    documents: package.warrantyDocuments,
                    emptyMessage: 'No warranty certificates attached.',
                  ),
                  const SizedBox(height: AppTokens.space16),

                  // 5. As-Built Technical Drawings Card
                  _buildDocumentSectionCard(
                    title: 'As-Built Technical Drawings',
                    count: package.asBuiltDrawings.length,
                    icon: Icons.architecture_outlined,
                    iconColor: AppTokens.navyPrimary,
                    documents: package.asBuiltDrawings,
                    emptyMessage: 'No as-built drawings attached.',
                  ),
                  const SizedBox(height: AppTokens.space16),

                  // 6. Operation & Maintenance Manuals Card
                  _buildDocumentSectionCard(
                    title: 'Operation & Maintenance Manuals',
                    count: package.operationManuals.length,
                    icon: Icons.menu_book_outlined,
                    iconColor: AppTokens.constructionOrange,
                    documents: package.operationManuals,
                    emptyMessage: 'No operation manuals attached.',
                  ),
                  const SizedBox(height: AppTokens.space16),

                  // 7. Outstanding Defects Banner (if any)
                  if (package.outstandingDefects.isNotEmpty) ...[
                    _buildOutstandingDefectsCard(package),
                    const SizedBox(height: AppTokens.space16),
                  ],

                  // 8. Handover Status Actions / Decision Panel
                  _buildActionsPanel(package),
                  const SizedBox(height: AppTokens.space24),

                  // 9. Completion & Handover Status History Card
                  _buildHistoryCard(history),
                  const SizedBox(height: AppTokens.space24),

                  // 10. Simulation Toolbar (For Developer & QA Testing Only in Non-Release Mode)
                  if (widget.enableSimulationToolbar && !kReleaseMode) ...[
                    _buildSimulationToolbar(package),
                    const SizedBox(height: AppTokens.space32),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHandoverAwaitingPublishView() {
    final projectAsync = ref.watch(workspaceProjectProvider(widget.projectId));
    final project = projectAsync.asData?.value;
    final totalMs = project?.resolvedTotalMilestonesCount ?? 0;
    final doneMs = project?.resolvedCompletedMilestonesCount ?? 0;
    final allDone = project?.isAllMilestonesCompleted ?? false;
    final acceptedPct = ((project?.acceptedProgress ?? 0.0) * 100).round();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.space24),
        child: Container(
          padding: const EdgeInsets.all(AppTokens.space20),
          decoration: BoxDecoration(
            color: AppTokens.surfaceWhite,
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            border: Border.all(color: AppTokens.borderLight),
            boxShadow: AppTokens.shadowSm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: allDone ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  allDone ? Icons.hourglass_top_rounded : Icons.lock_outline_rounded,
                  size: 32,
                  color: allDone ? AppTokens.emeraldDark : AppTokens.amberDark,
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              Text(
                allDone
                    ? 'All Milestones 100% Completed'
                    : 'Digital Handover Locked ($acceptedPct% Accepted)',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTokens.navyPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                allDone
                    ? 'Every milestone ($doneMs/$totalMs) is 100% accepted. Waiting for Contractor PM to upload Warranties, Completion Certificates, and As-Built Drawings for your final handover review.'
                    : 'Digital Handover unlocks after every construction milestone ($doneMs/$totalMs completed) and all tasks reach 100% Owner acceptance.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTokens.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              OutlinedButton.icon(
                onPressed: () {
                  ref.invalidate(workspaceHandoverProvider(widget.projectId));
                  ref.invalidate(workspaceProjectProvider(widget.projectId));
                },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh Handover Status'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // SECTION BUILDERS
  // ==========================================

  Widget _buildPackageHeaderCard(DigitalHandoverPackage package) {
    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${package.title} (v${package.version})',
                  key: const Key('handover_package_title'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.navyPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Final Stage',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF166534),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            'Submitted on ${Formatters.formatDateShort(package.submissionDate)}',
            style: const TextStyle(
              color: AppTokens.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          Container(
            padding: const EdgeInsets.all(AppTokens.space12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 18,
                  color: Color(0xFF2563EB),
                ),
                const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: Text(
                    package.dossierSummary,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF1E40AF),
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReturnedAlertBanner(DigitalHandoverPackage package) {
    return Container(
      key: const Key('handover_returned_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.assignment_return_rounded,
                color: AppTokens.amberDark,
                size: 20,
              ),
              const SizedBox(width: AppTokens.space8),
              const Expanded(
                child: Text(
                  'Returned to Contractor for Rectification',
                  style: TextStyle(
                    color: Color(0xFF92400E),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTokens.amberLight,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'v${package.version}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTokens.amberDark,
                  ),
                ),
              ),
            ],
          ),
          if (package.returnReason != null && package.returnReason!.isNotEmpty) ...[
            const SizedBox(height: AppTokens.space8),
            Text(
              'Reason: ${package.returnReason}',
              key: const Key('handover_return_reason_text'),
              style: const TextStyle(
                color: Color(0xFF92400E),
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ],
          if (package.returnedAt != null) ...[
            const SizedBox(height: AppTokens.space4),
            Text(
              'Returned on ${Formatters.formatDateTime(package.returnedAt!)}',
              style: const TextStyle(
                color: AppTokens.amberDark,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChecklistCard(DigitalHandoverPackage package) {
    final completedCount = package.checklistItems.where((i) => i.isCompleted).length;
    final totalCount = package.checklistItems.length;

    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Completion & Closeout Checklist',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.navyPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: completedCount == totalCount
                        ? AppTokens.successGreen.withValues(alpha: 0.12)
                        : AppTokens.amberLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$completedCount/$totalCount Complete',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: completedCount == totalCount
                          ? AppTokens.successGreen
                          : AppTokens.amberDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          ...package.checklistItems.map((item) {
            return InkWell(
              key: Key('handover_checklist_item_${item.id}'),
              onTap: item.isCompleted
                  ? () {
                      ModernDocumentViewerModal.show(
                        context,
                        title: item.documentTitle ?? '${item.title}.pdf',
                        documentType: item.documentType ?? 'Statutory Compliance Record',
                        subtitle: item.documentSubtitle ??
                            'Official verified certificate and engineering sign-off for ${item.title}.',
                        authorOrIssuer: item.authorOrIssuer ??
                            'Municipal Council & Chartered Lead Engineer',
                        isDownloadPermitted: false,
                      );
                    }
                  : null,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(
                  children: [
                    Icon(
                      item.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: item.isCompleted ? AppTokens.successGreen : AppTokens.textMuted,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: item.isCompleted ? FontWeight.w600 : FontWeight.w400,
                              color: item.isCompleted ? AppTokens.navyPrimary : AppTokens.textMuted,
                            ),
                          ),
                          if (item.description != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              item.description!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTokens.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (item.isCompleted) ...[
                      const SizedBox(width: AppTokens.space6),
                      const Icon(
                        Icons.visibility_outlined,
                        size: 16,
                        color: AppTokens.infoBlue,
                      ),
                    ] else if (item.isRequired) ...[
                      const SizedBox(width: AppTokens.space6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTokens.amberLight,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Required',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.amberDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDocumentSectionCard({
    required String title,
    required int count,
    required IconData icon,
    required Color iconColor,
    required List<HandoverDocument> documents,
    required String emptyMessage,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.navyPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count Documents',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: iconColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          if (documents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                emptyMessage,
                style: const TextStyle(fontSize: 12, color: AppTokens.textMuted),
              ),
            )
          else
            ...documents.map(
              (doc) => Container(
                key: Key('handover_doc_${doc.id}'),
                margin: const EdgeInsets.only(bottom: AppTokens.space8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(color: AppTokens.borderLight),
                ),
                child: InkWell(
                  onTap: () {
                    final hasDownloadUrl =
                        doc.downloadUrl != null && doc.downloadUrl!.trim().isNotEmpty;
                    ModernDocumentViewerModal.show(
                      context,
                      title: doc.title,
                      documentType: doc.documentType,
                      subtitle: doc.subtitle ?? 'Published official handover document.',
                      authorOrIssuer: doc.authorOrIssuer,
                      fileSize: doc.fileSize ?? '2.4 MB',
                      isDownloadPermitted: hasDownloadUrl,
                      onDownload: hasDownloadUrl
                          ? () => _downloadHandoverDocument(doc.title, doc.downloadUrl!)
                          : null,
                    );
                  },
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Icon(icon, color: iconColor, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doc.title,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTokens.navyPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${doc.authorOrIssuer} · ${doc.fileSize ?? "PDF"}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Preview or download ${doc.title}',
                          icon: Icon(Icons.download_outlined, size: 18, color: iconColor),
                          onPressed: () {
                            final hasDownloadUrl =
                                doc.downloadUrl != null && doc.downloadUrl!.trim().isNotEmpty;
                            ModernDocumentViewerModal.show(
                              context,
                              title: doc.title,
                              documentType: doc.documentType,
                              authorOrIssuer: doc.authorOrIssuer,
                              fileSize: doc.fileSize ?? '2.4 MB',
                              isDownloadPermitted: hasDownloadUrl,
                              onDownload: hasDownloadUrl
                                  ? () => _downloadHandoverDocument(doc.title, doc.downloadUrl!)
                                  : null,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOutstandingDefectsCard(DigitalHandoverPackage package) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
      ),
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFD97706),
                size: 18,
              ),
              SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  'Outstanding Defects (Retained Liability)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB45309),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...package.outstandingDefects.map(
            (defect) => Padding(
              padding: const EdgeInsets.only(left: 24, bottom: 4),
              child: Text(
                '• $defect',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF92400E),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsPanel(DigitalHandoverPackage package) {
    if (package.status == HandoverStatus.published) {
      final canAck = package.canAcknowledge;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!canAck) ...[
            Container(
              padding: const EdgeInsets.all(AppTokens.space12),
              decoration: BoxDecoration(
                color: AppTokens.amberLight,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppTokens.amber.withValues(alpha: 0.4)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, size: 18, color: AppTokens.amberDark),
                  SizedBox(width: AppTokens.space8),
                  Expanded(
                    child: Text(
                      'Statutory closeout checklist is incomplete. All mandatory certificates must be signed off before acknowledgement.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTokens.amberDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          ElevatedButton.icon(
            key: const Key('handover_acknowledge_button'),
            onPressed: (_isActionInProgress || !canAck)
                ? () {
                    if (!canAck) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Cannot acknowledge: Statutory completion checklist items are incomplete.',
                          ),
                          backgroundColor: AppTokens.dangerRed,
                        ),
                      );
                    }
                  }
                : () => _confirmAndAcknowledgeHandover(package),
            style: ElevatedButton.styleFrom(
              backgroundColor: canAck ? AppTokens.successGreen : AppTokens.borderMedium,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
            ),
            icon: _isActionInProgress
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.verified_rounded, size: 20),
            label: const Text(
              'Acknowledge Handover Package',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('handover_return_button'),
            onPressed: _isActionInProgress
                ? null
                : () => _showReturnHandoverDialog(package),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTokens.navyPrimary,
              side: const BorderSide(color: AppTokens.borderMedium),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
            ),
            icon: const Icon(Icons.assignment_return_outlined, size: 20),
            label: const Text(
              'Return for Rectification (Form F11)',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );
    } else if (package.status == HandoverStatus.returnedForCompletion) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            key: const Key('handover_accept_after_rectification_button'),
            onPressed: _isActionInProgress
                ? null
                : () => _confirmAndAcknowledgeHandover(package),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTokens.successGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
            ),
            icon: const Icon(Icons.verified_rounded, size: 20),
            label: const Text(
              'Accept After Rectification',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('handover_return_again_button'),
            onPressed: _isActionInProgress
                ? null
                : () => _showReturnHandoverDialog(package),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTokens.amberDark,
              side: const BorderSide(color: AppTokens.amberDark),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
            ),
            icon: const Icon(Icons.edit_note_outlined, size: 20),
            label: const Text(
              'Update Rectification Instructions',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );
    } else if (package.status == HandoverStatus.acknowledged ||
        package.status == HandoverStatus.completed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  color: Color(0xFF166534),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    package.status == HandoverStatus.completed
                        ? 'Project officially completed & closed out.'
                        : (package.acknowledgedAt != null
                            ? 'Handover formally acknowledged on ${Formatters.formatDateTime(package.acknowledgedAt!)}.'
                            : 'Handover formally acknowledged by Owner.'),
                    style: const TextStyle(
                      color: Color(0xFF166534),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildContractorReviewSection(package),
        ],
      );
    } else {
      // Draft mode
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTokens.surfaceSecondary,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppTokens.borderLight),
        ),
        child: const Text(
          'Handover package is in preparation by contractor.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTokens.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
  }

  Widget _buildContractorReviewSection(DigitalHandoverPackage package) {
    if (package.ownerRating != null) {
      final stars = package.ownerRating!.round().clamp(1, 5);
      return Container(
        key: const Key('handover_verified_review_card'),
        padding: const EdgeInsets.all(AppTokens.space16),
        decoration: BoxDecoration(
          color: AppTokens.surfaceWhite,
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          border: Border.all(color: const Color(0xFFFDE68A), width: 1.4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        size: 14,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        package.isReviewVerifiedByPlatform
                            ? 'Platform-Verified Review'
                            : 'Submitted Owner Review',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    5,
                    (i) => Icon(
                      i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 18,
                      color: const Color(0xFFF59E0B),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              package.ownerReviewComment ?? 'Verified digital handover accepted by owner.',
              key: const Key('handover_review_comment_text'),
              style: const TextStyle(
                fontSize: 13,
                color: AppTokens.textPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            OutlinedButton.icon(
              key: const Key('handover_edit_review_button'),
              onPressed: () => _openContractorReviewPortal(package),
              icon: const Icon(Icons.edit_note, size: 16),
              label: const Text('Edit Rating & Comments'),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const Key('handover_unreviewed_prompt_card'),
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 22),
              SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  'Rate & Review Contractor Performance',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.navyPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space6),
          const Text(
            'Share your verified rating and feedback on build quality, adherence to drawings, and completion readiness.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppTokens.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          ElevatedButton.icon(
            key: const Key('handover_open_review_portal_button'),
            onPressed: () => _openContractorReviewPortal(package),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTokens.amberDark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
            ),
            icon: const Icon(Icons.rate_review_outlined, size: 18),
            label: const Text(
              'Open Review & Rating Portal (Form F15)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(List<HandoverHistoryEvent> history) {
    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: AppTokens.borderLight, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Handover & Completion History',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.navyPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTokens.navyPrimary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${history.length} Events',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTokens.navyPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          if (history.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No events recorded yet.',
                style: TextStyle(fontSize: 12, color: AppTokens.textMuted),
              ),
            )
          else
            ...history.map((event) {
              final isPositive = event.eventType == HandoverEventType.acknowledged ||
                  event.eventType == HandoverEventType.projectCompleted;
              final isWarning = event.eventType == HandoverEventType.returned;

              final Color eventColor = isPositive
                  ? AppTokens.successGreen
                  : (isWarning ? AppTokens.amberDark : AppTokens.infoBlue);

              return Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: eventColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  event.summary,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppTokens.navyPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppTokens.borderLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'v${event.version}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppTokens.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${event.actorRole} · ${Formatters.formatDateTime(event.timestamp)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTokens.textSecondary,
                            ),
                          ),
                          if (event.details != null && event.details!.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              event.details!,
                              style: TextStyle(
                                fontSize: 12,
                                color: isWarning ? AppTokens.amberDark : AppTokens.textSecondary,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSimulationToolbar(DigitalHandoverPackage package) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.borderMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.developer_mode, size: 14, color: AppTokens.textSecondary),
              SizedBox(width: 4),
              Text(
                'DEV / SIMULATION TOOLBAR (M8-03)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const Key('handover_simulate_pm_publish_button'),
                onPressed: () async {
                  try {
                    await ref
                        .read(workspaceHandoverActionNotifierProvider.notifier)
                        .simulatePmPublishRevisedHandover(
                          projectId: widget.projectId,
                          packageId: package.id,
                          newVersion: package.version + 1,
                          revisedChecklist: package.checklistItems
                              .map((c) => c.copyWith(isCompleted: true))
                              .toList(),
                          publicationNote: 'PM rectified all checklist requirements.',
                        );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Simulated PM publishing revised package v2.'),
                          backgroundColor: AppTokens.infoBlue,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e'), backgroundColor: AppTokens.dangerRed),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.published_with_changes, size: 14),
                label: const Text('Simulate PM Publish Revised v2', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                key: const Key('handover_simulate_backend_complete_button'),
                onPressed: () async {
                  try {
                    await ref
                        .read(workspaceHandoverActionNotifierProvider.notifier)
                        .simulateBackendCompleteProject(
                          projectId: widget.projectId,
                          packageId: package.id,
                        );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Simulated backend completing project.'),
                          backgroundColor: AppTokens.successGreen,
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e'), backgroundColor: AppTokens.dangerRed),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.task_alt, size: 14),
                label: const Text('Simulate Project Complete', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // DIALOGS & ACTIONS
  // ==========================================

  Future<void> _confirmAndAcknowledgeHandover(DigitalHandoverPackage package) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.radiusLg)),
        title: Row(
          children: [
            const Icon(Icons.verified_user_outlined, color: AppTokens.successGreen, size: 22),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Text('Acknowledge Package v${package.version}'),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You are acknowledging Handover Package v${package.version} as reviewed and accepted.',
              style: const TextStyle(fontSize: 13.5, color: AppTokens.textPrimary),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
              child: const Text(
                '• Guarantees and transferrable warranties become active.\n• Authority compliance certificates are archived.\n• Enables contractor performance rating portal.',
                style: TextStyle(fontSize: 12, color: Color(0xFF166534), height: 1.35),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const Key('handover_confirm_acknowledge_button'),
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTokens.successGreen,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Acknowledgement'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isActionInProgress = true);
    try {
      final success = await ref
          .read(workspaceHandoverActionNotifierProvider.notifier)
          .acknowledgeHandover(
            projectId: widget.projectId,
            packageId: package.id,
            expectedVersion: package.version,
          );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Handover Package v${package.version} successfully acknowledged!'),
            backgroundColor: AppTokens.successGreen,
          ),
        );
        // Prompt contractor review
        final updatedPackage = await ref.read(workspaceHandoverProvider(widget.projectId).future);
        if (mounted) {
          _openContractorReviewPortal(updatedPackage);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Acknowledgement failed: $e'),
            backgroundColor: AppTokens.dangerRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isActionInProgress = false);
      }
    }
  }

  void _showReturnHandoverDialog(DigitalHandoverPackage package) {
    final reasonController = TextEditingController(
      text: package.outstandingDefects.isNotEmpty
          ? 'Please complete pending checklist items and resolve listed defects prior to sign-off.'
          : '',
    );
    String? validationError;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          key: const Key('handover_return_dialog'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTokens.radiusLg)),
          title: const Row(
            children: [
              Icon(Icons.assignment_return_outlined, color: AppTokens.amberDark, size: 22),
              SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  'Return for Rectification (Form F11)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Specify what must be completed, rectified or documented before final handover acceptance:',
                style: TextStyle(fontSize: 12.5, color: AppTokens.textSecondary),
              ),
              const SizedBox(height: AppTokens.space12),
              TextField(
                key: const Key('handover_return_reason_field'),
                controller: reasonController,
                maxLines: 4,
                onChanged: (_) {
                  if (validationError != null) {
                    setDialogState(() => validationError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Rectification Instructions *',
                  hintText: 'e.g. COC Certificate missing seal, defect item 14 unresolved...',
                  errorText: validationError,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const Key('handover_return_submit_button'),
              onPressed: () async {
                final reason = reasonController.text.trim();
                if (reason.isEmpty) {
                  setDialogState(() {
                    validationError = 'Please provide a specific rectification reason.';
                  });
                  return;
                }

                Navigator.pop(dialogCtx);
                setState(() => _isActionInProgress = true);
                try {
                  final success = await ref
                      .read(workspaceHandoverActionNotifierProvider.notifier)
                      .returnHandoverForRectification(
                        projectId: widget.projectId,
                        packageId: package.id,
                        expectedVersion: package.version,
                        reason: reason,
                      );

                  if (success && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Handover Package v${package.version} returned to contractor for rectification.'),
                        backgroundColor: AppTokens.amberDark,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Return request failed: $e'),
                        backgroundColor: AppTokens.dangerRed,
                      ),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() => _isActionInProgress = false);
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTokens.amberDark,
                foregroundColor: Colors.white,
              ),
              child: const Text('Return Package'),
            ),
          ],
        ),
      ),
    );
  }

  void _openContractorReviewPortal(DigitalHandoverPackage package) {
    int selectedStars = (package.ownerRating?.round().clamp(1, 5)) ?? 5;
    final commentController = TextEditingController(
      text: package.ownerReviewComment ?? '',
    );
    final selectedTags = <String>{'Quality Finishes'};
    const highlightTags = [
      'On-Time Delivery',
      'Quality Finishes',
      'Clean Site Handover',
      'Transparent Billing',
      'Great PM Communication',
    ];

    String ratingDescriptor(int stars) {
      switch (stars) {
        case 5:
          return '5.0 · Exceptional Craftsmanship & Handover';
        case 4:
          return '4.0 · Very Good Project Delivery';
        case 3:
          return '3.0 · Satisfactory Completion';
        case 2:
          return '2.0 · Below Expected Standards';
        default:
          return '1.0 · Significant Delays / Quality Issues';
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppTokens.space20,
            14,
            AppTokens.space20,
            MediaQuery.of(ctx).viewInsets.bottom + AppTokens.space24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTokens.borderMedium,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, size: 14, color: AppTokens.successGreen),
                          SizedBox(width: 5),
                          Text(
                            'HANDOVER ACKNOWLEDGED',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF166534),
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Close review sheet',
                      icon: const Icon(Icons.close, color: AppTokens.textMuted),
                      onPressed: () => Navigator.pop(modalCtx),
                    ),
                  ],
                ),
                const Text(
                  'Contractor Review Portal',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.navyPrimary,
                  ),
                ),
                const SizedBox(height: AppTokens.space4),
                const Text(
                  'Your handover has been acknowledged! Rate the contractor’s workmanship, timeline adherence, and handover readiness.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTokens.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: AppTokens.space16),

                // Star Rating Box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Overall Experience Rating',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final starVal = index + 1;
                          final active = starVal <= selectedStars;
                          return IconButton(
                            key: Key('handover_star_$starVal'),
                            tooltip: 'Rate $starVal out of 5 stars',
                            onPressed: () => setModalState(() => selectedStars = starVal),
                            iconSize: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                            icon: Icon(
                              active ? Icons.star_rounded : Icons.star_outline_rounded,
                              color: active ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: AppTokens.space6),
                      Text(
                        ratingDescriptor(selectedStars),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Highlight Chips
                const Text(
                  'Key Highlights',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTokens.navyPrimary,
                  ),
                ),
                const SizedBox(height: AppTokens.space8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: highlightTags.map((tag) {
                    final isSelected = selectedTags.contains(tag);
                    return FilterChip(
                      label: Text(tag),
                      selected: isSelected,
                      selectedColor: AppTokens.infoBlueLight,
                      checkmarkColor: AppTokens.infoBlue,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? AppTokens.infoBlue : AppTokens.textSecondary,
                      ),
                      onSelected: (val) {
                        setModalState(() {
                          if (val) {
                            selectedTags.add(tag);
                          } else {
                            selectedTags.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                // Written Project Review Text Field
                TextField(
                  key: const Key('handover_review_comment_field'),
                  controller: commentController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Written Project Review',
                    hintText: 'Describe build quality, team communication, and final handover completeness...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),

                // Submit Button
                ElevatedButton.icon(
                  key: const Key('handover_submit_review_button'),
                  onPressed: () async {
                    final rawText = commentController.text.trim();
                    final tagSummary =
                        selectedTags.isNotEmpty ? '[${selectedTags.join(' · ')}]' : '';
                    final finalComment = rawText.isNotEmpty
                        ? (tagSummary.isNotEmpty ? '$rawText ($tagSummary)' : rawText)
                        : (tagSummary.isNotEmpty
                            ? 'Verified handover accepted. Highlights: $tagSummary.'
                            : 'Verified digital handover accepted by owner.');

                    Navigator.pop(modalCtx);
                    setState(() => _isActionInProgress = true);
                    try {
                      final success = await ref
                          .read(workspaceHandoverActionNotifierProvider.notifier)
                          .submitContractorReview(
                            projectId: widget.projectId,
                            packageId: package.id,
                            overallRating: selectedStars,
                            punctualityRating: selectedStars,
                            qualityRating: selectedStars,
                            budgetRating: selectedStars,
                            reviewComment: finalComment,
                          );

                      if (success && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Thank you! $selectedStars-star review submitted for platform verification.',
                            ),
                            backgroundColor: AppTokens.successGreen,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to submit review: $e'),
                            backgroundColor: AppTokens.dangerRed,
                          ),
                        );
                      }
                    } finally {
                      if (mounted) {
                        setState(() => _isActionInProgress = false);
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTokens.navyPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    ),
                  ),
                  icon: const Icon(Icons.rate_review_rounded, size: 18),
                  label: const Text(
                    'Submit Review & Publish',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: AppTokens.space8),
                TextButton(
                  onPressed: () => Navigator.pop(modalCtx),
                  child: const Text('Review Later'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
