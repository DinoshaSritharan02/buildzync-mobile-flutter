import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/storage/file_storage_repository.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../workspace/presentation/widgets/modern_document_viewer_modal.dart';
import '../../domain/models/owner_quotation.dart';

/// Supporting Quotation Attachments Card for OWN-SCR-016.
/// Allows Project Owners to inspect contractor-submitted PDF schedules and BOQs.
class QuotationAttachmentsCard extends ConsumerWidget {
  final OwnerQuotation quotation;

  const QuotationAttachmentsCard({super.key, required this.quotation});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attachments = quotation.attachments;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.attach_file_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Attached Quotation Documents',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: attachments.isNotEmpty
                      ? AppColors.blueLight
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${attachments.length} ${attachments.length == 1 ? 'File' : 'Files'}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: attachments.isNotEmpty
                        ? AppColors.blue
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Supporting BOQ breakdowns, schedules, and compliance certificates submitted by ${quotation.contractorName}.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          if (attachments.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Text(
                'No external PDF or schedule documents were attached to this quotation version.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            )
          else
            ...attachments.map((att) {
              final isImage = att.isImage;
              final isSpreadsheet = att.isSpreadsheet;
              final assetId = att.resolvedFileAssetId;
              final docTypeLabel = isImage
                  ? 'Quotation Image Attachment'
                  : isSpreadsheet
                      ? 'Quotation BOQ Schedule'
                      : att.isPdf
                          ? 'Quotation Document (PDF)'
                          : 'Quotation Document';

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      final downloadUri = Uri.tryParse(att.url ?? '');
                      final hasDirectHttpUrl = downloadUri != null &&
                          (downloadUri.scheme == 'https' || downloadUri.scheme == 'http') &&
                          downloadUri.host.isNotEmpty;
                      final canDownload =
                          (assetId != null && assetId.isNotEmpty) || hasDirectHttpUrl;

                      ModernDocumentViewerModal.show(
                        context,
                        title: att.name,
                        documentType: docTypeLabel,
                        subtitle:
                            'Submitted with Quote v${quotation.version} · ${quotation.contractorName}',
                        authorOrIssuer: quotation.contractorName,
                        publishedAt: att.uploadedAt ?? quotation.submittedAt,
                        fileSize: att.formattedSize,
                        isVerified: false,
                        previewType: isImage ? 'image' : 'pdf',
                        onDownload: canDownload
                            ? () async {
                                final safeName = att.name.replaceAll(
                                  RegExp(r'[^a-zA-Z0-9._-]'),
                                  '_',
                                );
                                final directory = Directory(
                                  '${Directory.systemTemp.path}/BuildZync/quotation_files',
                                );
                                await directory.create(recursive: true);
                                final file = File('${directory.path}/${att.id}_$safeName');

                                if (assetId != null && assetId.isNotEmpty) {
                                  final storage = ref.read(fileStorageRepositoryProvider);
                                  final grant = await storage.getDownloadUrl(
                                    assetId,
                                    inline: false,
                                  );
                                  final bytes = await storage.downloadBytesFromUrl(
                                    grant.downloadUrl,
                                  );
                                  await file.writeAsBytes(bytes, flush: true);
                                  return file.path;
                                }

                                await Dio().downloadUri(downloadUri!, file.path);
                                return file.path;
                              }
                            : null,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isImage
                                  ? AppColors.blueLight
                                  : isSpreadsheet
                                      ? const Color(0xFFECFDF5)
                                      : const Color(0xFFFFF7ED),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              isImage
                                  ? Icons.image_outlined
                                  : isSpreadsheet
                                      ? Icons.table_chart_outlined
                                      : att.isPdf
                                          ? Icons.picture_as_pdf_rounded
                                          : Icons.description_outlined,
                              size: 18,
                              color: isImage
                                  ? AppColors.blue
                                  : isSpreadsheet
                                      ? AppColors.success
                                      : AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  att.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${att.formattedSize} · Contractor submission v${quotation.version}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: const Text(
                              'View',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
