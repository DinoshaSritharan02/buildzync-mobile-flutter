import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../core/utils/formatters.dart';
import '../../../mock/fixtures/active_project_fixture.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/widgets/bz_app_bar.dart';
import '../../../shared/widgets/dual_progress_bar.dart';
import '../../../shared/widgets/status_badge.dart';
import 'providers/workspace_providers.dart';
import 'widgets/workspace_error_view.dart';
import 'widgets/workspace_loading_view.dart';

/// Project Workspace Shell for Dev6 (Active Project Features: OWN-SCR-017..033)
/// Connected to Riverpod [workspaceProjectProvider] to handle Loading,
/// Missing-data / Error, and Active Data states cleanly.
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
      appBar: BzAppBar(
        title: project.title,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Project Hero Header Card
          _buildHeroHeader(project),

          // 5-Tab Navigation Bar for Owner
          Container(
            color: AppTokens.surfaceWhite,
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: AppTokens.navyPrimary,
              unselectedLabelColor: AppTokens.textSecondary,
              indicatorColor: AppTokens.navyPrimary,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              tabs: const [
                Tab(icon: Icon(Icons.dashboard_outlined, size: 18), text: 'Overview'),
                Tab(icon: Icon(Icons.trending_up, size: 18), text: 'Progress'),
                Tab(icon: Icon(Icons.folder_open_outlined, size: 18), text: 'Documents'),
                Tab(icon: Icon(Icons.account_balance_wallet_outlined, size: 18), text: 'Finance'),
                Tab(icon: Icon(Icons.check_circle_outline, size: 18), text: 'Actions'),
              ],
            ),
          ),
          const Divider(height: 1),

          // Tab Views (Dev6 Extension Points)
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(project),
                _buildProgressTab(),
                _buildDocumentsTab(),
                _buildFinanceTab(),
                _buildActionsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroHeader(ActiveProjectModel project) {
    return Container(
      color: AppTokens.navyDark,
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  project.contractorName,
                  style: const TextStyle(
                    color: AppTokens.amber,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              StatusBadge(status: project.status),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: AppTokens.textMuted),
              const SizedBox(width: AppTokens.space4),
              Expanded(
                child: Text(
                  project.siteLocation,
                  style: const TextStyle(
                    color: AppTokens.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                Formatters.formatLkrCompact(project.contractAmountMinorUnits),
                style: const TextStyle(
                  color: AppTokens.textOnNavy,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          DualProgressBar(
            reportedProgress: project.reportedProgress,
            acceptedProgress: project.acceptedProgress,
            height: 8,
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(ActiveProjectModel project) {
    return ListView(
      padding: const EdgeInsets.all(AppTokens.space16),
      children: [
        const Text(
          'Project Milestones',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppTokens.space12),
        if (project.milestones.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppTokens.space24),
            child: Center(
              child: Text(
                'No milestones scheduled for this project.',
                style: TextStyle(color: AppTokens.textSecondary),
              ),
            ),
          )
        else
          ...project.milestones.map((ms) => Card(
                margin: const EdgeInsets.only(bottom: AppTokens.space8),
                child: ListTile(
                  title: Text(ms.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('Target: ${Formatters.formatLkr(ms.targetAmountMinorUnits)}'),
                  trailing: StatusBadge(status: ms.status),
                ),
              )),
      ],
    );
  }

  Widget _buildProgressTab() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.camera_alt_outlined, size: 48, color: AppTokens.textMuted),
          SizedBox(height: AppTokens.space12),
          Text('Progress & Quality Inspections', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: AppTokens.space4),
          Text('Assigned to Dev6 (OWN-SCR-019..020)', style: TextStyle(color: AppTokens.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildDocumentsTab() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description_outlined, size: 48, color: AppTokens.textMuted),
          SizedBox(height: AppTokens.space12),
          Text('Drawings & Documents Vault', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: AppTokens.space4),
          Text('Assigned to Dev6 (OWN-SCR-021..022)', style: TextStyle(color: AppTokens.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildFinanceTab() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined, size: 48, color: AppTokens.textMuted),
          SizedBox(height: AppTokens.space12),
          Text('Milestone Claims & Bank Proofs', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: AppTokens.space4),
          Text('Assigned to Dev6 (OWN-SCR-023..024)', style: TextStyle(color: AppTokens.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildActionsTab() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.how_to_reg_outlined, size: 48, color: AppTokens.textMuted),
          SizedBox(height: AppTokens.space12),
          Text('Finish Selections & Variations', style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: AppTokens.space4),
          Text('Assigned to Dev6 (OWN-SCR-025..026)', style: TextStyle(color: AppTokens.textSecondary)),
        ],
      ),
    );
  }
}
