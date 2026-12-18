import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/realtime_sync_service.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../domain/models/owner_quotation.dart';
import '../../../agreement/presentation/providers/agreement_providers.dart';
import '../../../tenders/presentation/providers/tender_providers.dart';
import '../../../workspace/presentation/providers/workspace_providers.dart';
import '../providers/quotation_providers.dart';
import '../widgets/ai_quotation_comparator_card.dart';
import '../widgets/quotation_card_view.dart';
import '../widgets/quotation_comparison_table.dart';

/// OWN-SCR-015 — Quotation Inbox & Multi-Bid Comparison Screen
/// Route: /project/:projectId/tenders/quotes
/// Matches the approved Second Brain prototype presentation and API Contract v2.4.
class QuotationInboxScreen extends ConsumerStatefulWidget {
  final String projectId;

  const QuotationInboxScreen({super.key, required this.projectId});

  @override
  ConsumerState<QuotationInboxScreen> createState() =>
      _QuotationInboxScreenState();
}

class _QuotationInboxScreenState extends ConsumerState<QuotationInboxScreen> {
  Timer? _livePollTimer;
  bool _isSelectingQuotation = false;
  bool _isPollingQuotes = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(quotationInboxProvider(widget.projectId).notifier).refresh();
      }
    });
    final realtime = ref.read(realtimeSyncServiceProvider);
    _sseSub = realtime.events.listen((evt) async {
      if (!mounted || _isPollingQuotes) return;
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) return;
      if ((evt.topic == 'quotes' || evt.topic == 'tenders' || evt.topic == 'agreements') &&
          (evt.projectId == null || evt.projectId == widget.projectId)) {
        _isPollingQuotes = true;
        try {
          await ref.read(quotationInboxProvider(widget.projectId).notifier).refresh(silent: true);
        } finally {
          _isPollingQuotes = false;
        }
      }
    });
    _livePollTimer = Timer.periodic(const Duration(seconds: 20), (_) async {
      if (!mounted || _isPollingQuotes || realtime.isConnected) return;
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) return;
      _isPollingQuotes = true;
      try {
        await ref.read(quotationInboxProvider(widget.projectId).notifier).refresh(silent: true);
      } finally {
        _isPollingQuotes = false;
      }
    });
  }

  StreamSubscription<RealtimeSyncEvent>? _sseSub;

  @override
  void dispose() {
    _sseSub?.cancel();
    _livePollTimer?.cancel();
    super.dispose();
  }

  void _showM3SelectionBoundaryDialog(OwnerQuotation quote) {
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
              'You have selected ${quote.contractorName} (Quote v${quote.version}).',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Total Bid: ${Formatters.formatLkr(quote.totalAmountMinorUnits)} · Duration: ${quote.durationMonths} Months.',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Text(
                'Selecting a quotation starts the agreement review. The project becomes active after the agreement is completed by both parties.',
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
            onPressed: _isSelectingQuotation
                ? null
                : () async {
              if (_isSelectingQuotation) return;
              setState(() => _isSelectingQuotation = true);
              Navigator.pop(ctx);
              try {
                // Call explicit repository selection workflow for exact quotation version
                await ref.read(agreementRepositoryProvider).selectQuotationForAward(
                  projectId: widget.projectId,
                  quotationId: quote.id,
                  quotationVersion: quote.version,
                  contractorId: quote.contractorId,
                  tenderId: quote.tenderId,
                );
                if (mounted) {
                  ref.invalidate(quotationInboxProvider(widget.projectId));
                  ref.invalidate(tenderTrackingProvider(widget.projectId));
                  ref.invalidate(ownerTendersListProvider);
                  ref.invalidate(ownerProjectsProvider);
                  context.push(
                    '/project/${widget.projectId}/agreement/select/${quote.id}',
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        formatBuildZyncErrorMessage(
                          e,
                          fallback: 'Could not select quotation right now.',
                        ),
                      ),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              } finally {
                if (mounted) {
                  setState(() => _isSelectingQuotation = false);
                }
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

  @override
  Widget build(BuildContext context) {
    final quotesAsync = ref.watch(quotationInboxProvider(widget.projectId));
    final isComparing = ref.watch(quotationComparisonViewModeProvider);
    final aiSummaryAsync = ref.watch(aiQuotationComparatorProvider(widget.projectId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        title: const Text(
          'Quotation Inbox & Comparison',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Refresh quotations',
            onPressed: () => ref
                .read(quotationInboxProvider(widget.projectId).notifier)
                .refresh(),
          ),
        ],
      ),
      body: AppBackground(
        blueprintOpacity: 0.06,
        child: quotesAsync.when(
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
                    'Failed to Load Quotations',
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
                      fallback: 'We could not load quotations. Check your connection and try again.',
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
                        .read(quotationInboxProvider(widget.projectId).notifier)
                        .refresh(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (quotes) {
            // Find quotes with unpriced items
            final unpricedBids =
                quotes.where((q) => q.hasUnpricedItems).toList();
            final hasExistingAward = quotes.any(
              (q) => q.hasAgreement || q.status == QuotationStatus.awarded,
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasExistingAward) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.verified_rounded, color: AppColors.success, size: 20),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Quotation Selected · Agreement Stage',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: Color(0xFF065F46),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'A contractor has already been selected for this project. Open the Agreement page to review the uploaded PDF and activate the project.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF065F46),
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                context.go('/project/${widget.projectId}/agreement/review');
                              },
                              icon: const Icon(Icons.description_outlined, size: 17),
                              label: const Text(
                                'Open Agreement Page',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Submitted Quotations',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${quotes.length} Contractor ${quotes.length == 1 ? 'Bid' : 'Bids'} Received',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (quotes.isNotEmpty)
                        Flexible(
                          flex: 0,
                          child: InkWell(
                            onTap: () {
                              ref
                                  .read(quotationComparisonViewModeProvider.notifier)
                                  .toggle();
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isComparing
                                        ? Icons.view_agenda_outlined
                                        : Icons.compare_arrows_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      isComparing
                                          ? 'Card View'
                                          : 'Compare ${quotes.length} Bids',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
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
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Dynamic Unpriced BOQ Item Notice Banner
                  if (unpricedBids.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Notice: Unpriced scope detected for ${unpricedBids.map((q) => '${q.contractorName} (${q.unpricedItemTitles.join(', ')})').join('; ')}. An unpriced item is not LKR 0. Request scope clarification before comparing final totals.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.navy,
                                height: 1.35,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // AI Quotation Comparator Card
                  if (quotes.length >= 2)
                    aiSummaryAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (err, stack) => TextButton.icon(
                        onPressed: () => ref.invalidate(
                          aiQuotationComparatorProvider(widget.projectId),
                        ),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Bid comparison unavailable. Retry'),
                      ),
                      data: (summary) => AiQuotationComparatorCard(
                        summary: summary,
                        bidsScannedCount: quotes.length,
                        onInspectTopPick: (quoteId) {
                          context.push(
                            '/project/${widget.projectId}/tenders/quotes/$quoteId',
                          );
                        },
                      ),
                    ),

                  // Content: Comparison Table vs Card View vs Empty State
                  if (quotes.isEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 30),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 36,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.inbox_outlined,
                              size: 32,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No Contractor Quotations Received Yet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Contractors invited to your tender are preparing their itemized BOQ breakdowns. You will receive notifications when bids arrive.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (isComparing)
                    QuotationComparisonTable(
                      quotes: quotes,
                      isSelectLocked: hasExistingAward,
                      onInspectQuote: (quoteId) {
                        context.push(
                          '/project/${widget.projectId}/tenders/quotes/$quoteId',
                        );
                      },
                      onSelectBid: (q) => _showM3SelectionBoundaryDialog(q),
                    )
                  else
                    ...quotes.map(
                      (q) => QuotationCardView(
                        quotation: q,
                        isSelectLocked: hasExistingAward,
                        onInspect: () {
                          context.push(
                            '/project/${widget.projectId}/tenders/quotes/${q.id}',
                          );
                        },
                        onSelect: () => _showM3SelectionBoundaryDialog(q),
                      ),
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
