import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/network/realtime_sync_service.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/models/active_project_models.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/bz_app_bar.dart';
import 'providers/workspace_providers.dart';
import 'widgets/documents_tab_view.dart';
import 'widgets/dual_progress_card.dart';
import 'widgets/finance_tab_view.dart';
import 'widgets/milestone_sequence_card.dart';
import 'widgets/owner_progress_tab_view.dart';
import 'widgets/pending_owner_actions_card.dart';
import 'widgets/workspace_error_view.dart';
import 'widgets/workspace_loading_view.dart';

/// Project Workspace Shell for Dev6 (Active Project Features: OWN-SCR-017..033)
/// Reactive Riverpod consumer hosting the 5-tab workspace with prototype-matched
/// curved navy header, 5-tab navigation bar, and streamlined Overview tab.
class ProjectWorkspaceShell extends ConsumerStatefulWidget {
  final String projectId;
  final int initialTabIndex;

  const ProjectWorkspaceShell({
    super.key,
    required this.projectId,
    this.initialTabIndex = 0,
  });

  @override
  ConsumerState<ProjectWorkspaceShell> createState() =>
      _ProjectWorkspaceShellState();
}

class _ProjectWorkspaceShellState extends ConsumerState<ProjectWorkspaceShell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;
  Timer? _liveSyncTimer;
  StreamSubscription<RealtimeSyncEvent>? _sseSub;
  bool _isRetryingProject = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 4),
    );
    final realtime = ref.read(realtimeSyncServiceProvider);
    _sseSub = realtime.events.listen((evt) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) return;
      if ((evt.topic == 'workspace' || evt.topic == 'agreements' || evt.topic == 'notifications') &&
          (evt.projectId == null || evt.projectId == widget.projectId)) {
        _refreshWorkspace();
      }
    });
    _liveSyncTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted || realtime.isConnected) return;
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) return;
      _refreshWorkspace();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshWorkspace();
    }
  }

  void _refreshWorkspace() {
    final pid = widget.projectId;
    ref.invalidate(workspaceProjectProvider(pid));
    ref.invalidate(workspaceMilestonesProvider(pid));
    ref.invalidate(workspaceNoticesProvider(pid));
    ref.invalidate(workspaceFinanceSummaryProvider(pid));
    ref.invalidate(workspaceClaimsProvider(pid));
    ref.invalidate(workspacePaymentHistoryProvider(pid));
    ref.invalidate(workspaceVariationsProvider(pid));
    ref.invalidate(workspaceDecisionsProvider(pid));
    ref.invalidate(workspaceHandoverProvider(pid));
    ref.invalidate(workspaceHandoverHistoryProvider(pid));
  }

  @override
  void didUpdateWidget(covariant ProjectWorkspaceShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = widget.initialTabIndex.clamp(0, 4);
    if (oldWidget.initialTabIndex != widget.initialTabIndex &&
        _tabController.index != nextIndex) {
      _tabController.animateTo(nextIndex);
    }
  }

  @override
  void dispose() {
    _sseSub?.cancel();
    _liveSyncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  String _resolveWorkspaceErrorTitle(Object err, AppLocalizations? l10n) {
    final unwrapped = unwrapBuildZyncError(err);
    if (unwrapped is NotFoundException) {
      return l10n?.workspaceProjectNotAvailable ?? 'Project Not Available';
    }
    if (unwrapped is UnauthorizedException) {
      return 'Session Expired';
    }
    if (unwrapped is ForbiddenException) {
      return 'Access Restricted';
    }
    return 'Unable to Load Workspace';
  }

  Future<void> _handleProjectRetry() async {
    if (_isRetryingProject) return;
    setState(() => _isRetryingProject = true);
    try {
      ref.invalidate(workspaceProjectProvider(widget.projectId));
      await ref.read(workspaceProjectProvider(widget.projectId).future);
    } catch (err) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger != null) {
        final detail = formatBuildZyncErrorMessage(
          err,
          fallback: 'Still unable to load workspace. Please try again.',
        );
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(detail),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _isRetryingProject = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final projectAsync = ref.watch(workspaceProjectProvider(widget.projectId));

    return projectAsync.when(
      skipLoadingOnRefresh: false,
      loading: () => Scaffold(
        appBar: BzAppBar(
          title: l10n?.workspaceActiveTitle ?? 'Active Workspace',
        ),
        body: const WorkspaceLoadingView(),
      ),
      error: (err, stack) => Scaffold(
        appBar: BzAppBar(title: l10n?.workspaceErrorTitle ?? 'Workspace Error'),
        body: WorkspaceErrorView(
          title: _resolveWorkspaceErrorTitle(err, l10n),
          message: err,
          isRetrying: _isRetryingProject || projectAsync.isRefreshing,
          onRetry: _handleProjectRetry,
          onBack: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RoutePaths.myProjects);
            }
          },
        ),
      ),
      data: (project) => _buildWorkspaceContent(context, project),
    );
  }

  Widget _buildWorkspaceContent(
    BuildContext context,
    ActiveProjectModel project,
  ) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      body: Column(
        children: [
          _buildHeaderWithTabs(context, project, l10n),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const ClampingScrollPhysics(),
              children: [
                _buildOverviewTab(project),
                _buildProgressTab(project),
                _buildDocumentsTab(project),
                _buildFinanceTab(project),
                ActionsTabView(project: project),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderWithTabs(
    BuildContext context,
    ActiveProjectModel project,
    AppLocalizations? l10n,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppTokens.navyPrimary,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 22,
                    ),
                    tooltip: 'Back',
                    onPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        context.go(RoutePaths.myProjects);
                      }
                    },
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n?.workspaceTitle ?? 'Project Overview',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18.5,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                project.title,
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Text(
                              ' • ',
                              style: TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              _formatStatusLabel(project.status),
                              style: TextStyle(
                                color: _statusLabelColor(project.status),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    tooltip:
                        l10n?.workspaceNotificationCentreTooltip ??
                        'Notification Centre',
                    onPressed: () {
                      context.push('/notifications');
                    },
                  ),
                ],
              ),
            ),
            AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildNavTab(
                          index: 0,
                          icon: Icons.grid_view_rounded,
                          label: l10n?.workspaceTabOverview ?? 'Overview',
                        ),
                      ),
                      Expanded(
                        child: _buildNavTab(
                          index: 1,
                          icon: Icons.bar_chart_rounded,
                          label: l10n?.workspaceTabProgress ?? 'Progress',
                        ),
                      ),
                      Expanded(
                        child: _buildNavTab(
                          index: 2,
                          icon: Icons.description_outlined,
                          label: l10n?.workspaceTabDocuments ?? 'Docs',
                        ),
                      ),
                      Expanded(
                        child: _buildNavTab(
                          index: 3,
                          icon: Icons.account_balance_wallet_outlined,
                          label: l10n?.workspaceTabFinance ?? 'Finance',
                        ),
                      ),
                      Expanded(
                        child: _buildNavTab(
                          index: 4,
                          icon: Icons.checklist_rounded,
                          label: l10n?.workspaceTabActions ?? 'Actions',
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavTab({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _tabController.index == index;
    return InkWell(
      onTap: () => _tabController.animateTo(index),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0x33F97316)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected
                    ? AppTokens.constructionOrange
                    : const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                fontFamily: AppTypography.fontFamily,
                fontFamilyFallback: AppTypography.fontFamilyFallback,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: isSelected ? 26 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: AppTokens.constructionOrange,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatStatusLabel(String status) {
    final normalized = status.trim().toUpperCase();
    switch (normalized) {
      case 'ACTIVE':
        return 'Active';
      case 'COMPLETED':
        return 'Completed';
      case 'HANDOVER':
        return 'Handover';
      case 'SUSPENDED':
        return 'Suspended';
      case 'PLANNING':
        return 'Planning';
      case 'DRAFT':
        return 'Draft';
      default:
        return status.isEmpty ? 'Active' : status;
    }
  }

  Color _statusLabelColor(String status) {
    switch (status.trim().toUpperCase()) {
      case 'SUSPENDED':
        return const Color(0xFFF59E0B);
      case 'COMPLETED':
      case 'ACTIVE':
      default:
        return const Color(0xFF22C55E);
    }
  }

  // ==========================================
  // TAB 0: STREAMLINED PROJECT OVERVIEW
  // ==========================================
  Widget _buildOverviewTab(ActiveProjectModel project) {
    return AppBackground(
      blueprintOpacity: 0.05,
      child: RefreshIndicator(
        color: AppTokens.navyPrimary,
        onRefresh: () async {
          _refreshWorkspace();
          await ref.read(workspaceProjectProvider(widget.projectId).future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            DualProgressCard(
              reportedProgress: project.reportedProgress,
              acceptedProgress: project.acceptedProgress,
            ),
            const SizedBox(height: 16),
            MilestoneSequenceCard(
              milestones: project.milestones,
              onMilestoneTap: (ms) => context.push(
                '/workspace/${widget.projectId}/progress/${ms.id}',
              ),
            ),
            const SizedBox(height: 16),
            PendingOwnerActionsCard(project: project),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TAB 1: PROGRESS & STAGES (OWN-SCR-019 - M5-09 Deliverable)
  // ==========================================
  Widget _buildProgressTab(ActiveProjectModel project) {
    return OwnerProgressTabView(projectId: widget.projectId);
  }

  // ==========================================
  // TAB 2: DRAWINGS & DOCUMENTS (OWN-SCR-021 / M6-07)
  // ==========================================
  Widget _buildDocumentsTab(ActiveProjectModel project) {
    return DocumentsTabView(projectId: project.id);
  }

  // ==========================================
  // TAB 3: FINANCE & CLAIMS (OWN-SCR-023 / M6-11)
  // ==========================================
  Widget _buildFinanceTab(ActiveProjectModel project) {
    return FinanceTabView(projectId: widget.projectId);
  }
}

/// OWN-SCR-025: Workspace Actions Tab View (M6-14 & M6-18)
class ActionsTabView extends ConsumerWidget {
  final ActiveProjectModel project;

  const ActionsTabView({super.key, required this.project});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingDecisionsAsync = ref.watch(
      workspacePendingDecisionsCountProvider(project.id),
    );
    final chatThreadAsync = ref.watch(workspaceChatThreadProvider(project.id));
    final variationsAsync = ref.watch(workspaceVariationsProvider(project.id));
    final handoverBadge = ref.watch(
      workspaceHandoverStatusBadgeProvider(project.id),
    );
    final allMilestonesDone = project.isAllMilestonesCompleted;
    final doneMs = project.resolvedCompletedMilestonesCount;
    final totalMs = project.resolvedTotalMilestonesCount;

    final pendingDecisionsCount = pendingDecisionsAsync.asData?.value ?? 0;
    final chatThread = chatThreadAsync.asData?.value;
    final variations = variationsAsync.asData?.value ?? [];
    final pendingVariationsCount = variations
        .where((v) => v.status.isPendingDecision || v.status.isInReview)
        .length;
    final bool hasActiveHandoverDossier = handoverBadge == 'Ready for Review' ||
        handoverBadge == 'Returned for Correction' ||
        handoverBadge == 'Acknowledged' ||
        handoverBadge == 'Completed';
    final bool isHandoverUnlocked =
        allMilestonesDone || totalMs == 0 || hasActiveHandoverDossier;
    final String effectiveHandoverBadge = !isHandoverUnlocked
        ? 'Locked · $doneMs/$totalMs Milestones'
        : handoverBadge;
    final Color handoverBadgeColor;
    if (!isHandoverUnlocked) {
      handoverBadgeColor = AppTokens.amberDark;
    } else if (effectiveHandoverBadge == 'Review Required' ||
        effectiveHandoverBadge == 'Ready for Review' ||
        effectiveHandoverBadge == 'Returned' ||
        effectiveHandoverBadge == 'Returned for Correction') {
      handoverBadgeColor = AppTokens.amberDark;
    } else if (effectiveHandoverBadge == 'Acknowledged' ||
        effectiveHandoverBadge == 'Completed' ||
        effectiveHandoverBadge == 'Project Completed') {
      handoverBadgeColor = AppTokens.successGreen;
    } else {
      handoverBadgeColor = AppTokens.textSecondary;
    }

    return ListView(
      padding: const EdgeInsets.all(AppTokens.space16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Project Action Centre',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppTokens.navyPrimary,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Owner Hub',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTokens.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        _buildActionMenuCard(
          context: context,
          title: 'Material & Finish Decisions',
          subtitle: 'Tile, sanitaryware and paint selections',
          icon: Icons.palette_outlined,
          iconColor: AppTokens.amberDark,
          iconBg: const Color(0xFFFEF3C7),
          badge: pendingDecisionsCount > 0
              ? '$pendingDecisionsCount Pending Review'
              : 'All Resolved',
          badgeColor: pendingDecisionsCount > 0
              ? AppTokens.amberDark
              : AppTokens.successGreen,
          onTap: () {
            context.push('/project/${project.id}/actions/decisions');
          },
        ),
        _buildActionMenuCard(
          context: context,
          title: 'Variation Requests',
          subtitle: 'Review scope changes and contract impact',
          icon: Icons.edit_note_outlined,
          iconColor: AppTokens.infoBlue,
          iconBg: const Color(0xFFDBEAFE),
          badge: pendingVariationsCount > 0
              ? '$pendingVariationsCount Active Requests'
              : 'None Pending',
          badgeColor: pendingVariationsCount > 0
              ? AppTokens.infoBlue
              : AppTokens.textSecondary,
          onTap: () {
            context.push('/project/${project.id}/actions/variations');
          },
        ),
        _buildActionMenuCard(
          context: context,
          title: 'Project Messaging',
          subtitle: 'Message the contractor team',
          icon: Icons.chat_bubble_outline,
          iconColor: AppTokens.constructionOrange,
          iconBg: const Color(0xFFFFEDD5),
          badge: (chatThread != null && chatThread.unreadCount > 0)
              ? '${chatThread.unreadCount} New Messages'
              : 'Authorized PM Channel',
          badgeColor: (chatThread != null && chatThread.unreadCount > 0)
              ? AppTokens.constructionOrange
              : AppTokens.navyPrimary,
          onTap: () {
            context.push('/project/${project.id}/actions/messages');
          },
        ),
        _buildActionMenuCard(
          context: context,
          title: 'Digital Handover Review',
          subtitle: isHandoverUnlocked
              ? 'Review drawings, warranties and closeout'
              : 'Unlocks when all milestones reach 100% acceptance',
          icon: isHandoverUnlocked
              ? Icons.verified_user_outlined
              : Icons.lock_outline_rounded,
          iconColor: isHandoverUnlocked
              ? AppTokens.successGreen
              : AppTokens.amberDark,
          iconBg: isHandoverUnlocked
              ? const Color(0xFFD1FAE5)
              : const Color(0xFFFEF3C7),
          badge: effectiveHandoverBadge,
          badgeColor: handoverBadgeColor,
          onTap: () {
            context.push('/project/${project.id}/actions/handover');
          },
        ),
      ],
    );
  }

  Widget _buildActionMenuCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String badge,
    required Color badgeColor,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTokens.borderLight),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.space16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(
                              AppTokens.radiusFull,
                            ),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTokens.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
