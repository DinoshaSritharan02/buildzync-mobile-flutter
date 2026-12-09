import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/file_storage_repository.dart';
import '../../domain/models/external_payment_record.dart';
import '../../domain/utils/financial_utils.dart';
import 'modern_document_viewer_modal.dart';
import 'modern_photo_viewer_modal.dart';

/// Shared helpers for inspecting Owner payment receipts (photo or PDF) across
/// Milestone Claim Detail and Payment History cards.
bool hasPaymentReceiptAttachment(ExternalPaymentRecord payment) {
  final hasAssetId =
      payment.slipFileAssetId != null && payment.slipFileAssetId!.trim().isNotEmpty;
  final hasPath =
      payment.receiptAssetPath != null && payment.receiptAssetPath!.trim().isNotEmpty;
  return hasAssetId || hasPath;
}

bool isPdfPaymentReceipt(ExternalPaymentRecord payment) {
  final mime = payment.receiptMimeType?.toLowerCase() ?? '';
  if (mime.contains('pdf')) return true;
  if (mime.startsWith('image/')) return false;
  final candidate =
      (payment.receiptDocumentName ?? payment.receiptAssetPath ?? '').toLowerCase();
  return candidate.endsWith('.pdf');
}

Future<void> openPaymentReceiptViewer(
  BuildContext context,
  WidgetRef ref,
  ExternalPaymentRecord payment,
) async {
  final assetId = payment.slipFileAssetId?.trim();
  final rawPath = payment.receiptAssetPath?.trim();
  final hasAssetId = assetId != null && assetId.isNotEmpty;
  final hasPath = rawPath != null && rawPath.isNotEmpty;

  if (!hasAssetId && !hasPath) return;

  final isPdf = isPdfPaymentReceipt(payment);
  final displayTitle = (payment.receiptDocumentName != null &&
          payment.receiptDocumentName!.trim().isNotEmpty)
      ? payment.receiptDocumentName!.trim()
      : 'Payment Receipt · ${payment.referenceNumber.isNotEmpty ? payment.referenceNumber : payment.claimTitle}';

  // Pure bundled asset fallback (used in offline fixtures / widget tests)
  if (!hasAssetId && hasPath && rawPath.startsWith('assets/') && !isPdf) {
    await ModernPhotoViewerModal.show(
      context,
      imagePath: rawPath,
      title: displayTitle,
      subtitle:
          '${FinancialUtils.formatLkr(payment.amountSentCents)} · ${payment.bankName ?? payment.paymentMethod}',
    );
    return;
  }

  final methodLabel = (payment.bankName != null &&
          payment.bankName!.isNotEmpty &&
          payment.bankName != payment.paymentMethod)
      ? '${payment.bankName} · ${payment.paymentMethod}'
      : payment.paymentMethod;

  Future<String> downloadToTemp() async {
    final storage = ref.read(fileStorageRepositoryProvider);
    if (hasAssetId) {
      final grant = await storage.getDownloadUrl(assetId, inline: true);
      final bytes = await storage.downloadBytesFromUrl(grant.downloadUrl);
      final safeName = _sanitizeFileName(
        grant.fileName.isNotEmpty
            ? grant.fileName
            : (payment.receiptDocumentName ??
                'receipt_${payment.id}.${isPdf ? 'pdf' : 'jpg'}'),
      );
      final outFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}bz_rcpt_${payment.id}_$safeName',
      );
      await outFile.writeAsBytes(bytes, flush: true);
      return outFile.path;
    }

    if (hasPath) {
      final normalized =
          rawPath.startsWith('file://') ? Uri.parse(rawPath).toFilePath() : rawPath;
      final localFile = File(normalized);
      if (await localFile.exists()) {
        return localFile.path;
      }

      final bytes = await storage.downloadBytesFromUrl(rawPath);
      final safeName = _sanitizeFileName(
        payment.receiptDocumentName ??
            'receipt_${payment.id}.${isPdf ? 'pdf' : 'jpg'}',
      );
      final outFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}bz_rcpt_${payment.id}_$safeName',
      );
      await outFile.writeAsBytes(bytes, flush: true);
      return outFile.path;
    }

    throw StateError('No downloadable receipt source available.');
  }

  await ModernDocumentViewerModal.show(
    context,
    title: displayTitle,
    documentType: isPdf ? 'Payment Receipt (PDF)' : 'Payment Receipt (Image)',
    subtitle:
        '${FinancialUtils.formatLkr(payment.amountSentCents)} · $methodLabel${payment.referenceNumber.isNotEmpty ? ' · Ref ${payment.referenceNumber}' : ''}',
    authorOrIssuer: payment.bankName ?? 'Project Owner Transfer Proof',
    publishedAt: payment.dateSent,
    fileSize: 'Verified Upload',
    isVerified: payment.contractorAcknowledged,
    isDownloadPermitted: true,
    previewType: isPdf ? 'pdf' : 'image',
    documentCode: payment.officialReceiptNumber ??
        (payment.referenceNumber.isNotEmpty ? payment.referenceNumber : null),
    onDownload: downloadToTemp,
  );
}

String _sanitizeFileName(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  return cleaned.isEmpty ? 'receipt_file' : cleaned;
}
