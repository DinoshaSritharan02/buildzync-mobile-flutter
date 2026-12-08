import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/exceptions.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../projects/presentation/providers/project_draft_providers.dart';
import '../../domain/models/owner_quotation.dart';
import '../../../agreement/presentation/providers/agreement_providers.dart';
import '../providers/quotation_providers.dart';
import '../widgets/boq_line_item_tile.dart';
import '../widgets/quotation_attachments_card.dart';
import '../widgets/quotation_clarification_thread.dart';

/// OWN-SCR-016 — Quotation BOQ Detail, Attachments & Clarification Screen
/// Route: /project/:projectId/tenders/quotes/:quoteId
/// Matches the approved Second Brain prototype presentation and API Contract v2.4.
class QuotationDetailScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String quoteId;

  const QuotationDetailScreen({
    super.key,
    required this.projectId,
    required this.quoteId,
  });

  @override
  ConsumerState<QuotationDetailScreen> createState() =>
      _QuotationDetailScreenState();
}

class _QuotationDetailScreenState
    extends ConsumerState<QuotationDetailScreen> {
  bool _isSubmittingAction = false;

  void _showM3AwardBoundaryDialog(OwnerQuotation quote, bool isDirect) {
    if (_isSubmittingAction) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.handshake_outlined,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Review contractor selection',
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
              'Accepting ${quote.contractorName} (Quote v${quote.version}) for ${Formatters.formatLkr(quote.totalAmountMinorUnits)}.',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Text(
                'Confirming this quotation starts the agreement review. The project becomes active after the agreement is completed by both parties.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.navy,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Understood',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              if (_isSubmittingAction) return;
              setState(() => _isSubmittingAction = true);
              try {
                // Call explicit repository selection workflow for exact quotation version
                await ref.read(agreementRepositoryProvider).selectQuotationForAward(
                  projectId: widget.projectId,
                  quotationId: quote.id,
                  quotationVersion: quote.version,
                  contractorId: quote.contractorId,
                  tenderId: quote.tenderId,
                );
                ref.invalidate(quotationInboxProvider(widget.projectId));
                if (mounted) {
                  context.push(
                    '/project/${widget.projectId}/agreement/select/${quote.id}',
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to select quotation: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              } finally {
                if (mounted) setState(() => _isSubmittingAction = false);
              }
            },
            child: const Text(
              'Review Agreement',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleRejectQuotation(OwnerQuotation quote, bool isDirect) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Reject Quotation?',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isDirect
                  ? 'Reject ${quote.contractorName}\'s direct quotation?'
                  : 'Mark ${quote.contractorName}\'s quotation as rejected / not selected?',
              style: const TextStyle(fontSize: 13, color: AppColors.navy),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                hintText: 'Provide reason for rejection...',
                filled: true,
                fillColor: Color(0xFFF8FAFC),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reject Quotation'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      if (_isSubmittingAction) return;
      setState(() => _isSubmittingAction = true);
      final reason = reasonController.text.trim().isEmpty
          ? 'Owner selected another bidder'
          : reasonController.text.trim();
      final ok = await ref
          .read(quotationDetailProvider(widget.quoteId).notifier)
          .rejectQuotation(reason);

      if (mounted) {
        setState(() => _isSubmittingAction = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: ok ? AppColors.navy : AppColors.error,
            content: Text(
              ok
                  ? '${quote.contractorName}\'s quotation was marked as rejected.'
                  : 'Could not reject quotation. Please try again.',
            ),
          ),
        );
      }
    }
    reasonController.dispose();
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quoteAsync = ref.watch(quotationDetailProvider(widget.quoteId));
    final projectDraft = ref.watch(currentDraftNotifierProvider(widget.projectId)).draft;
    final isDirect = projectDraft.isDirect;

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
          quoteAsync.value != null
              ? '${quoteAsync.value!.contractorName} Bid'
              : 'Quotation Detail',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: AppBackground(
        blueprintOpacity: 0.06,
        child: quoteAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppColors.error,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Failed to Load Quotation',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatBuildZyncErrorMessage(
                      error,
                      fallback: 'We could not load this quotation. Check your connection and try again.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref
                        .read(quotationDetailProvider(widget.quoteId).notifier)
                        .refresh(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (quote) {
            if (quote == null) {
              return const Center(
                child: Text('Quotation not found.'),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Total & Schedule Summary Card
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
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Quotation v${quote.version}',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.successLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_outline,
                                    size: 12,
                                    color: AppColors.success,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Immutable Bid',
                                    style: TextStyle(
                                      color: AppColors.success,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Total Quotation Amount',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.formatLkr(quote.totalAmountMinorUnits),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1, color: AppColors.cardBorder),
                        const SizedBox(height: 14),
                        _buildDetailRow(
                          icon: Icons.timer_outlined,
                          label: 'Proposed Duration',
                          value: '${quote.durationMonths} Months',
                        ),
                        _buildDetailRow(
                          icon: Icons.calendar_today_outlined,
                          label: 'Proposed Start',
                          value: Formatters.formatDateShort(quote.proposedStartDate),
                        ),
                        _buildDetailRow(
                          icon: Icons.event_available_outlined,
                          label: 'Estimated Handover',
                          value: Formatters.formatDateShort(quote.proposedEndDate),
                        ),
                        _buildDetailRow(
                          icon: Icons.verified_outlined,
                          label: 'Bid Validity Until',
                          value: Formatters.formatDateShort(quote.validityDate),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Itemized Price Breakdown Card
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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Itemized Price Breakdown',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${quote.lineItems.length} items',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ...quote.lineItems.map(
                          (item) => BoqLineItemTile(item: item),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Inclusions & Exclusions Specification Card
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
                        const Text(
                          'Scope & Exclusions Specification',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Inclusions
                        const Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              color: AppColors.success,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Included in this Bid',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...quote.inclusions.map(
                          (inc) => Padding(
                            padding: const EdgeInsets.only(left: 22, bottom: 4),
                            child: Text(
                              '• $inc',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Divider(height: 1, color: AppColors.cardBorder),
                        const SizedBox(height: 14),
                        // Exclusions
                        const Row(
                          children: [
                            Icon(
                              Icons.remove_circle_outline,
                              color: AppColors.error,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Explicit Exclusions & Gaps',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...quote.exclusions.map(
                          (exc) => Padding(
                            padding: const EdgeInsets.only(left: 22, bottom: 4),
                            child: Text(
                              '• $exc',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Supporting Contractor Attachments Card
                  QuotationAttachmentsCard(quotation: quote),
                  const SizedBox(height: 16),

                  // Version-Bound Clarification Thread Card
                  QuotationClarificationThread(
                    messages: quote.clarificationMessages,
                    aiSuggestedQuestions: const [],
                    onSendMessage: (text) => ref
                        .read(quotationDetailProvider(widget.quoteId).notifier)
                        .sendClarification(text),
                  ),
                  const SizedBox(height: 24),

                  // Accept / Reject Action CTAs (hidden once a bid is already selected/awarded on this project)
                  Builder(
                    builder: (context) {
                      final hasAward = quote.hasAgreement ||
                          quote.status == QuotationStatus.awarded;

                      if (hasAward) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BuildZyncButton(
                              onPressed: () {
                                context.go('/project/${widget.projectId}/agreement/review');
                              },
                              text: 'Open Agreement Page',
                              icon: Icons.description_outlined,
                            ),
                          ],
                        );
                      }

                      if (quote.status == QuotationStatus.submitted ||
                          quote.status == QuotationStatus.underReview) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BuildZyncButton(
                              onPressed: _isSubmittingAction
                                  ? null
                                  : () => _showM3AwardBoundaryDialog(quote, isDirect),
                              isLoading: _isSubmittingAction,
                              text: isDirect
                                  ? 'Accept Quotation & Proceed to Agreement'
                                  : 'Accept & Select ${quote.contractorName}',
                              icon: Icons.check_circle_outline,
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                side: const BorderSide(color: AppColors.error, width: 1.1),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              onPressed: _isSubmittingAction
                                  ? null
                                  : () => _handleRejectQuotation(quote, isDirect),
                              icon: const Icon(
                                Icons.cancel_outlined,
                                color: AppColors.error,
                                size: 18,
                              ),
                              label: const Text(
                                'Reject Quotation',
                                style: TextStyle(
                                  color: AppColors.error,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      return const SizedBox.shrink();
                    },
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
