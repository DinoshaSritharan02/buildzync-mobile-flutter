import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes/route_paths.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/storage/file_storage_repository.dart';
import '../../../../core/network/realtime_sync_service.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../auth/domain/auth_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../workspace/presentation/widgets/modern_document_viewer_modal.dart';
import '../../domain/models/agreement_draft.dart';
import '../providers/agreement_providers.dart';

/// OWN-SCR-017 — Contract Agreement Review & Dual Confirmation Screen.
/// 4-step workflow: 1: Select/Scope, 2: Docs, 3: Contract Review, 4: Mutual Confirmation.
class AgreementReviewScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String? quoteId;
  final bool isDirectPath;

  const AgreementReviewScreen({
    super.key,
    required this.projectId,
    this.quoteId,
    this.isDirectPath = false,
  });

  @override
  ConsumerState<AgreementReviewScreen> createState() =>
      _AgreementReviewScreenState();
}

class _AgreementReviewScreenState extends ConsumerState<AgreementReviewScreen>
    with WidgetsBindingObserver {
  Timer? _liveSyncTimer;
  StreamSubscription<RealtimeSyncEvent>? _sseSub;

  AgreementDraftParams get _params => AgreementDraftParams(
        projectId: widget.projectId,
        quoteId: widget.quoteId,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final realtime = ref.read(realtimeSyncServiceProvider);
    _sseSub = realtime.events.listen((evt) {
      if (!mounted) return;
      if ((evt.topic == 'agreements' || evt.topic == 'workspace') &&
          (evt.projectId == null || evt.projectId == widget.projectId)) {
        _silentSyncIfPending();
      }
    });
    // Gentle fallback poll only when SSE is disconnected
    _liveSyncTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!realtime.isConnected) {
        _silentSyncIfPending();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _silentSyncIfPending();
    }
  }

  bool _isSyncingAgreement = false;
  bool _autoAdvancedInitial = false;

  Future<String> _downloadAgreementPdfToDevice(AgreementDraft agreement) async {
    if (!agreement.hasUploadedDocument) {
      throw StateError('The contractor has not uploaded the Agreement PDF yet.');
    }

    final storage = ref.read(fileStorageRepositoryProvider);
    final assetId = agreement.agreementDocumentFileAssetId;
    List<int> bytes;
    if (assetId != null && assetId.isNotEmpty) {
      final grant = await storage.getDownloadUrl(assetId, inline: false);
      bytes = await storage.downloadBytesFromUrl(grant.downloadUrl);
    } else if (agreement.agreementDocumentUrl != null &&
        agreement.agreementDocumentUrl!.isNotEmpty) {
      bytes = await storage.downloadBytesFromUrl(agreement.agreementDocumentUrl!);
    } else {
      throw StateError('Agreement PDF download link is not available.');
    }

    final rawName = agreement.agreementDocumentName?.trim();
    final safeName = (rawName != null && rawName.isNotEmpty
            ? rawName
            : 'Agreement-${agreement.revision}.pdf')
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

    Directory targetDir;
    try {
      if (Platform.isAndroid) {
        final publicDir = Directory('/storage/emulated/0/Download/BuildZync');
        await publicDir.create(recursive: true);
        targetDir = publicDir;
      } else {
        targetDir = Directory('${Directory.systemTemp.path}/BuildZync/agreements');
        await targetDir.create(recursive: true);
      }
    } catch (_) {
      targetDir = Directory('${Directory.systemTemp.path}/BuildZync/agreements');
      await targetDir.create(recursive: true);
    }

    final outFile = File('${targetDir.path}/$safeName');
    await outFile.writeAsBytes(bytes);
    return outFile.path;
  }

  void _openAgreementPdfPreview(BuildContext context, AgreementDraft agreement) {
    ModernDocumentViewerModal.show(
      context,
      title: agreement.displayDocumentName,
      documentType: 'Formal Contract Agreement (PDF)',
      subtitle:
          'Uploaded by ${agreement.contractorName} · Revision v${agreement.revision}',
      authorOrIssuer: '${agreement.contractorName} & Project Owner',
      publishedAt: agreement.agreementDocumentUploadedAt ?? agreement.updatedAt,
      fileSize: agreement.formattedDocumentSize,
      isVerified: agreement.hasUploadedDocument,
      isDownloadPermitted: agreement.hasUploadedDocument,
      previewType: 'pdf',
      revisionNumber: agreement.revision,
      onDownload: agreement.hasUploadedDocument
          ? () => _downloadAgreementPdfToDevice(agreement)
          : null,
    );
  }

  Future<void> _handleDirectPdfDownload(
    BuildContext context,
    AgreementDraft agreement,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await _downloadAgreementPdfToDevice(agreement);
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.navy,
          content: Text('Saved Agreement PDF to: $path'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.error,
          content: Text(
            formatBuildZyncErrorMessage(
              e,
              fallback: 'Could not download Agreement PDF. Please try again.',
            ),
          ),
        ),
      );
    }
  }
  void _showReviseAgreementDialog(
    BuildContext context,
    AgreementDraft agreement,
    AgreementDraftNotifier notifier,
  ) {
    final amountController = TextEditingController(
      text: (agreement.agreedAmountMinorUnits / 100).toStringAsFixed(0),
    );
    final reasonController = TextEditingController(
      text: agreement.amendmentReason?.isNotEmpty == true
          ? 'Revised terms addressing: ${agreement.amendmentReason}'
          : '',
    );
    String? validationError;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.edit_document, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Revise & Reissue (v${agreement.revision + 1})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (agreement.amendmentReason?.isNotEmpty == true) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      'Contractor request: ${agreement.amendmentReason}',
                      style: const TextStyle(fontSize: 12, color: AppColors.navy),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const Text(
                  'Agreed Contract Sum (LKR)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixText: 'LKR ',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Revision Note (min 5 characters)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Describe the updated terms or schedule adjustment...',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                if (validationError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    validationError!,
                    style: const TextStyle(fontSize: 12, color: AppColors.error),
                  ),
                ],
                const SizedBox(height: 8),
                const Text(
                  'Reissuing clears any prior signatures and requires fresh dual confirmation on the new revision.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final parsedLkr = double.tryParse(amountController.text.replaceAll(',', '').trim());
                final trimmedReason = reasonController.text.trim();
                if (parsedLkr == null || parsedLkr <= 0) {
                  setDialogState(() => validationError = 'Enter a valid positive contract amount in LKR.');
                  return;
                }
                if (trimmedReason.length < 5) {
                  setDialogState(() => validationError = 'Please enter at least 5 characters for the revision note.');
                  return;
                }
                Navigator.of(dialogCtx).pop();
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await notifier.reviseAgreement(trimmedReason, (parsedLkr * 100).round());
                  if (context.mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('Agreement reissued as v${agreement.revision + 1}.'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          formatBuildZyncErrorMessage(
                            e,
                            fallback: 'Could not revise agreement. Please try again.',
                          ),
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              },
              child: const Text('Reissue Agreement'),
            ),
          ],
        ),
      ),
    );
  }
  Future<void> _silentSyncIfPending() async {
    if (!mounted || _isSyncingAgreement) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    final current = ref.read(agreementDraftProvider(_params)).value;
    if (current == null || !current.isAuthoritativelyActive) {
      _isSyncingAgreement = true;
      try {
        await ref.read(agreementDraftProvider(_params).notifier).refresh(silent: true);
      } finally {
        _isSyncingAgreement = false;
      }
    }
  }

  @override
  void dispose() {
    _sseSub?.cancel();
    _liveSyncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _displayAgreementTitle(AgreementDraft agreement) {
    final title = agreement.projectTitle.trim();
    return title.isNotEmpty ? title : 'Construction Agreement';
  }

  void _showConfirmationDialog(
    BuildContext context,
    AgreementDraft agreement,
    AgreementDraftNotifier notifier,
  ) {
    final agreementTitle = _displayAgreementTitle(agreement);
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.gavel_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Confirm Construction Agreement',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You are confirming the $agreementTitle Agreement (Revision v${agreement.revision}) with ${agreement.contractorName}.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: Text(
                          'Agreed Value:',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Formatters.formatLkr(agreement.contractAmountMinorUnits),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Target Revision:',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        'v${agreement.revision}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Payments are made outside BuildZync. The app records agreement and payment evidence; both parties must confirm the same agreement version before the project workspace opens.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                height: 1.35,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Navigator.of(dialogCtx).pop();
              try {
                await notifier.confirmAsOwner(
                  expectedRevision: agreement.revision,
                );
              } catch (_) {
                // Error state is stored in agreementDraftProvider and shown below.
              }
              if (context.mounted) {
                final confirmationState =
                    ref.read(agreementDraftProvider(_params));
                final failed = confirmationState.hasError;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      failed
                          ? formatBuildZyncErrorMessage(
                              confirmationState.error!,
                              fallback: 'We could not confirm this agreement. Please try again.',
                            )
                          : 'Agreement confirmation saved. Awaiting the contractor’s confirmation.',
                    ),
                    backgroundColor: failed ? AppColors.error : AppColors.success,
                  ),
                );
              }
            },
            child: const Text(
              'Confirm Agreement',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final step = ref.watch(agreementReviewStepProvider(widget.projectId));
    final stepNotifier =
        ref.read(agreementReviewStepProvider(widget.projectId).notifier);
    final agreementAsync = ref.watch(agreementDraftProvider(_params));
    final agreementNotifier = ref.read(agreementDraftProvider(_params).notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        title: Text(
          widget.isDirectPath
              ? 'Direct Contractor Agreement'
              : 'Selection & Agreement',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            if (step > 1) {
              stepNotifier.previousStep();
            } else {
              context.pop();
            }
          },
        ),
      ),
      body: AppBackground(
        child: agreementAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Failed to Load Agreement',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatBuildZyncErrorMessage(
                      err,
                      fallback: 'We could not load this agreement. Check your connection and try again.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  BuildZyncButton(
                    onPressed: () => agreementNotifier.refresh(),
                    text: 'Retry',
                    shrinkWrap: true,
                  ),
                ],
              ),
            ),
          ),
          data: (agreement) {
            if (agreement == null) {
              return const Center(
                child: Text('No active agreement found for this project.'),
              );
            }

            if (!_autoAdvancedInitial &&
                (agreement.status == AgreementStatus.returnedForAmendment ||
                    agreement.status == AgreementStatus.cancelled ||
                    agreement.isOwnerConfirmed ||
                    agreement.isContractorConfirmed ||
                    agreement.isAuthoritativelyActive)) {
              _autoAdvancedInitial = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  stepNotifier.setStep(4);
                }
              });
            }

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => agreementNotifier.refresh(silent: true),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Stepper Header (Select, Docs, Contract, Activate)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.cardBorder,
                        width: 1.1,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x060F172A),
                          blurRadius: 12,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _buildStepperItem(
                          1,
                          'Select',
                          isCompleted: step > 1,
                          isCurrent: step == 1,
                          onTap: () => stepNotifier.setStep(1),
                        ),
                        _buildStepperDivider(step > 1),
                        _buildStepperItem(
                          2,
                          'Docs',
                          isCompleted: step > 2,
                          isCurrent: step == 2,
                          onTap: () => stepNotifier.setStep(2),
                        ),
                        _buildStepperDivider(step > 2),
                        _buildStepperItem(
                          3,
                          'Contract',
                          isCompleted: step > 3,
                          isCurrent: step == 3,
                          onTap: () => stepNotifier.setStep(3),
                        ),
                        _buildStepperDivider(step > 3),
                        _buildStepperItem(
                          4,
                          'Activate',
                          isCompleted: step > 4 || agreement.isAuthoritativelyActive,
                          isCurrent: step == 4 && !agreement.isAuthoritativelyActive,
                          onTap: () => stepNotifier.setStep(4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // STEP 1: Selection & Scope
                  if (step == 1) ...[
                    _buildStep1Scope(agreement, stepNotifier),
                  ],

                  // STEP 2: Contractor Documents Check
                  if (step == 2) ...[
                    _buildStep2Docs(agreement, stepNotifier),
                  ],

                  // STEP 3: Owner Uploads & Prepares Agreement / AI Explainer
                  if (step == 3) ...[
                    _buildStep3Contract(agreement, stepNotifier),
                  ],

                  // STEP 4: Mutual Confirmation Status & Active Unlock
                  if (step == 4) ...[
                    _buildStep4MutualConfirmation(
                      agreement,
                      agreementNotifier,
                    ),
                  ],

                  const SizedBox(height: 32),
                ],
              ),
              ),
            );
          },
        ),
      ),
    );
  }

  // --- Step 1 Widget ---
  Widget _buildStep1Scope(
    AgreementDraft agreement,
    AgreementReviewStepNotifier stepNotifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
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
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.isDirectPath
                          ? 'Direct Selection (Path B)'
                          : 'Preferred Contractor Bid',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Step 1 of 4',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.business,
                      color: AppColors.primary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          agreement.contractorName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${agreement.contractorCidaGrade} · ${agreement.contractorLocation}',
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
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.cardBorder),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Agreed Contract Value:',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 0,
                    child: Text(
                      Formatters.formatLkr(agreement.contractAmountMinorUnits),
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Target Project Duration:',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    '${agreement.durationMonths} Months',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'BuildZync keeps the agreement and milestone confirmation history together. Payments are made outside the app.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        BuildZyncButton(
          onPressed: () => stepNotifier.setStep(2),
          text: 'Proceed to Contractor Documents Check',
          icon: Icons.arrow_forward,
        ),
      ],
    );
  }

  // --- Step 2 Widget ---
  Widget _buildStep2Docs(
    AgreementDraft agreement,
    AgreementReviewStepNotifier stepNotifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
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
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Contractor Compliance Records',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Step 2 of 4',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Review insurance certificates, CIDA/ICTAD grading, and statutory tax clearance.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              if (agreement.documents.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No documents uploaded for this agreement.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                )
              else
                ...agreement.documents.map(
                  (doc) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildDocumentCheckItem(
                      doc: doc,
                      contractorName: agreement.contractorName,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: BuildZyncButton(
                onPressed: () => stepNotifier.setStep(1),
                text: 'Back',
                isOutlined: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: BuildZyncButton(
                onPressed: () => stepNotifier.setStep(3),
                text: 'Prepare Agreement',
                icon: Icons.arrow_forward,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- Step 3 Widget ---
  Widget _buildStep3Contract(
    AgreementDraft agreement,
    AgreementReviewStepNotifier stepNotifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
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
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Attach Formal Agreement',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Step 3 of 4',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'This formal contract agreement document will be sent for mutual digital confirmation.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              if (agreement.hasUploadedDocument)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEDD5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.picture_as_pdf,
                              color: AppColors.primary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  agreement.displayDocumentName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: AppColors.navy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Uploaded Contract PDF · Revision v${agreement.revision} · ${agreement.formattedDocumentSize}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.check_circle,
                            color: AppColors.success,
                            size: 20,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: AppColors.cardBorder),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              visualDensity: VisualDensity.compact,
                              side: const BorderSide(
                                color: AppColors.primary,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () =>
                                _openAgreementPdfPreview(context, agreement),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            label: const Text(
                              'Preview Agreement',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: const Color(0xFF1E293B),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () =>
                                _handleDirectPdfDownload(context, agreement),
                            icon: const Icon(
                              Icons.download_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'Download PDF',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.upload_file_rounded,
                            color: Color(0xFFB45309),
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Awaiting Contractor Agreement PDF Upload',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${agreement.contractorName} has been notified to upload the formal Agreement PDF. Once uploaded, you can download, review, and accept it here.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF92400E),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => ref
                            .read(agreementDraftProvider(_params).notifier)
                            .refresh(),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text(
                          'Check for Uploaded PDF',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '4-Stage Construction Milestone Schedule',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final stage in const [
                      ('1. Mobilisation & Substructure', 25),
                      ('2. Superstructure Frame', 35),
                      ('3. Masonry & MEP Rough-In', 25),
                      ('4. Finishes & Handover', 15),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${stage.$1} (${stage.$2}%)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              flex: 0,
                              child: Text(
                                Formatters.formatLkr(
                                  ((agreement.contractAmountMinorUnits * stage.$2) / 100).round(),
                                ),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Both parties must confirm this exact revision before the project workspace is unlocked.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: BuildZyncButton(
                onPressed: () => stepNotifier.setStep(2),
                text: 'Back',
                isOutlined: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: BuildZyncButton(
                onPressed: () => stepNotifier.setStep(4),
                text: 'Send for Mutual Confirmation',
                icon: Icons.send,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- Step 4 Widget ---
  Widget _buildStep4MutualConfirmation(
    AgreementDraft agreement,
    AgreementDraftNotifier agreementNotifier,
  ) {
    final isBothConfirmed = agreement.isDualConfirmed;
    final isStale = agreement.isStaleOwnerConfirmation;
    final isAuthoritativelyActive = agreement.isAuthoritativelyActive;

    final authState = ref.watch(authNotifierProvider);
    final isOwnerAuthorized = switch (authState) {
      AuthAuthenticated(:final session) =>
        session.userCategory.toUpperCase() == 'OWNER' ||
            session.userCategory.toUpperCase() == 'PROJECTOWNER',
      _ => false,
    };

    final statusBgColor = agreement.status == AgreementStatus.cancelled
        ? AppColors.errorLight
        : (isAuthoritativelyActive
            ? AppColors.successLight
            : (isBothConfirmed
                ? const Color(0xFFEFF6FF)
                : AppColors.warningLight));
    final statusTextColor = agreement.status == AgreementStatus.cancelled
        ? AppColors.error
        : (isAuthoritativelyActive
            ? AppColors.success
            : (isBothConfirmed
                ? const Color(0xFF1D4ED8)
                : AppColors.warning));
    final statusLabel = agreement.status == AgreementStatus.cancelled
        ? 'Cancelled'
        : (isAuthoritativelyActive
            ? 'Active'
            : (isBothConfirmed ? 'Dual Confirmed' : 'Awaiting Confirmation'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder, width: 1.1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A0F172A),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CONSTRUCTION AGREEMENT',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _displayAgreementTitle(agreement),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            height: 1.25,
                            color: AppColors.navy,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusBgColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: statusTextColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: statusTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFED7AA)),
                    ),
                    child: Text(
                      'Active Revision: v${agreement.revision}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(
                      Formatters.formatLkr(agreement.contractAmountMinorUnits),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(
                      '${agreement.durationMonths} Months',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.cardBorder),
              const SizedBox(height: 14),
              const Text(
                'SIGNATORY STATUS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),

              // Owner Confirmation Status Tile
              _buildConfirmationStatusTile(
                role: 'Project Owner',
                name: 'You (Owner)',
                isConfirmed: agreement.isOwnerConfirmed,
                confirmedRevision: agreement.ownerConfirmation.confirmedRevision,
                currentRevision: agreement.revision,
                timestamp: agreement.ownerConfirmation.confirmedAt,
              ),
              const SizedBox(height: 10),

              // Contractor Confirmation Status Tile
              _buildConfirmationStatusTile(
                role: 'Contractor',
                name: agreement.contractorName,
                isConfirmed: agreement.isContractorConfirmed,
                confirmedRevision:
                    agreement.contractorConfirmation.confirmedRevision,
                currentRevision: agreement.revision,
                timestamp: agreement.contractorConfirmation.confirmedAt,
              ),
              const SizedBox(height: 16),

              // Document Row (Honest uploaded state vs single clean awaiting upload card)
              if (agreement.hasUploadedDocument)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEDD5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              agreement.displayDocumentName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                color: AppColors.navy,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${agreement.formattedDocumentSize} · Revision v${agreement.revision}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            _openAgreementPdfPreview(context, agreement),
                        icon: const Icon(Icons.visibility_outlined, size: 14),
                        label: const Text(
                          'View',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Download PDF',
                        onPressed: () =>
                            _handleDirectPdfDownload(context, agreement),
                        icon: const Icon(
                          Icons.download_rounded,
                          size: 18,
                          color: AppColors.navy,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.upload_file_rounded,
                          color: Color(0xFFB45309),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Awaiting Contractor Agreement PDF',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: Color(0xFF92400E),
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Confirmation unlocks once the contractor uploads the formal agreement PDF for you to review and download.',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Check for upload',
                        onPressed: () => agreementNotifier.refresh(),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.7),
                        ),
                        icon: const Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: Color(0xFF92400E),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),

              // Stale Confirmation Warning Banner (if revision incremented)
              if (isStale) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Re-Confirmation Required on Revised Agreement',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF991B1B),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'The agreement was amended to Revision v${agreement.revision}. Your previous confirmation was locked for v${agreement.ownerConfirmation.confirmedRevision}. You must review and re-confirm the revised version.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF991B1B),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Dual Confirmation / Active Status Banner (only when PDF uploaded or already confirmed/active)
              if (agreement.hasUploadedDocument ||
                  isAuthoritativelyActive ||
                  isBothConfirmed) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isAuthoritativelyActive
                        ? AppColors.successLight
                        : (isBothConfirmed
                            ? const Color(0xFFEFF6FF)
                            : const Color(0xFFFFFBEB)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isAuthoritativelyActive
                          ? const Color(0xFFBBF7D0)
                          : (isBothConfirmed
                              ? const Color(0xFFBFDBFE)
                              : const Color(0xFFFDE68A)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isAuthoritativelyActive
                            ? Icons.check_circle
                            : (isBothConfirmed
                                ? Icons.verified_outlined
                                : Icons.info_outline),
                        color: isAuthoritativelyActive
                            ? AppColors.success
                            : (isBothConfirmed
                                ? const Color(0xFF1D4ED8)
                                : const Color(0xFFD97706)),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isAuthoritativelyActive
                              ? 'Both parties confirmed identical agreement version. The active project workspace is open.'
                              : (isBothConfirmed
                                  ? 'Both parties confirmed Revision v${agreement.revision}. Preparing the project workspace...'
                                  : 'Project is pending dual confirmation. The workspace opens once both parties sign.'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isAuthoritativelyActive
                                ? const Color(0xFF166534)
                                : (isBothConfirmed
                                    ? const Color(0xFF1E40AF)
                                    : const Color(0xFF92400E)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Returned for Amendment Banner + Owner Revise CTA
        if (agreement.status == AgreementStatus.returnedForAmendment) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.edit_note_rounded, color: AppColors.error, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Agreement Returned for Amendment',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  agreement.amendmentReason?.isNotEmpty == true
                      ? agreement.amendmentReason!
                      : 'An amendment was requested. Revise and reissue the agreement so both parties can review and confirm the updated version.',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.navy, height: 1.4),
                ),
                const SizedBox(height: 12),
                BuildZyncButton(
                  onPressed: () => _showReviseAgreementDialog(
                    context,
                    agreement,
                    agreementNotifier,
                  ),
                  text: 'Revise & Reissue Agreement (v${agreement.revision + 1})',
                  icon: Icons.refresh_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Cancelled Agreement Banner
        if (agreement.status == AgreementStatus.cancelled) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.cancel_rounded, color: AppColors.error, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Agreement Cancelled / Declined',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  agreement.amendmentReason?.isNotEmpty == true
                      ? agreement.amendmentReason!
                      : 'This agreement is closed. You can return to the quotation inbox to select another contractor.',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.navy, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Confirm Button (only enabled once Contractor has uploaded & sent the Agreement PDF)
        if (!agreement.isOwnerConfirmed &&
            agreement.status != AgreementStatus.returnedForAmendment &&
            agreement.status != AgreementStatus.cancelled &&
            agreement.hasUploadedDocument) ...[
          BuildZyncButton(
            onPressed: () => _showConfirmationDialog(
              context,
              agreement,
              agreementNotifier,
            ),
            text: isStale
                ? 'Re-Confirm Revised Agreement as Owner'
                : (agreement.isContractorConfirmed
                    ? 'Confirm & Activate Project'
                    : 'Confirm Agreement as Owner'),
            icon: Icons.check_circle_outline,
          ),
          const SizedBox(height: 12),
        ],

        // Awaiting Contractor Counter-Signature Banner
        if (agreement.isOwnerConfirmed && !agreement.isContractorConfirmed) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.hourglass_top_rounded,
                  color: Color(0xFFB45309),
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Awaiting Contractor Counter-Signature',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: Color(0xFF92400E),
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Your digital acceptance is locked for this revision. Once the contractor confirms via the Contractor Portal, the workspace activates automatically.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF92400E),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Explicit activation button when dual confirmed but not yet authoritatively active
        if (isBothConfirmed && !isAuthoritativelyActive) ...[
          BuildZyncButton(
            onPressed: () async {
              try {
                await agreementNotifier.activateAuthoritatively();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to activate project: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            icon: Icons.verified_user_rounded,
            text: 'Authorize & Activate Project Workspace',
          ),
          const SizedBox(height: 12),
        ],

        // Open Active Project Workspace Button (Strictly gated on isAuthoritativelyActive AND Owner Authorization)
        if (isAuthoritativelyActive) ...[
          if (isOwnerAuthorized) ...[
            BuildZyncButton(
              onPressed: () {
                final resolvedProjId = agreement.projectId.isNotEmpty
                    ? agreement.projectId
                    : widget.projectId;
                context.go(
                  RoutePaths.workspace.replaceFirst(':projectId', resolvedProjId),
                );
              },
              icon: Icons.rocket_launch_rounded,
              text: 'Open Active Project Workspace',
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.lock_person_outlined,
                    color: AppColors.error,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Workspace access locked: Authoritative Owner authorization required to access project workspace.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  // --- Document Check Item ---
  Widget _buildDocumentCheckItem({
    required dynamic doc,
    required String contractorName,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: InkWell(
        onTap: () {
          ModernDocumentViewerModal.show(
            context,
            title: doc.fileName as String,
            documentType: doc.documentType as String,
            subtitle: doc.title as String,
            authorOrIssuer:
                doc.verificationAuthority as String? ?? 'CIDA Statutory Registry',
            fileSize: doc.fileSize as String? ?? 'PDF Document',
            previewType: 'pdf',
            isDownloadPermitted: false,
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.title as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${doc.documentType} · ${doc.fileSize}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.visibility_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    onPressed: () {
                      ModernDocumentViewerModal.show(
                        context,
                        title: doc.fileName as String,
                        documentType: doc.documentType as String,
                        subtitle: doc.title as String,
                        authorOrIssuer: doc.verificationAuthority as String? ??
                            'CIDA Statutory Registry',
                        fileSize: doc.fileSize as String? ?? 'PDF Document',
                        previewType: 'pdf',
                        isDownloadPermitted: false,
                      );
                    },
                    visualDensity: VisualDensity.compact,
                  ),
                  const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                    size: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Confirmation Status Tile ---
  Widget _buildConfirmationStatusTile({
    required String role,
    required String name,
    required bool isConfirmed,
    int? confirmedRevision,
    required int currentRevision,
    DateTime? timestamp,
  }) {
    final isStale = confirmedRevision != null &&
        confirmedRevision > 0 &&
        confirmedRevision != currentRevision;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isConfirmed ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isConfirmed
              ? const Color(0xFFBBF7D0)
              : isStale
                  ? const Color(0xFFFECACA)
                  : AppColors.cardBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isConfirmed
                  ? AppColors.successLight
                  : const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isConfirmed
                  ? Icons.check
                  : isStale
                      ? Icons.priority_high
                      : Icons.hourglass_empty,
              color: isConfirmed
                  ? AppColors.success
                  : isStale
                      ? AppColors.warning
                      : AppColors.textMuted,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Text(
                      role,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (confirmedRevision != null && confirmedRevision > 0)
                      Text(
                        '(v$confirmedRevision)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isStale ? AppColors.error : AppColors.navy,
                        ),
                      ),
                  ],
                ),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isConfirmed
                    ? AppColors.successLight
                    : isStale
                        ? AppColors.errorLight
                        : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isConfirmed
                    ? 'Confirmed'
                    : isStale
                        ? 'Stale v$confirmedRevision'
                        : 'Pending',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isConfirmed
                      ? AppColors.success
                      : isStale
                          ? AppColors.error
                          : AppColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Stepper Navigation Components ---
  Widget _buildStepperItem(
    int stepNumber,
    String label, {
    required bool isCompleted,
    required bool isCurrent,
    VoidCallback? onTap,
  }) {
    final circleBg = isCompleted
        ? AppColors.success
        : isCurrent
            ? AppColors.primary
            : const Color(0xFFF1F5F9);
    final circleBorder = isCompleted
        ? AppColors.success
        : isCurrent
            ? AppColors.primary
            : AppColors.cardBorder;

    return Flexible(
      flex: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: circleBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: circleBorder),
                  boxShadow: isCurrent
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.22),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: isCompleted
                    ? const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: Colors.white,
                      )
                    : Text(
                        '$stepNumber',
                        style: TextStyle(
                          color: isCurrent
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: isCurrent || isCompleted
                        ? AppColors.navy
                        : AppColors.textMuted,
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepperDivider(bool isPassed) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 18, left: 2, right: 2),
        decoration: BoxDecoration(
          color: isPassed ? AppColors.success : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
