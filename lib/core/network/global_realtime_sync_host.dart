import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/agreement/presentation/providers/agreement_providers.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/contractors/presentation/providers/contractor_providers.dart';
import '../../features/projects/presentation/providers/project_draft_providers.dart';
import '../../features/quotations/presentation/providers/quotation_providers.dart';
import '../../features/tenders/presentation/providers/tender_providers.dart';
import '../../features/workspace/presentation/providers/workspace_providers.dart';
import 'realtime_sync_service.dart';

/// Global root-level real-time state sync bridge mounted once in [BuildZyncApp].
/// Listens to the shared Server-Sent Events (SSE) stream and dispatches silent
/// topic-scoped updates across every Riverpod provider & family (lists, details,
/// portfolios, workspaces, notifications) without resetting AI analysis cards.
class GlobalRealtimeSyncHost extends ConsumerStatefulWidget {
  final Widget child;

  const GlobalRealtimeSyncHost({super.key, required this.child});

  @override
  ConsumerState<GlobalRealtimeSyncHost> createState() =>
      _GlobalRealtimeSyncHostState();
}

class _GlobalRealtimeSyncHostState extends ConsumerState<GlobalRealtimeSyncHost>
    with WidgetsBindingObserver {
  StreamSubscription<RealtimeSyncEvent>? _sseSub;
  final Map<String, DateTime> _lastDispatched = <String, DateTime>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final realtime = ref.read(realtimeSyncServiceProvider);
    _sseSub = realtime.events.listen(_handleEvent);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _dispatchGlobalResumeSync();
    }
  }

  @override
  void dispose() {
    _sseSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool _shouldDispatch(String key, {Duration minGap = const Duration(milliseconds: 500)}) {
    final now = DateTime.now();
    final prev = _lastDispatched[key];
    if (prev != null && now.difference(prev) < minGap) {
      return false;
    }
    _lastDispatched[key] = now;
    return true;
  }

  void _handleEvent(RealtimeSyncEvent evt) {
    if (!mounted) return;
    final auth = ref.read(authNotifierProvider);
    if (auth.isGuest) return;

    final topic = evt.topic.toLowerCase();
    final pid = evt.projectId;
    if (!_shouldDispatch('$topic|${pid ?? ''}')) return;

    switch (topic) {
      case 'contractors':
      case 'verification':
        ref.read(contractorListProvider.notifier).refresh(silent: true);
        ref.invalidate(contractorDetailProvider);
        break;

      case 'tenders':
        ref.read(ownerTendersListProvider.notifier).refresh(silent: true);
        ref.invalidate(tenderTrackingProvider);
        ref.invalidate(ownerProjectsProvider);
        ref.invalidate(ownerProjectInvitesProvider);
        ref.invalidate(ownerDraftsListProvider);
        break;

      case 'quotes':
        if (pid != null && pid.isNotEmpty) {
          ref.read(quotationInboxProvider(pid).notifier).refresh(silent: true);
        }
        ref.invalidate(quotationDetailProvider);
        ref.read(ownerTendersListProvider.notifier).refresh(silent: true);
        break;

      case 'agreements':
        ref.invalidate(agreementDraftProvider);
        ref.invalidate(ownerProjectsProvider);
        ref.read(ownerTendersListProvider.notifier).refresh(silent: true);
        break;

      case 'workspace':
        ref.invalidate(ownerProjectsProvider);
        ref.invalidate(workspaceProjectProvider);
        ref.invalidate(workspaceMilestonesProvider);
        ref.invalidate(workspaceMilestoneDetailProvider);
        ref.invalidate(taskEvidenceRevisionsProvider);
        ref.invalidate(taskRectificationHistoryProvider);
        ref.invalidate(workspaceNoticesProvider);
        ref.invalidate(projectDocumentsProvider);
        ref.invalidate(documentDetailProvider);
        ref.invalidate(documentRevisionsProvider);
        ref.invalidate(documentCommentsProvider);
        ref.invalidate(workspaceFinanceSummaryProvider);
        ref.invalidate(workspaceClaimsProvider);
        ref.invalidate(workspaceClaimDetailProvider);
        ref.invalidate(workspacePaymentHistoryProvider);
        ref.invalidate(workspaceClaimPaymentsProvider);
        ref.invalidate(workspaceVariationsProvider);
        ref.invalidate(workspaceVariationDetailProvider);
        ref.invalidate(workspaceContractImpactProvider);
        ref.invalidate(workspaceDecisionsProvider);
        ref.invalidate(workspaceDecisionDetailProvider);
        ref.invalidate(workspaceHandoverProvider);
        ref.invalidate(workspaceHandoverHistoryProvider);
        ref.invalidate(workspaceChatThreadProvider);
        ref.invalidate(workspaceChatMessagesProvider);
        break;

      case 'notifications':
        ref.invalidate(appNotificationsProvider);
        ref.invalidate(revisionNotificationsProvider);
        break;
    }
  }

  void _dispatchGlobalResumeSync() {
    final auth = ref.read(authNotifierProvider);
    if (auth.isGuest) return;
    if (!_shouldDispatch('resume', minGap: const Duration(seconds: 2))) return;

    ref.read(contractorListProvider.notifier).refresh(silent: true);
    ref.invalidate(contractorDetailProvider);
    ref.invalidate(ownerProjectsProvider);
    ref.invalidate(appNotificationsProvider);
    ref.invalidate(revisionNotificationsProvider);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
