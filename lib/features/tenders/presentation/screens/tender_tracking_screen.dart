import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes/route_paths.dart';
import '../../../../core/network/realtime_sync_service.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/widgets/bz_app_bar.dart';
import '../../../../shared/widgets/bz_card.dart';
import '../../../quotations/presentation/providers/quotation_providers.dart';
import '../../domain/models/project_tender.dart';
import '../../domain/models/tender_invitation.dart';
import '../providers/tender_providers.dart';

/// Tender Tracking Screen (OWN-SCR-014).
/// Real-time multi-firm invitation status tracking, addenda issuance,
/// and selective invitation cancellation.
class TenderTrackingScreen extends ConsumerStatefulWidget {
  final String projectId;

  const TenderTrackingScreen({
    super.key,
    required this.projectId,
  });

  @override
  ConsumerState<TenderTrackingScreen> createState() =>
      _TenderTrackingScreenState();
}

class _TenderTrackingScreenState extends ConsumerState<TenderTrackingScreen>
    with WidgetsBindingObserver {
  Timer? _livePollTimer;
  StreamSubscription<RealtimeSyncEvent>? _sseSub;
  bool _isSyncing = false;
  bool _redirectedToAgreement = false;

  String get projectId => widget.projectId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final realtime = ref.read(realtimeSyncServiceProvider);
    _sseSub = realtime.events.listen((evt) {
      if (!mounted) return;
      if ((evt.topic == 'tenders' || evt.topic == 'quotes' || evt.topic == 'agreements') &&
          (evt.projectId == null || evt.projectId == projectId)) {
        _silentRefresh();
      }
    });
    // Gentle fallback poll only when SSE is disconnected
    _livePollTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!realtime.isConnected) {
        _silentRefresh();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _silentRefresh();
    }
  }

  Future<void> _silentRefresh() async {
    if (!mounted || _isSyncing) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    _isSyncing = true;
    try {
      ref.read(ownerTendersListProvider.notifier).removeExpired();
      await Future.wait([
        ref.read(tenderTrackingProvider(projectId).notifier).refresh(silent: true),
        ref.read(ownerTendersListProvider.notifier).refresh(silent: true),
      ]);
    } finally {
      _isSyncing = false;
    }
  }

  @override
  void dispose() {
    _sseSub?.cancel();
    _livePollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showAddendumSheet(BuildContext context, WidgetRef ref, ProjectTender tender) {
    final notesController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.sheetRadius),
        ),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Issue Scope Addendum (v${tender.addendumVersion + 1})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Issuing an addendum updates the formal requirements across all bidding contractors simultaneously.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: notesController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText:
                        'Specify scope clarification, specification modifications, or updated timeline expectations...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 5) {
                      return 'Please enter at least 5 characters for the addendum.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (formKey.currentState!.validate()) {
                        final success = await ref
                            .read(tenderTrackingProvider(projectId).notifier)
                            .issueAddendum(notesController.text.trim());

                        if (success && sheetCtx.mounted) {
                          Navigator.of(sheetCtx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Addendum v${tender.addendumVersion + 1} published to contractors!'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Publish Addendum',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCancelDialog(
    BuildContext context,
    WidgetRef ref, {
    required String invitationId,
    required String contractorName,
  }) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Cancel Invitation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to cancel the quotation invitation to $contractorName?',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                hintText: 'Reason for cancellation (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Keep Active'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogCtx).pop();
              final reason = reasonController.text.trim().isEmpty
                  ? 'Withdrawn by owner'
                  : reasonController.text.trim();
              final ok = await ref
                  .read(tenderTrackingProvider(projectId).notifier)
                  .cancelInvitation(invitationId, reason);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Invitation to $contractorName cancelled.'
                          : 'Could not cancel invitation. Please try again.',
                    ),
                    backgroundColor: ok ? AppColors.textPrimary : AppColors.error,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Cancel Invitation'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tenderAsync = ref.watch(tenderTrackingProvider(projectId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: BzAppBar(
        title: 'Tender Tracking & Responses',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Status',
            onPressed: () {
              ref.invalidate(quotationInboxProvider(projectId));
              ref.read(tenderTrackingProvider(projectId).notifier).refresh();
              ref.read(ownerTendersListProvider.notifier).refresh(silent: true);
            },
          ),
        ],
      ),
      body: tenderAsync.when(
        data: (tender) {
          if (tender == null || tender.isExpired) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.inbox_outlined,
                      size: 48, color: AppColors.textMuted),
                  const SizedBox(height: 12),
                  const Text(
                    'No active tender found for this project.',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.go(RoutePaths.myProjects),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navy),
                    child: const Text('Go to My Projects',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
          }

          final hasAwardedInvitation = tender.invitations.any(
            (i) => i.status == TenderInvitationStatus.awarded,
          );
          final isInAgreementStage =
              tender.hasAgreement || tender.isAwarded || hasAwardedInvitation;

          if (tender.hasAgreement &&
              !_redirectedToAgreement &&
              GoRouter.maybeOf(context) != null) {
            _redirectedToAgreement = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                context.pushReplacement(
                  RoutePaths.agreementReviewByProject
                      .replaceFirst(':projectId', tender.projectId),
                );
              }
            });
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(tenderTrackingProvider(projectId).notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.space16),
              children: [
                // Top Summary Card
                _buildTopSummaryCard(context, ref, tender),
                const SizedBox(height: 12),

                // 3-Metric Summary Strip: Invited | Accepted | Pending (matches prototype 104159)
                _buildResponseStatsCard(tender),
                const SizedBox(height: 12),

                // Legal Intent Disclaimer (matches prototype 104159 & 104203)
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
                        Icons.info_outline_rounded,
                        color: Color(0xFFD97706),
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Invitation ACCEPTANCE indicates intent to quote. It is NOT an award. Formal selection and mutual contract signing are required before site mobilization.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.navy,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                if (isInAgreementStage || tender.isCancelled) ...[
                  _buildClosedTenderNotice(
                    context,
                    tender,
                    l10n,
                    isInAgreementStage: isInAgreementStage,
                  ),
                  const SizedBox(height: 16),
                ],

                // Contractor Responses Header + Issue Addendum (matches prototype 104159 & 104203)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Contractor Responses',
                        style: TextStyle(
                          fontSize: AppTokens.fontSizeSectionHeading,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    if (!tender.isClosed)
                      TextButton.icon(
                        onPressed: () =>
                            _showAddendumSheet(context, ref, tender),
                        icon: const Icon(
                          Icons.note_add_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        label: const Text(
                          'Issue Addendum',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      )
                    else
                      Text(
                        '${tender.invitations.length} Recipients',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Recipient Invitation Cards
                ...tender.invitations.map((inv) {
                  return _buildInvitationCard(context, ref, tender, inv, l10n);
                }),

                const SizedBox(height: 16),

                // Primary Orange CTA: View & Compare Submitted Quotations (only before award)
                if (tender.hasSubmittedQuotes && !isInAgreementStage) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        context.push(
                          '/project/${tender.projectId}/tenders/quotes',
                        );
                      },
                      icon: const Icon(
                        Icons.receipt_long_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                      label: const Text(
                        'View & Compare Submitted Quotations',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
        error: (err, _) => Center(
          child: Text('Error loading tender: $err'),
        ),
      ),
    );
  }

  Widget _buildTopSummaryCard(
      BuildContext context, WidgetRef ref, ProjectTender tender) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  tender.projectTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: tender.isDirect
                      ? AppColors.primaryLight
                      : AppTokens.surfaceSecondary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tender.isDirect ? 'DIRECT RFQ' : 'COMPETITIVE TENDER',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color:
                        tender.isDirect ? AppColors.primary : AppColors.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${tender.projectDistrict} • ${tender.roundReference}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          _buildRoundStatusBadge(tender, AppLocalizations.of(context)!),
          const SizedBox(height: 10),

          // Visual Deadlines & Live Red Countdown Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Response Deadline (${tender.submissionDeadlineDays} Days)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF991B1B),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Closes ${Formatters.formatDateShort(tender.effectiveResponseDeadline)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppTokens.navyDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 0,
                      child: _LiveDeadlineCountdownPill(
                        targetAt: tender.effectiveResponseDeadline,
                        isActiveRound: !tender.isCancelled && !tender.isAwarded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: Color(0xFFFECACA)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Award / Acceptance Window (${tender.awardWindowDays} Days)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTokens.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 0,
                      child: Text(
                        'Expires ${Formatters.formatDateShort(tender.effectiveAwardClosesAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTokens.navyDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Shared Specs & Addendum Version
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.description_outlined,
                        size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${tender.sharedAttachmentNames.length} Drawings Shared',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Addendum v${tender.addendumVersion}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResponseStatsCard(ProjectTender tender) {
    final invited = tender.invitations.length;
    final accepted = tender.acceptedCount + tender.quoteSubmittedCount;
    final pending = tender.pendingCount;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatColumn('$invited', 'Invited'),
          ),
          Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
          Expanded(
            child: _buildStatColumn('$accepted', 'Accepted'),
          ),
          Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
          Expanded(
            child: _buildStatColumn('$pending', 'Pending'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String count, String label) {
    return Column(
      children: [
        Text(
          count,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildRoundStatusBadge(ProjectTender tender, AppLocalizations l10n) {
    final label = tender.isAwarded
        ? l10n.tenderRoundBadgeAwarded
        : tender.isCancelled
            ? l10n.tenderRoundBadgeCancelled
            : tender.isClosed
                ? l10n.tenderRoundBadgeClosed
                : l10n.tenderRoundBadgeOpen;
    final color = tender.isAwarded
        ? AppColors.success
        : tender.isClosed
            ? AppColors.textSecondary
            : const Color(0xFF2563EB);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 12,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _buildClosedTenderNotice(
    BuildContext context,
    ProjectTender tender,
    AppLocalizations l10n, {
    bool isInAgreementStage = false,
  }) {
    final awarded = tender.isAwarded || isInAgreementStage;
    final cancelled = tender.isCancelled;
    final color = awarded ? AppColors.success : AppColors.textSecondary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: awarded ? const Color(0xFFECFDF5) : AppTokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: awarded ? const Color(0xFFA7F3D0) : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                awarded ? Icons.check_circle_outline : Icons.info_outline,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  awarded
                      ? l10n.tenderRoundNoticeAwarded
                      : cancelled
                          ? l10n.tenderRoundNoticeCancelled
                          : l10n.tenderRoundNoticeClosed,
                  style: TextStyle(
                    color: awarded ? const Color(0xFF065F46) : AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (awarded) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.push(
                    RoutePaths.agreementReviewByProject
                        .replaceFirst(':projectId', tender.projectId),
                  );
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
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInvitationCard(
    BuildContext context,
    WidgetRef ref,
    ProjectTender tender,
    TenderInvitation inv,
    AppLocalizations l10n,
  ) {
    Color statusColor;
    Color statusBgColor;

    switch (inv.status) {
      case TenderInvitationStatus.quoteSubmitted:
      case TenderInvitationStatus.awarded:
        statusColor = AppColors.success;
        statusBgColor = const Color(0xFFDCFCE7);
        break;
      case TenderInvitationStatus.accepted:
        statusColor = const Color(0xFFD97706);
        statusBgColor = const Color(0xFFFEF3C7);
        break;
      case TenderInvitationStatus.invited:
        statusColor = const Color(0xFF2563EB);
        statusBgColor = const Color(0xFFDBEAFE);
        break;
      case TenderInvitationStatus.declined:
      case TenderInvitationStatus.cancelled:
        statusColor = AppColors.error;
        statusBgColor = const Color(0xFFFEE2E2);
        break;
      case TenderInvitationStatus.notSelected:
      case TenderInvitationStatus.expired:
      case TenderInvitationStatus.unknown:
        statusColor = AppColors.textSecondary;
        statusBgColor = AppTokens.surfaceSecondary;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: BzCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top: Contractor Info & Status Badge
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    inv.contractorLogo,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 36,
                      height: 36,
                      color: AppColors.primaryLight,
                      child: const Icon(Icons.business,
                          size: 20, color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        inv.contractorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppColors.navy,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        inv.contractorGrade,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _invitationShortLabel(l10n, inv.status),
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Detailed Status Description
            Text(
              _invitationDescription(l10n, inv.status),
              style: TextStyle(
                fontSize: 12,
                color: statusColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            // Quoted Info if quoteSubmitted
            if ((inv.status == TenderInvitationStatus.quoteSubmitted ||
                    inv.status == TenderInvitationStatus.awarded ||
                    inv.status == TenderInvitationStatus.notSelected) &&
                inv.quotedAmountMinorUnits != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTokens.surfaceSecondary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Quoted Total',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.textMuted)),
                          Text(
                            Formatters.formatLkr(inv.quotedAmountMinorUnits!),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 0,
                      child: Text(
                        '${inv.attachedQuoteDocsCount} BOQ Docs',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],

            if (inv.cancelReason != null) ...[
              Text(
                'Cancel Reason: ${inv.cancelReason}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.error,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Card Bottom Actions
            if (inv.status == TenderInvitationStatus.invited ||
                inv.status == TenderInvitationStatus.accepted ||
                inv.status == TenderInvitationStatus.quoteSubmitted ||
                inv.status == TenderInvitationStatus.awarded ||
                inv.status == TenderInvitationStatus.notSelected) ...[
              const Divider(height: 18, thickness: 1, color: Color(0xFFF1F5F9)),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                  if (inv.status == TenderInvitationStatus.invited ||
                      inv.status == TenderInvitationStatus.accepted)
                    TextButton(
                      onPressed: () => _showCancelDialog(
                        context,
                        ref,
                        invitationId: inv.id,
                        contractorName: inv.contractorName,
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        minimumSize: const Size(0, 34),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Cancel Invitation'),
                    ),
                  if ((inv.quotationId?.isNotEmpty ?? false) ||
                      inv.status == TenderInvitationStatus.accepted ||
                      inv.status == TenderInvitationStatus.quoteSubmitted ||
                      inv.status == TenderInvitationStatus.awarded)
                    ElevatedButton.icon(
                      onPressed: () {
                        ref.invalidate(quotationInboxProvider(tender.projectId));
                        final quoteId = inv.quotationId;
                        if (quoteId != null && quoteId.isNotEmpty) {
                          context.push(
                            '/project/${tender.projectId}/tenders/quotes/$quoteId',
                          );
                        } else {
                          context.push(
                            '/project/${tender.projectId}/tenders/quotes',
                          );
                        }
                      },
                      icon: const Icon(Icons.description_outlined, size: 15),
                      label: const Text('View Quotation'),
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        minimumSize: const Size(0, 36),
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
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
    );
  }

  String _invitationShortLabel(
    AppLocalizations l10n,
    TenderInvitationStatus status,
  ) => switch (status) {
        TenderInvitationStatus.invited => l10n.tenderInvitationInvitedShort,
        TenderInvitationStatus.accepted => l10n.tenderInvitationAcceptedShort,
        TenderInvitationStatus.quoteSubmitted =>
          l10n.tenderInvitationSubmittedShort,
        TenderInvitationStatus.declined => l10n.tenderInvitationDeclinedShort,
        TenderInvitationStatus.cancelled => l10n.tenderInvitationCancelledShort,
        TenderInvitationStatus.awarded => l10n.tenderInvitationAwardedShort,
        TenderInvitationStatus.notSelected =>
          l10n.tenderInvitationNotSelectedShort,
        TenderInvitationStatus.expired => l10n.tenderInvitationExpiredShort,
        TenderInvitationStatus.unknown => l10n.tenderInvitationUnknownShort,
      };

  String _invitationDescription(
    AppLocalizations l10n,
    TenderInvitationStatus status,
  ) => switch (status) {
        TenderInvitationStatus.invited => l10n.tenderInvitationInvited,
        TenderInvitationStatus.accepted => l10n.tenderInvitationAccepted,
        TenderInvitationStatus.quoteSubmitted => l10n.tenderInvitationSubmitted,
        TenderInvitationStatus.declined => l10n.tenderInvitationDeclined,
        TenderInvitationStatus.cancelled => l10n.tenderInvitationCancelled,
        TenderInvitationStatus.awarded => l10n.tenderInvitationAwarded,
        TenderInvitationStatus.notSelected => l10n.tenderInvitationNotSelected,
        TenderInvitationStatus.expired => l10n.tenderInvitationExpired,
        TenderInvitationStatus.unknown => l10n.tenderInvitationUnknown,
      };
}

class _LiveDeadlineCountdownPill extends StatefulWidget {
  final DateTime targetAt;
  final bool isActiveRound;

  const _LiveDeadlineCountdownPill({
    required this.targetAt,
    required this.isActiveRound,
  });

  @override
  State<_LiveDeadlineCountdownPill> createState() =>
      _LiveDeadlineCountdownPillState();
}

class _LiveDeadlineCountdownPillState
    extends State<_LiveDeadlineCountdownPill> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.isActiveRound) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatRemaining() {
    final diff = widget.targetAt.difference(_now);
    if (diff.isNegative || diff.inSeconds <= 0) {
      return 'Expired';
    }
    final days = diff.inDays;
    final hours = (diff.inHours % 24).toString().padLeft(2, '0');
    final mins = (diff.inMinutes % 60).toString().padLeft(2, '0');
    final secs = (diff.inSeconds % 60).toString().padLeft(2, '0');
    return '${days}d ${hours}h ${mins}m ${secs}s';
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _formatRemaining();
    final isExpired = remaining == 'Expired';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isExpired ? const Color(0xFF991B1B) : const Color(0xFFDC2626),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.timer_outlined, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            remaining,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
