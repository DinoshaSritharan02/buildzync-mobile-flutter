import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../domain/models/project_document.dart';
import 'modern_document_viewer_modal.dart';

/// Card widget presenting a controlled document in DocumentsTabView (OWN-SCR-021).
class DocumentCard extends StatelessWidget {
  final ProjectDocument document;
  final VoidCallback? onTap;
  final Future<String> Function()? onDownload;

  const DocumentCard({
    super.key,
    required this.document,
    this.onTap,
    this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        border: Border.all(color: AppTokens.borderLight, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radiusXl),
        onTap:
            onTap ??
            () {
              context.push(
                '/project/${document.projectId}/documents/${document.id}',
              );
            },
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.space16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: PDF Icon, Metadata, Chevron
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTokens.constructionOrangeLight,
                      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                    ),
                    child: const Icon(
                      Icons.picture_as_pdf,
                      color: AppTokens.constructionOrange,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          document.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTokens.navyPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTokens.surfaceSecondary,
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusSm,
                                ),
                              ),
                              child: Text(
                                document.currentVersionLabel,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppTokens.navyPrimary,
                                ),
                              ),
                            ),
                            Text(
                              document.category,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTokens.textSecondary,
                              ),
                            ),
                            const Text(
                              '·',
                              style: TextStyle(color: AppTokens.textMuted),
                            ),
                            Text(
                              Formatters.formatDateShort(document.publishedAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTokens.textMuted,
                              ),
                            ),
                            if (document.status == 'Withdrawn') ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTokens.dangerRedLight,
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusSm,
                                  ),
                                ),
                                child: const Text(
                                  'Withdrawn',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppTokens.dangerRed,
                                  ),
                                ),
                              ),
                            ] else if (document.isAcknowledged) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTokens.emeraldLight,
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusSm,
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      size: 10,
                                      color: AppTokens.emeraldDark,
                                    ),
                                    SizedBox(width: 3),
                                    Text(
                                      'Acknowledged',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppTokens.emeraldDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppTokens.textMuted,
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space12),
              const Divider(height: 1, color: AppTokens.borderLight),
              const SizedBox(height: AppTokens.space12),

              // Action Buttons Row: Preview & Download
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      visualDensity: VisualDensity.compact,
                      side: const BorderSide(
                        color: AppTokens.constructionOrange,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                    ),
                    onPressed: () {
                      ModernDocumentViewerModal.show(
                        context,
                        title: document.title,
                        documentType: '${document.category} Sheet',
                        subtitle:
                            'Revision ${document.currentVersionLabel} · Published ${Formatters.formatDateShort(document.publishedAt)}',
                        authorOrIssuer: document.uploaderRole,
                        publishedAt: document.publishedAt,
                        fileSize: document.fileSize,
                        isDownloadPermitted: document.isDownloadPermitted,
                        previewAssetPath: document.previewAssetPath,
                        previewType: document.previewType,
                        documentCode: document.documentCode,
                        revisionNumber: document.currentRevisionNumber,
                        onDownload: onDownload,
                      );
                    },
                    icon: const Icon(
                      Icons.visibility_outlined,
                      size: 18,
                      color: AppTokens.constructionOrange,
                    ),
                    label: const Text(
                      'Preview',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTokens.constructionOrange,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      visualDensity: VisualDensity.compact,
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
                        title: document.title,
                        documentType: '${document.category} Sheet',
                        subtitle:
                            'Revision ${document.currentVersionLabel} · Published ${Formatters.formatDateShort(document.publishedAt)}',
                        authorOrIssuer: document.uploaderRole,
                        publishedAt: document.publishedAt,
                        fileSize: document.fileSize,
                        isDownloadPermitted: document.isDownloadPermitted,
                        previewAssetPath: document.previewAssetPath,
                        previewType: document.previewType,
                        documentCode: document.documentCode,
                        revisionNumber: document.currentRevisionNumber,
                        onDownload: onDownload,
                      );
                    },
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text(
                      'Download',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              // Acknowledgment Requirement Banner
              if (document.requiresAcknowledgment &&
                  !document.isAcknowledged) ...[
                const SizedBox(height: AppTokens.space12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.notification_important,
                        size: 15,
                        color: Color(0xFFD97706),
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Requires Owner Revision Acknowledgment',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB45309),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
