import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/dialogs/modern_document_viewer_modal.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../auth/domain/auth_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/models/agreement_draft.dart';
import '../providers/agreement_providers.dart';
import '../widgets/ai_agreement_explainer_card.dart';

/// OWN-SCR-017 — Contract Agreement Review & Dual Confirmation Screen.
/// 4-step workflow: 1: Select/Scope, 2: Docs, 3: Contract/AI Explainer, 4: Mutual Confirmation.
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

class _AgreementReviewScreenState extends ConsumerState<AgreementReviewScreen> {
  bool _showSimControls = false;

  AgreementDraftParams get _params => AgreementDraftParams(
        projectId: widget.projectId,
        quoteId: widget.quoteId,
      );

  void _showConfirmationDialog(
    BuildContext context,
    AgreementDraft agreement,
    AgreementDraftNotifier notifier,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
              'You are confirming Agreement ${agreement.id} (Revision v${agreement.revision}) with ${agreement.contractorName}.',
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
              'Statutory Escrow Notice: By confirming, you agree that funds will be managed under BuildZync escrow milestones. Both parties must confirm before the project workspace unlocks.',
              style: TextStyle(
                fontSize: 11,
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
              await notifier.confirmAsOwner(
                expectedRevision: agreement.revision,
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Owner agreement confirmed! Awaiting Contractor counter-signature.',
                    ),
                    backgroundColor: AppColors.success,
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
    final isMock = ref.watch(isMockAgreementsEnabledProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        elevation: 0,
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
        actions: [
          if (isMock && !kReleaseMode)
            IconButton(
              icon: Icon(
                _showSimControls ? Icons.developer_mode : Icons.bug_report_outlined,
                color: _showSimControls ? AppColors.primary : Colors.white70,
                size: 20,
              ),
              tooltip: 'Toggle Mock Simulation Controls',
              onPressed: () =>
                  setState(() => _showSimControls = !_showSimControls),
            ),
        ],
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
                    err.toString(),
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

            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Stepper Header (Select, Docs, Contract, Activate)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.cardBorder,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        _buildStepperItem(
                          1,
                          'Select',
                          step >= 1,
                          onTap: () => stepNotifier.setStep(1),
                        ),
                        _buildStepperDivider(step >= 2),
                        _buildStepperItem(
                          2,
                          'Docs',
                          step >= 2,
                          onTap: () => stepNotifier.setStep(2),
                        ),
                        _buildStepperDivider(step >= 3),
                        _buildStepperItem(
                          3,
                          'Contract',
                          step >= 3,
                          onTap: () => stepNotifier.setStep(3),
                        ),
                        _buildStepperDivider(step >= 4),
                        _buildStepperItem(
                          4,
                          'Activate',
                          step >= 4,
                          onTap: () => stepNotifier.setStep(4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Simulation Controls Toolbar (Test Harness in Mock Mode)
                  if (_showSimControls && isMock && !kReleaseMode) ...[
                    _buildSimulationToolbar(agreement, agreementNotifier),
                    const SizedBox(height: 16),
                  ],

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
                        fontSize: 11,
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
                  Text(
                    Formatters.formatLkr(agreement.contractAmountMinorUnits),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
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
                        'BuildZync protects this contract with statutory escrow milestone verification.',
                        style: TextStyle(
                          fontSize: 11,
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
                        fontSize: 11,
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
                        fontSize: 11,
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
                                agreement.agreementDocumentName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Standard CIDA Form of Contract · Revision v${agreement.revision} · 1.8 MB',
                                style: const TextStyle(
                                  fontSize: 11,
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              visualDensity: VisualDensity.compact,
                              side: const BorderSide(
                                color: AppColors.primary,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              ModernDocumentViewerModal.show(
                                context,
                                title: agreement.agreementDocumentName,
                                documentType: 'CIDA Form of Agreement',
                                subtitle:
                                    'Standard ICTAD / CIDA Building Construction Agreement Revision v${agreement.revision}',
                                authorOrIssuer:
                                    'Project Owner & ${agreement.contractorName}',
                              );
                            },
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 15,
                              color: AppColors.primary,
                            ),
                            label: const Text(
                              'Preview Agreement',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: AppColors.navy,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              ModernDocumentViewerModal.show(
                                context,
                                title: agreement.agreementDocumentName,
                                documentType: 'CIDA Form of Agreement',
                                subtitle:
                                    'Standard ICTAD / CIDA Building Construction Agreement Revision v${agreement.revision}',
                              );
                            },
                            icon: const Icon(
                              Icons.download_rounded,
                              size: 15,
                            ),
                            label: const Text(
                              'Download PDF',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // AI 06 Agreement Explainer Card
        AiAgreementExplainerCard(
          agreementId: agreement.id,
          contractorName: agreement.contractorName,
          agreedTotalLkr: agreement.contractAmountMinorUnits ~/ 100,
          durationMonths: agreement.durationMonths,
          agreementDocName: agreement.agreementDocumentName,
          isDirectPath: widget.isDirectPath,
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
        session.userCategory.toUpperCase() == 'OWNER',
      _ => false,
    };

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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Agreement ${agreement.id}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppColors.navy,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Active Revision: v${agreement.revision}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isAuthoritativelyActive
                          ? AppColors.successLight
                          : (isBothConfirmed
                              ? const Color(0xFFEFF6FF)
                              : AppColors.warningLight),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isAuthoritativelyActive
                          ? 'Active'
                          : (isBothConfirmed
                              ? 'Dual Confirmed'
                              : 'Awaiting Confirmation'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isAuthoritativelyActive
                            ? AppColors.success
                            : (isBothConfirmed
                                ? const Color(0xFF1D4ED8)
                                : AppColors.warning),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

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

              // Document Row
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.picture_as_pdf,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        agreement.agreementDocumentName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        ModernDocumentViewerModal.show(
                          context,
                          title: agreement.agreementDocumentName,
                          documentType: 'CIDA Form of Agreement',
                          subtitle:
                              'Mutually confirmed construction contract Revision v${agreement.revision}.',
                          authorOrIssuer:
                              'Project Owner & ${agreement.contractorName}',
                        );
                      },
                      icon: const Icon(Icons.visibility_outlined, size: 14),
                      label: const Text(
                        'View',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Stale Confirmation Warning Banner (if revision incremented)
              if (isStale) ...[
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
                                fontSize: 11.5,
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
                const SizedBox(height: 12),
              ],

              // Dual Confirmation / Active Status Banner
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
                                ? 'Dual confirmation verified on Revision v${agreement.revision}. Finalizing project activation with escrow...'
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
          ),
        ),
        const SizedBox(height: 18),

        // Confirm Button (when Owner has not confirmed current revision)
        if (!agreement.isOwnerConfirmed) ...[
          BuildZyncButton(
            onPressed: () => _showConfirmationDialog(
              context,
              agreement,
              agreementNotifier,
            ),
            text: isStale
                ? 'Re-Confirm Revised Agreement as Owner'
                : 'Confirm Agreement as Owner',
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
                context.go('/project/${widget.projectId}/workspace');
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
                        fontSize: 11,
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isConfirmed
              ? AppColors.success.withValues(alpha: 0.35)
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
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (confirmedRevision != null && confirmedRevision > 0)
                      Text(
                        '(v$confirmedRevision)',
                        style: TextStyle(
                          fontSize: 10,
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
          Container(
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
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isConfirmed
                    ? AppColors.success
                    : isStale
                        ? AppColors.error
                        : AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Test Simulation Toolbar (Mock Mode Only) ---
  Widget _buildSimulationToolbar(
    AgreementDraft agreement,
    AgreementDraftNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bug_report,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'M3-05 Test Simulation Controls (Dev/Mock Mode)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 16),
                onPressed: () => setState(() => _showSimControls = false),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                onPressed: () async {
                  await notifier.simulateContractorConfirmation(
                    revision: agreement.revision,
                  );
                },
                icon: const Icon(Icons.handshake_outlined, size: 14),
                label: const Text(
                  'Simulate Contractor Counter-Sign',
                  style: TextStyle(fontSize: 11),
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                onPressed: () async {
                  await notifier.simulateAgreementRevision(
                    reason:
                        'Owner simulated revision to v${agreement.revision + 1}',
                onPressed: () async {
                  await notifier.simulateAgreementRevision(
                    reason: 'Scope amendment by Contractor',
                  );
                },
                icon: const Icon(Icons.update, size: 14),
                label: Text(
                  'Simulate Revise to v${agreement.revision + 1}',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              if (agreement.isDualConfirmed && !agreement.isAuthoritativelyActive)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  onPressed: () async {
                    await notifier.activateAuthoritatively();
                  },
                  icon: const Icon(Icons.rocket_launch, size: 14),
                  label: const Text(
                    'Simulate Authoritative Activation',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Stepper Navigation Components ---
  Widget _buildStepperItem(
    int stepNumber,
    String label,
    bool isActive, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : const Color(0xFFE2E8F0),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '$stepNumber',
                style: TextStyle(
                  color: isActive ? Colors.white : AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isActive ? AppColors.navy : AppColors.textMuted,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepperDivider(bool isPassed) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 16, left: 4, right: 4),
        color: isPassed ? AppColors.primary : const Color(0xFFE2E8F0),
      ),
    );
  }
}
