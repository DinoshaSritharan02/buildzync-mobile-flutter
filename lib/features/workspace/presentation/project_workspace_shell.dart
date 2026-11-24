import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../core/utils/formatters.dart';
import '../../../mock/fixtures/active_project_fixture.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/bz_app_bar.dart';
import 'providers/workspace_providers.dart';
import 'widgets/current_stage_card.dart';
import 'widgets/dual_progress_card.dart';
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
  ConsumerState<ProjectWorkspaceShell> createState() => _ProjectWorkspaceShellState();
}

class _ProjectWorkspaceShellState extends ConsumerState<ProjectWorkspaceShell>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 4),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projectAsync = ref.watch(workspaceProjectProvider(widget.projectId));

    return projectAsync.when(
      loading: () => const Scaffold(
        appBar: BzAppBar(title: 'Active Workspace'),
        body: WorkspaceLoadingView(),
      ),
      error: (err, stack) => Scaffold(
        appBar: const BzAppBar(title: 'Workspace Error'),
        body: WorkspaceErrorView(
          title: 'Project Not Available',
          message: err.toString(),
          onRetry: () => ref.invalidate(workspaceProjectProvider(widget.projectId)),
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

  Widget _buildWorkspaceContent(BuildContext context, ActiveProjectModel project) {
    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: BzAppBar(
        title: project.title,
        titleWidget: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Project Workspace',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              project.title,
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Project Notices',
            onPressed: () {
              // Notification / notice bottom sheet
              _showNoticesModal(context, project.notices);
            },
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Project Information',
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
            SliverToBoxAdapter(
              child: OverviewHeroHeader(project: project),
            ),

            // Pinned 5-Tab Navigation Bar for Owner
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverTabBarDelegate(
                TabBar(
                  controller: _tabController,
                  isScrollable: false,
                  labelPadding: EdgeInsets.zero,
                  labelColor: AppTokens.navyPrimary,
                  unselectedLabelColor: AppTokens.textSecondary,
                  indicatorColor: AppTokens.constructionOrange,
                  indicatorWeight: 3,
                  indicatorSize: TabBarIndicatorSize.label,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                    fontFamily: 'Inter',
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 11.5,
                    fontFamily: 'Inter',
                  ),
                  tabs: const [
                    Tab(
                      iconMargin: EdgeInsets.only(bottom: 3),
                      icon: Icon(Icons.grid_view_rounded, size: 19),
                      text: 'Overview',
                    ),
                    Tab(
                      iconMargin: EdgeInsets.only(bottom: 3),
                      icon: Icon(Icons.trending_up_rounded, size: 19),
                      text: 'Progress',
                    ),
                    Tab(
                      iconMargin: EdgeInsets.only(bottom: 3),
                      icon: Icon(Icons.folder_open_rounded, size: 19),
                      text: 'Docs',
                    ),
                    Tab(
                      iconMargin: EdgeInsets.only(bottom: 3),
                      icon: Icon(Icons.account_balance_wallet_outlined, size: 19),
                      text: 'Finance',
                    ),
                    Tab(
                      iconMargin: EdgeInsets.only(bottom: 3),
                      icon: Icon(Icons.check_circle_outline_rounded, size: 19),
                      text: 'Actions',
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
            _buildActionsTab(project),
          ],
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
            onRefresh: () => ref.invalidate(workspaceProjectProvider(widget.projectId)),
          ),
          const SizedBox(height: AppTokens.space24),

          // 6. Project Notices & Activity Feed Section
          ProjectNoticesSection(
            notices: project.notices,
          ),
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
  Widget _buildDocumentsTab(ActiveProjectModel project) {
    final sampleDocs = [
      {'title': 'Standard Construction Agreement v1.0', 'cat': 'CONTRACT', 'date': '01 Jun 2026'},
      {'title': 'Approved Architectural Drawings v2.1', 'cat': 'DRAWING', 'date': '15 Jun 2026'},
      {'title': 'Structural Engineer Calculation Sheet', 'cat': 'ENGINEERING', 'date': '20 Jun 2026'},
      {'title': 'Final Approved Bill of Quantities (BOQ)', 'cat': 'FINANCIAL', 'date': '28 May 2026'},
    ];

    return ListView(
      padding: const EdgeInsets.all(AppTokens.space16),
      children: [
        _buildFutureMilestoneNotice(
          milestoneId: 'Milestone 6 (M6-07)',
          title: 'Controlled Drawing & Document Vault',
          description:
              'Formal document acknowledgment, version revision compare, and PDF drawing downloads will activate in Milestone 6.',
        ),
        const SizedBox(height: AppTokens.space16),
        const Text(
          'Controlled Project Documents',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppTokens.space12),
        ...sampleDocs.map((doc) => Container(
              margin: const EdgeInsets.only(bottom: AppTokens.space8),
              padding: const EdgeInsets.all(AppTokens.space12),
              decoration: BoxDecoration(
                color: AppTokens.surfaceWhite,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppTokens.borderLight),
              ),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(AppTokens.space8),
                  decoration: BoxDecoration(
                    color: AppTokens.navyPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  ),
                  child: const Icon(Icons.description_outlined, color: AppTokens.navyPrimary),
                ),
                title: Text(doc['title']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('${doc['cat']} • Issued on ${doc['date']}', style: const TextStyle(fontSize: 11)),
                trailing: const Icon(Icons.lock_outline, size: 16, color: AppTokens.textMuted),
              ),
            )),
      ],
    );
  }

  // ==========================================
  // TAB 3: FINANCE & CLAIMS (OWN-SCR-023 Preview)
  // ==========================================
  Widget _buildFinanceTab(ActiveProjectModel project) {
    return ListView(
      padding: const EdgeInsets.all(AppTokens.space16),
      children: [
        _buildFutureMilestoneNotice(
          milestoneId: 'Milestone 6 (M6-11)',
          title: 'Milestone Claims & External Payment Proofs',
          description:
              'Owner claim verification, external bank receipt slip uploads, and reconciliation will activate in Milestone 6.',
        ),
        const SizedBox(height: AppTokens.space16),
        FinancialKpiCard(
          contractAmountMinorUnits: project.contractAmountMinorUnits,
          paidAmountMinorUnits: project.paidAmountMinorUnits,
        ),
        const SizedBox(height: AppTokens.space16),
        const Text(
          'Milestone Claims History',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppTokens.space12),
        _buildSampleClaimCard(
          title: 'Claim #01 — Foundation & Substructure',
          amount: 'LKR 6,500,000.00',
          status: 'PAID · RECONCILED',
          statusColor: AppTokens.emeraldDark,
        ),
        _buildSampleClaimCard(
          title: 'Claim #02 — Ground Floor Superstructure',
          amount: 'LKR 5,500,000.00',
          status: 'PAID · RECONCILED',
          statusColor: AppTokens.emeraldDark,
        ),
        _buildSampleClaimCard(
          title: 'Claim #03 — First Floor Superstructure',
          amount: 'LKR 8,000,000.00',
          status: 'UNCLAIMED',
          statusColor: AppTokens.textSecondary,
        ),
      ],
    );
  }

  // ==========================================
  // TAB 4: ACTIONS & DECISIONS (OWN-SCR-025 Preview)
  // ==========================================
  Widget _buildActionsTab(ActiveProjectModel project) {
    return ListView(
      padding: const EdgeInsets.all(AppTokens.space16),
      children: [
        _buildFutureMilestoneNotice(
          milestoneId: 'Milestone 6 (M6-14 / M6-18)',
          title: 'Owner Decision Centre & Project Actions',
          description:
              'Material selections, scope variations, and direct contractor communication will activate in Milestone 6.',
        ),
        const SizedBox(height: AppTokens.space16),
        _buildActionMenuCard(
          title: 'Material & Finish Decisions',
          subtitle: 'Tile, bathroom fitting and paint packages (OWN-SCR-026)',
          icon: Icons.palette_outlined,
          badge: '2 Pending Options',
          badgeColor: AppTokens.amberDark,
        ),
        _buildActionMenuCard(
          title: 'Variation Requests',
          subtitle: 'Scope change reviews and contract impact summaries (OWN-SCR-028)',
          icon: Icons.edit_note_outlined,
          badge: '1 Under Review',
          badgeColor: AppTokens.infoBlue,
        ),
        _buildActionMenuCard(
          title: 'Project Messaging',
          subtitle: 'Trilingual communication with contractor team (OWN-SCR-030)',
          icon: Icons.chat_bubble_outline,
          badge: '3 Messages',
          badgeColor: AppTokens.constructionOrange,
        ),
        _buildActionMenuCard(
          title: 'Digital Handover Review',
          subtitle: 'Closeout checklist, as-built drawings & warranty (OWN-SCR-031)',
          icon: Icons.verified_user_outlined,
          badge: 'Scheduled for M8',
          badgeColor: AppTokens.textSecondary,
        ),
      ],
    );
  }

  // ==========================================
  // HELPER REUSABLE WIDGETS
  // ==========================================
  Widget _buildFutureMilestoneNotice({
    required String milestoneId,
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
          Row(
            children: [
              const Icon(Icons.info_outline, size: 14, color: AppTokens.amberDark),
              const SizedBox(width: AppTokens.space6),
              Text(
                milestoneId.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTokens.amberDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppTokens.navyPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.space2),
          Text(
            description,
            style: const TextStyle(fontSize: 11, color: AppTokens.textSecondary, height: 1.3),
          ),
        ],
      ),
    );
  }

  Widget _buildSampleClaimCard({
    required String title,
    required String amount,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space8),
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.borderLight),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: AppTokens.space4),
                Text(amount, style: const TextStyle(fontSize: 12, color: AppTokens.navyPrimary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space8, vertical: AppTokens.space4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Text(status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildActionMenuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required String badge,
    required Color badgeColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTokens.space8),
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppTokens.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppTokens.space8),
            decoration: BoxDecoration(
              color: AppTokens.navyPrimary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Icon(icon, color: AppTokens.navyPrimary, size: 20),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: AppTokens.space2),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTokens.textSecondary)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space6, vertical: AppTokens.space2),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Text(badge, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: badgeColor)),
          ),
        ],
      ),
    );
  }

  void _showNoticesModal(BuildContext context, List<ActiveProjectNotice> notices) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTokens.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTokens.radiusXl)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(AppTokens.space20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Project Notices', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).pop()),
                ],
              ),
              const SizedBox(height: AppTokens.space12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ProjectNoticesSection(notices: notices),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showProjectInfoDialog(BuildContext context, ActiveProjectModel project) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(project.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Contractor: ${project.contractorName} (${project.contractorGrade})'),
            const SizedBox(height: AppTokens.space4),
            Text('Location: ${project.siteLocation}'),
            const SizedBox(height: AppTokens.space4),
            Text('Status: ${project.status}'),
            const SizedBox(height: AppTokens.space4),
            Text('Contract Baseline: ${Formatters.formatLkr(project.contractAmountMinorUnits)}'),
            const SizedBox(height: AppTokens.space4),
            Text('Start Date: ${Formatters.formatDateShort(project.startDate)}'),
            const SizedBox(height: AppTokens.space4),
            Text('Target Completion: ${Formatters.formatDateShort(project.targetCompletionDate)}'),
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
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  const _SliverTabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent ? AppTokens.borderMedium : AppTokens.borderLight,
            width: 1.0,
          ),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: tabBar,
      ),
    );
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return oldDelegate.tabBar != tabBar;
  }
}

