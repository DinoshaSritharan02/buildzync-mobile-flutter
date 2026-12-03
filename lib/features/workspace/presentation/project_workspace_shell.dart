import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/models/active_project_models.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/bz_app_bar.dart';
import 'providers/workspace_providers.dart';
import 'widgets/current_stage_card.dart';
import 'widgets/documents_tab_view.dart';
import 'widgets/dual_progress_card.dart';
import 'widgets/finance_tab_view.dart';
import 'widgets/financial_kpi_card.dart';
import 'widgets/overview_hero_header.dart';
import 'widgets/owner_progress_tab_view.dart';
import 'widgets/project_notices_section.dart';
import 'widgets/quick_actions_grid.dart';
import 'widgets/wbs_milestones_section.dart';
import 'widgets/workspace_error_view.dart';
import 'widgets/workspace_loading_view.dart';

/// Project Workspace Shell for Dev6 (Active Project Features: OWN-SCR-017..033)
/// Primary delivery for Task M4-07.
/// Reactive Riverpod consumer hosting the 5-tab workspace with prototype-matched
/// Executive Overview Dashboard (Tab 0) and polished read-only child views.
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 4),
    );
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
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final projectAsync = ref.watch(workspaceProjectProvider(widget.projectId));

    return projectAsync.when(
      loading: () => Scaffold(
        appBar: BzAppBar(
          title: l10n?.workspaceActiveTitle ?? 'Active Workspace',
        ),
        body: const WorkspaceLoadingView(),
      ),
      error: (err, stack) => Scaffold(
        appBar: BzAppBar(title: l10n?.workspaceErrorTitle ?? 'Workspace Error'),
        body: WorkspaceErrorView(
          title: l10n?.workspaceProjectNotAvailable ?? 'Project Not Available',
          message: err,
          onRetry: () =>
              ref.invalidate(workspaceProjectProvider(widget.projectId)),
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
    final media = MediaQuery.of(context);
    final currentTextScale = media.textScaler.scale(16) / 16;
    final workspaceMedia = media.copyWith(
      textScaler: TextScaler.linear(
        currentTextScale < 1.2 ? 1.2 : currentTextScale,
      ),
    );
    final tabBarHeight =
        68.0 * (workspaceMedia.textScaler.scale(16) / 16).clamp(1.0, 1.35);

    return MediaQuery(
      data: workspaceMedia,
      child: Scaffold(
        backgroundColor: AppTokens.backgroundLight,
        appBar: BzAppBar(
          title: project.title,
          titleWidget: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                l10n?.workspaceTitle ?? 'Project Workspace',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Text(
                project.title,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Sync latest updates',
              onPressed: _refreshWorkspace,
            ),
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              tooltip:
                  l10n?.workspaceNotificationCentreTooltip ??
                  'Notification Centre',
              onPressed: () {
                context.push('/notifications');
              },
            ),
            IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip:
                  l10n?.workspaceProjectInfoTooltip ?? 'Project Information',
              onPressed: () {
                _showProjectInfoDialog(context, project);
              },
            ),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
            return [
              // Project Hero Context Header (OWN-SCR-018)
              SliverToBoxAdapter(child: OverviewHeroHeader(project: project)),

              // Pinned 5-Tab Navigation Bar for Owner
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverTabBarDelegate(
                  height: tabBarHeight,
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 14),
                    labelColor: AppTokens.navyPrimary,
                    unselectedLabelColor: AppTokens.textSecondary,
                    indicatorColor: AppTokens.constructionOrange,
                    indicatorWeight: 3.0,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: const UnderlineTabIndicator(
                      borderSide: BorderSide(
                        color: AppTokens.constructionOrange,
                        width: 3.0,
                      ),
                      borderRadius: BorderRadius.all(Radius.circular(3)),
                      insets: EdgeInsets.symmetric(horizontal: 10),
                    ),
                    tabs: [
                      _buildNavTab(
                        icon: Icons.grid_view_rounded,
                        label: l10n?.workspaceTabOverview ?? 'Overview',
                      ),
                      _buildNavTab(
                        icon: Icons.trending_up_rounded,
                        label: l10n?.workspaceTabProgress ?? 'Progress',
                      ),
                      _buildNavTab(
                        icon: Icons.folder_open_rounded,
                        label: l10n?.workspaceTabDocuments ?? 'Documents',
                      ),
                      _buildNavTab(
                        icon: Icons.account_balance_wallet_outlined,
                        label: l10n?.workspaceTabFinance ?? 'Finance',
                      ),
                      _buildNavTab(
                        icon: Icons.check_circle_outline_rounded,
                        label: l10n?.workspaceTabActions ?? 'Actions',
                      ),
                    ],
                  ),
                ),
              ),
            ];
          },
          body: TabBarView(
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
      ),
    );
  }

  // ==========================================
  // TAB 0: OVERVIEW DASHBOARD (M4-07 Deliverable)
  // ==========================================
  Widget _buildOverviewTab(ActiveProjectModel project) {
    return RefreshIndicator(
      color: AppTokens.navyPrimary,
      onRefresh: () async {
        ref.invalidate(workspaceProjectProvider(widget.projectId));
        await ref.read(workspaceProjectProvider(widget.projectId).future);
      },
      child: ListView(
        padding: const EdgeInsets.all(AppTokens.space16),
        children: [
          // 1. Dual Progress Overview Breakdown
          DualProgressCard(
            reportedProgress: project.reportedProgress,
            acceptedProgress: project.acceptedProgress,
          ),
          const SizedBox(height: AppTokens.space16),

          // 2. Financial Overview Summary
          FinancialKpiCard(
            contractAmountMinorUnits: project.contractAmountMinorUnits,
            paidAmountMinorUnits: project.paidAmountMinorUnits,
            onDetailsTap: () => _tabController.animateTo(3),
          ),
          const SizedBox(height: AppTokens.space16),

          // 3. Current Construction Stage Card
          CurrentStageCard(
            currentMilestone: project.currentActiveMilestone,
            onInspectStageTap: () => _tabController.animateTo(1),
          ),
          const SizedBox(height: AppTokens.space16),

          // 4. Quick Jump Action Tiles
          QuickActionsGrid(
            onTabSelected: (tabIndex) => _tabController.animateTo(tabIndex),
          ),
          const SizedBox(height: AppTokens.space24),

          // 5. Work Breakdown Structure & Milestones Section
          WbsMilestonesSection(
            milestones: project.milestones,
            onRefresh: () =>
                ref.invalidate(workspaceProjectProvider(widget.projectId)),
            onInspectMilestone: (ms) =>
                context.push('/workspace/${widget.projectId}/progress/${ms.id}'),
          ),
          const SizedBox(height: AppTokens.space24),

          // 6. Project Notices & Activity Feed Section
          ProjectNoticesSection(notices: project.notices),
          const SizedBox(height: AppTokens.space24),
        ],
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
  // TAB 2: DOCUMENTS VAULT (OWN-SCR-021 Preview)
  // ==========================================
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

  // ==========================================
  // HELPER REUSABLE WIDGETS
  // ==========================================
  void _showProjectInfoDialog(
    BuildContext context,
    ActiveProjectModel project,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(project.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Contractor: ${project.contractorName} (${project.contractorGrade})',
            ),
            const SizedBox(height: AppTokens.space4),
            Text('Location: ${project.siteLocation}'),
            const SizedBox(height: AppTokens.space4),
            Text('Status: ${project.status}'),
            const SizedBox(height: AppTokens.space4),
            Text(
              'Contract Baseline: ${Formatters.formatLkr(project.contractAmountMinorUnits)}',
            ),
            const SizedBox(height: AppTokens.space4),
            Text(
              'Start Date: ${Formatters.formatDateShort(project.startDate)}',
            ),
            const SizedBox(height: AppTokens.space4),
            Text(
              'Target Completion: ${Formatters.formatDateShort(project.targetCompletionDate)}',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildNavTab({required IconData icon, required String label}) {
    return Tab(
      height: 64,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 21),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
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

    final pendingDecisionsCount = pendingDecisionsAsync.asData?.value ?? 0;
    final chatThread = chatThreadAsync.asData?.value;
    final variations = variationsAsync.asData?.value ?? [];
    final pendingVariationsCount = variations
        .where((v) => v.status.isPendingDecision || v.status.isInReview)
        .length;
    final Color handoverBadgeColor;
    if (handoverBadge == 'Review Required' || handoverBadge == 'Returned') {
      handoverBadgeColor = AppTokens.amberDark;
    } else if (handoverBadge == 'Acknowledged' ||
        handoverBadge == 'Project Completed') {
      handoverBadgeColor = AppTokens.successGreen;
    } else {
      handoverBadgeColor = AppTokens.textSecondary;
    }

    return ListView(
      padding: const EdgeInsets.all(AppTokens.space16),
      children: [
        _buildFutureMilestoneNotice(
          title: 'Owner Decision Centre & Project Actions',
          description: 'Material selections, scope variations, direct communication, and digital handover closeouts.',
        ),
        const SizedBox(height: AppTokens.space16),
        _buildActionMenuCard(
          context: context,
          title: 'Material & Finish Decisions',
          subtitle: 'Tile, sanitaryware and paint selections',
          icon: Icons.palette_outlined,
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
          subtitle: 'Review drawings, warranties and closeout',
          icon: Icons.verified_user_outlined,
          badge: handoverBadge,
          badgeColor: handoverBadgeColor,
          onTap: () {
            context.push('/project/${project.id}/actions/handover');
          },
        ),
      ],
    );
  }

  Widget _buildFutureMilestoneNotice({
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.amber.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTokens.navyPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space2),
          Text(
            description,
            style: const TextStyle(
              fontSize: 14,
              color: AppTokens.textSecondary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionMenuCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required String badge,
    required Color badgeColor,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space8),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.borderLight),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.space16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTokens.navyPrimary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  ),
                  child: Icon(icon, color: AppTokens.navyPrimary, size: 22),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTokens.navyPrimary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space8,
                            vertical: AppTokens.space4,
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
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  const _SliverTabBarDelegate({required this.child, this.height = 56.0});

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        boxShadow: overlapsContent
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent
                ? AppTokens.borderMedium
                : AppTokens.borderLight,
            width: 1.0,
          ),
        ),
      ),
      child: Material(color: Colors.transparent, child: child),
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}
