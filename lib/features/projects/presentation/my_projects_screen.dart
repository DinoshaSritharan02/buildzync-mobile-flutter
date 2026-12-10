import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/buildzync_button.dart';
import '../../../shared/widgets/owner_ui_kit.dart';
import '../../../shared/widgets/safe_asset_image.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../tenders/domain/models/project_tender.dart';
import '../../tenders/domain/models/tender_invitation.dart';
import '../../tenders/presentation/providers/tender_providers.dart';
import '../../workspace/domain/models/active_project_models.dart';
import '../../workspace/presentation/providers/workspace_providers.dart';
import '../domain/models/project_draft.dart';
import 'providers/project_draft_providers.dart';

/// My Projects Screen (OWN-SCR-009)
/// 100% UI, typography, color, asset, and user journey parity with the official Owner Prototype.
/// Displays Owner's Active Projects (Dev6) alongside Drafts & Tenders (Dev5 M2-06),
/// with a 5-tab segmented dashboard and guest authentication gate.
class MyProjectsScreen extends ConsumerStatefulWidget {
  const MyProjectsScreen({super.key});

  @override
  ConsumerState<MyProjectsScreen> createState() => _MyProjectsScreenState();
}

class _MyProjectsScreenState extends ConsumerState<MyProjectsScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  Timer? _liveSyncTimer;
  final Set<String> _deletingDraftIds = <String>{};
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 5, vsync: this);
    // Project statuses can change while another page is open (for example,
    // when a tender is awarded). Always fetch the latest list on entry.
    ref.invalidate(ownerProjectsProvider);
    ref.invalidate(ownerProjectInvitesProvider);
    // Live polling every 30 seconds with in-flight guard so Direct Requests, Tendering, and submitted Quotations update automatically
    _liveSyncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _silentSyncAll();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _silentSyncAll();
    }
  }

  Future<void> _silentSyncAll() async {
    if (!mounted || _isSyncing) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    final authState = ref.read(authNotifierProvider);
    if (authState.isGuest) return;
    _isSyncing = true;
    try {
      await Future.wait([
        ref.read(ownerTendersListProvider.notifier).refresh(silent: true),
        _refreshOwnerProjectsSilently(),
        _refreshOwnerInvitesSilently(),
      ]);
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _refreshOwnerProjectsSilently() async {
    try {
      final _ = await ref.refresh(ownerProjectsProvider.future);
    } catch (_) {
      // Silent background sync swallows transient errors.
    }
  }

  Future<void> _refreshOwnerInvitesSilently() async {
    try {
      final _ = await ref.refresh(ownerProjectInvitesProvider.future);
    } catch (_) {
      // Silent background sync swallows transient errors.
    }
  }

  Future<void> _manualRefreshAll() async {
    await Future.wait([
      ref.read(ownerTendersListProvider.notifier).refresh(),
      ref.read(ownerDraftsListProvider.notifier).refresh(),
      ref.refresh(ownerProjectsProvider.future),
      ref.refresh(ownerProjectInvitesProvider.future),
    ]);
  }

  @override
  void dispose() {
    _liveSyncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  void _createNewDraft(BuildContext context) {
    final newDraftId = 'draft_${DateTime.now().millisecondsSinceEpoch}';
    context.push(
      RoutePaths.projectIntakeBasic.replaceFirst(':projectId', newDraftId),
    );
  }

  String _localizedProjectStatus(AppLocalizations? l10n, String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return l10n?.myProjectsStatusActive ?? 'Active';
      case 'HANDOVER':
        return l10n?.myProjectsStatusHandover ?? 'Handover';
      case 'TENDER':
        return l10n?.myProjectsStatusTender ?? 'Tender';
      case 'AGREEMENT_PENDING':
        return l10n?.myProjectsStatusAgreementPending ?? 'Agreement Pending';
      case 'COMPLETED':
        return l10n?.myProjectsStatusCompleted ?? 'Completed';
      case 'DRAFT':
        return l10n?.myProjectsStatusDraft ?? 'Draft';
      default:
        return status;
    }
  }

  String _projectLoadErrorMessage(Object error) {
    if (error is ApiException && error.statusCode >= 500) {
      return 'The server could not load your projects (HTTP ${error.statusCode}). Please try again.';
    }
    return formatBuildZyncErrorMessage(
      error,
      fallback: 'Check your connection and try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final l10n = AppLocalizations.of(context);

    // GUEST AUTH GATE: Guest users have no private projects (OWN-UC-001)
    if (authState.isGuest) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: AppBackground(
          blueprintOpacity: 0.05,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: const BorderSide(color: AppColors.cardBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: const BoxDecoration(
                            color: AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_outline_rounded,
                            color: AppColors.primary,
                            size: 44,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          l10n?.myProjectsGuestTitle ??
                              'Sign In to View Your Projects',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n?.myProjectsGuestDescription ?? 'Project workspaces, milestones, financial claims, and approved variations are private to registered project owners.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 24),
                        BuildZyncButton(
                          text:
                              l10n?.myProjectsGuestSignInButton ??
                              'Sign In to Your Account',
                          icon: Icons.login_rounded,
                          onPressed: () {
                            context.push(RoutePaths.auth);
                          },
                        ),
                        const SizedBox(height: 12),
                        BuildZyncButton(
                          text:
                              l10n?.myProjectsGuestCreateAccountButton ??
                              'Create a Free Account',
                          icon: Icons.person_add_outlined,
                          isOutlined: true,
                          onPressed: () {
                            context.push('${RoutePaths.auth}?mode=register');
                          },
                        ),
                        const SizedBox(height: 16),
                        TextButton.icon(
                          onPressed: () =>
                              context.go(RoutePaths.contractorDirectory),
                          icon: const Icon(
                            Icons.explore_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          label: Text(
                            l10n?.myProjectsGuestBrowseDirectoryButton ??
                                'Browse Public Contractor Directory',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final ownerProjectsAsync = ref.watch(ownerProjectsProvider);
    final ownerInvitesAsync = ref.watch(ownerProjectInvitesProvider);
    final pendingInvites =
        ownerInvitesAsync.value ?? const <OwnerProjectInviteModel>[];
    final allProjects = ownerProjectsAsync.value ?? const <ActiveProjectModel>[];
    final activeList = allProjects.where((p) {
      final st = p.status.toUpperCase();
      return st == 'ACTIVE' || st == 'HANDOVER';
    }).toList();
    final completedList = allProjects
        .where((p) => p.status.toUpperCase() == 'COMPLETED')
        .toList();
    final agreementPendingProjectIds = allProjects
        .where((p) => p.status.toUpperCase() == 'AGREEMENT_PENDING')
        .map((p) => p.id)
        .toSet();
    final activeOrDoneIds = <String>{
      ...activeList.map((p) => p.id),
      ...completedList.map((p) => p.id),
    };

    final tendersAsync = ref.watch(ownerTendersListProvider);
    final allTenders = tendersAsync.value ?? const <ProjectTender>[];
    // Keep latest open tender per project (excluding projects already Active or Completed)
    final latestOpenByProject = <String, ProjectTender>{};
    for (final t in allTenders) {
      final st = t.status.toUpperCase();
      if (st == 'CANCELLED' || st == 'CLOSED' || st == 'EXPIRED' || t.isExpired) {
        continue;
      }
      if (activeOrDoneIds.contains(t.projectId)) continue;
      latestOpenByProject.putIfAbsent(t.projectId, () => t);
    }
    final directRequestList =
        latestOpenByProject.values.where((t) => t.isDirect).toList();
    final competitiveTenderList =
        latestOpenByProject.values.where((t) => !t.isDirect).toList();
    final tenderingProjectIds = latestOpenByProject.keys.toSet();
    final draftsAsync = ref.watch(ownerDraftsListProvider);
    final rawDrafts = draftsAsync.value ?? const <ProjectDraft>[];
    // Once a draft has an open Direct Request or Competitive Tender, show it under that tab instead of Drafts
    final drafts = rawDrafts
        .where((d) =>
            !tenderingProjectIds.contains(d.id) && !activeOrDoneIds.contains(d.id))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Header Bar
            Container(
              decoration: const BoxDecoration(
                color: AppTokens.surfaceWhite,
                border: Border(
                  bottom: BorderSide(color: AppTokens.borderLight, width: 1),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                            BzBadgePill(
                              label: l10n?.myProjectsEyebrow ??
                                  'PORTFOLIO DASHBOARD',
                              backgroundColor: AppTokens.accentOrangeLight,
                              foregroundColor: AppTokens.accentOrangeDark,
                              borderColor: Colors.transparent,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n?.myProjectsTitle ?? 'My Projects',
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontFamilyFallback:
                                    AppTypography.fontFamilyFallback,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppTokens.navyDark,
                                letterSpacing: -0.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 185),
                        child: BuildZyncButton(
                          text: l10n?.myProjectsNewProjectButton ?? 'New Project',
                          icon: Icons.add,
                          height: 40,
                          shrinkWrap: true,
                          onPressed: () => _createNewDraft(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => _openClaimJoinCodeDialog(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFED7AA)),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.vpn_key_outlined,
                            size: 16,
                            color: AppTokens.accentOrangeDark,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Have a Contractor Join Code?',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTokens.navyDark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            'Connect',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppTokens.accentOrangeDark,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: AppTokens.accentOrangeDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Segmented Tabs with Pill Indicator
                  Container(
                    height: 46,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppTokens.surfaceSecondary,
                      borderRadius: BorderRadius.circular(AppTokens.innerRadius),
                      border: Border.all(color: AppTokens.borderLight),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: AppTokens.surfaceWhite,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: AppTokens.shadowSm,
                      ),
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelColor: AppTokens.navyDark,
                      unselectedLabelColor: AppTokens.textSecondary,
                      labelStyle: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontFamilyFallback: AppTypography.fontFamilyFallback,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontFamilyFallback: AppTypography.fontFamilyFallback,
                        fontWeight: FontWeight.w500,
                        fontSize: 12.5,
                      ),
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: [
                        Tab(text: l10n?.myProjectsTabActive(activeList.length) ?? 'Active (${activeList.length})'),
                        Tab(text: l10n?.myProjectsTabDirectRequests(directRequestList.length) ?? 'Direct Requests (${directRequestList.length})'),
                        Tab(text: l10n?.myProjectsTabTendering(competitiveTenderList.length) ?? 'Tendering (${competitiveTenderList.length})'),
                        Tab(text: l10n?.myProjectsTabDrafts(drafts.length) ?? 'Drafts (${drafts.length})'),
                        Tab(text: l10n?.myProjectsTabDone(completedList.length) ?? 'Done (${completedList.length})'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const ClampingScrollPhysics(),
                children: [
                  // Tab 1: Active Projects
                  RefreshIndicator(
                    onRefresh: _manualRefreshAll,
                    child: ownerProjectsAsync.isLoading && activeList.isEmpty
                        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                        : ownerProjectsAsync.hasError && activeList.isEmpty
                        ? _buildEmptyStateView(
                            icon: Icons.cloud_off_outlined,
                            title: 'Could not load projects',
                            description: _projectLoadErrorMessage(
                              ownerProjectsAsync.error!,
                            ),
                            actionLabel: l10n?.myProjectsRetryButton ?? 'Retry',
                            onAction: () =>
                                ref.invalidate(ownerProjectsProvider),
                          )
                        : (activeList.isEmpty && pendingInvites.isEmpty)
                        ? _buildEmptyStateView(
                            icon: Icons.home_work_outlined,
                            title:
                                l10n?.myProjectsActiveEmptyTitle ??
                                'No Active Projects',
                            description:
                                l10n?.myProjectsActiveEmptyDescription ?? 'Projects move here once a quotation agreement is activated, or connect via a Contractor Join Code.',
                            actionLabel:
                                l10n?.myProjectsStartDraftButton ??
                                'Start Draft',
                            onAction: () => _createNewDraft(context),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
                            children: [
                              if (pendingInvites.isNotEmpty) ...[
                                _buildContractorInvitesSection(
                                  context,
                                  pendingInvites,
                                ),
                                const SizedBox(height: 16),
                              ],
                              for (var i = 0; i < activeList.length; i++) ...[
                                if (i > 0) const SizedBox(height: 12),
                                _buildActiveProjectCard(
                                  context,
                                  activeList[i],
                                ),
                              ],
                            ],
                          ),
                  ),
                  // Tab 2: Direct Requests
                  RefreshIndicator(
                    onRefresh: _manualRefreshAll,
                    child: ownerProjectsAsync.isLoading && directRequestList.isEmpty
                        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                        : directRequestList.isEmpty
                            ? _buildEmptyStateView(
                                icon: Icons.folder_open_rounded,
                                title: l10n?.myProjectsDirectRequestsEmptyTitle ?? 'No Direct Requests',
                                description: l10n?.myProjectsDirectRequestsEmptyDescription ??
                                    'No direct contractor quote requests pending.',
                                actionLabel: l10n?.welcomeExploreContractorsButton ?? 'Explore Contractors',
                                onAction: () => context.go(RoutePaths.contractorDirectory),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
                                itemCount: directRequestList.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 12),
                                itemBuilder: (context, index) => _buildTenderProjectCard(
                                  context,
                                  directRequestList[index],
                                  isAgreementStage: agreementPendingProjectIds.contains(
                                    directRequestList[index].projectId,
                                  ),
                                ),
                              ),
                  ),
                  // Tab 3: Tendering
                  RefreshIndicator(
                    onRefresh: _manualRefreshAll,
                    child: ownerProjectsAsync.isLoading && competitiveTenderList.isEmpty
                        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                        : competitiveTenderList.isEmpty
                            ? _buildEmptyStateView(
                                icon: Icons.gavel_rounded,
                                title: l10n?.myProjectsTenderingEmptyTitle ?? 'No Projects Found',
                                description: l10n?.myProjectsTenderingEmptyDescription ??
                                    'No projects currently in open tendering.',
                                actionLabel: l10n?.myProjectsBrowseDirectoryButton ?? 'Browse Directory',
                                onAction: () => context.go(RoutePaths.contractorDirectory),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
                                itemCount: competitiveTenderList.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 12),
                                itemBuilder: (context, index) => _buildTenderProjectCard(
                                  context,
                                  competitiveTenderList[index],
                                  isAgreementStage: agreementPendingProjectIds.contains(
                                    competitiveTenderList[index].projectId,
                                  ),
                                ),
                              ),
                  ),
                  // Tab 4: Drafts
                  RefreshIndicator(
                    onRefresh: _manualRefreshAll,
                    child: draftsAsync.when(
                      data: (_) {
                        if (drafts.isEmpty) {
                          return _buildEmptyStateView(
                            icon: Icons.folder_open_rounded,
                            title:
                                l10n?.myProjectsDraftsEmptyTitle ??
                                'No Saved Drafts',
                            description:
                                l10n?.myProjectsDraftsEmptyDescription ?? 'No draft projects saved. Start your project with AI scope assistance.',
                            actionLabel:
                                l10n?.myProjectsStartDraftButton ??
                                'Start Draft',
                            onAction: () => _createNewDraft(context),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
                          itemCount: drafts.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            return _buildDraftCard(context, drafts[index]);
                          },
                        );
                      },
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                      error: (err, _) => Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.cloud_off_rounded,
                                size: 44,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n?.myProjectsDraftsErrorTitle ??
                                    'Could Not Load Drafts',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                formatBuildZyncErrorMessage(
                                  err,
                                  fallback:
                                      l10n?.myProjectsDraftsErrorFallback ?? 'Unable to load your saved drafts right now.',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: () => ref
                                    .read(ownerDraftsListProvider.notifier)
                                    .refresh(),
                                icon: const Icon(Icons.refresh, size: 16),
                                label: Text(
                                  l10n?.myProjectsRetryButton ?? 'Retry',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Tab 5: Done
                  RefreshIndicator(
                    onRefresh: _manualRefreshAll,
                    child: completedList.isEmpty
                        ? _buildEmptyStateView(
                            icon: Icons.check_circle_outline_rounded,
                            title: l10n?.myProjectsDoneEmptyTitle ?? 'No Completed Projects',
                            description: l10n?.myProjectsDoneEmptyDescription ??
                                'No completed or handed over projects.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
                            itemCount: completedList.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) => _buildActiveProjectCard(context, completedList[index]),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveProjectCard(
    BuildContext context,
    ActiveProjectModel proj,
  ) {
    final l10n = AppLocalizations.of(context);
    final resolvedStatus = proj.status.isNotEmpty
        ? proj.status.toUpperCase()
        : 'ACTIVE';
    final showProgress = resolvedStatus == 'ACTIVE';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (resolvedStatus == 'AGREEMENT_PENDING') {
              context.push(
                RoutePaths.agreementReviewByProject
                    .replaceFirst(':projectId', proj.id),
              );
            } else if (resolvedStatus == 'TENDER' ||
                resolvedStatus == 'DIRECT_REQUEST') {
              context.push(
                RoutePaths.tenderTracking.replaceFirst(':projectId', proj.id),
              );
            } else {
              context.go(
                RoutePaths.workspace.replaceFirst(':projectId', proj.id),
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SafeAssetImage(
                      assetPath: proj.coverPhotoUrl,
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      borderRadius: 14,
                      fallbackIcon: Icons.home_work_outlined,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  proj.title,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontFamilyFallback:
                                        AppTypography.fontFamilyFallback,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTokens.navyDark,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                flex: 0,
                                child: StatusBadge(
                                  status: resolvedStatus,
                                  label: _localizedProjectStatus(
                                    l10n,
                                    resolvedStatus,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  l10n?.myProjectsLocationWithDefaultType(
                                        proj.siteLocation,
                                      ) ??
                                      '${proj.siteLocation} · Villa',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (showProgress) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: proj.reportedProgress,
                                      minHeight: 6,
                                      backgroundColor: const Color(0xFFE2E8F0),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            AppColors.primary,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '${(proj.reportedProgress * 100).toInt()}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.engineering_outlined,
                              size: 15,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${proj.contractorName} (${proj.contractorGrade})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n?.myProjectsOpenWorkspaceAction ??
                                'Open Workspace',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: AppColors.primary,
                          ),
                        ],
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

  Widget _buildDraftCard(BuildContext context, ProjectDraft draft) {
    final l10n = AppLocalizations.of(context);
    final formattedBudget = Formatters.formatLkr(draft.budgetMinorUnits ?? 0);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            context.push(
              RoutePaths.projectDraftReadiness.replaceFirst(
                ':projectId',
                draft.id,
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SafeAssetImage(
                      assetPath: draft.coverPhotoAsset,
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      borderRadius: 14,
                      fallbackIcon: Icons.home_work_outlined,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  draft.title.isEmpty
                                      ? (l10n?.myProjectsUntitledDraft ??
                                            'Untitled Draft Project')
                                      : draft.title,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusBadge(
                                status: 'DRAFT',
                                label: _localizedProjectStatus(l10n, 'DRAFT'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  '${draft.district} · ${draft.buildingType}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            draft.scopeDescription.isEmpty
                                ? (l10n?.myProjectsDraftBudgetDuration(
                                        formattedBudget,
                                        draft.durationMonths,
                                      ) ??
                                      'Target Budget: $formattedBudget · Duration: ${draft.durationMonths} Mos')
                                : draft.scopeDescription,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.edit_note_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                l10n?.myProjectsEstimatedBudget(
                                      formattedBudget,
                                    ) ??
                                    'Est: $formattedBudget',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () {
                                context.push(
                                  RoutePaths.projectIntakeBasic.replaceFirst(
                                    ':projectId',
                                    draft.id,
                                  ),
                                );
                              },
                              child: Text(
                                l10n?.myProjectsEditAction ?? 'Edit',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: _deletingDraftIds.contains(draft.id)
                                  ? null
                                  : () => _confirmDeleteDraft(draft),
                              icon: _deletingDraftIds.contains(draft.id)
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.delete_outline, size: 16),
                              label: Text(
                                l10n?.myProjectsDeleteDraftAction ?? 'Delete',
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    l10n?.myProjectsContinueSetupAction ??
                                        'Continue Setup',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 11,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTenderProjectCard(
    BuildContext context,
    ProjectTender tender, {
    bool isAgreementStage = false,
  }) {
    final firstInv = tender.invitations.isNotEmpty ? tender.invitations.first : null;
    final hasQuotes = tender.hasSubmittedQuotes;
    final inAgreementStage = isAgreementStage ||
        tender.isAwarded ||
        tender.invitations.any((i) => i.status == TenderInvitationStatus.awarded);
    final submittedInvs = tender.invitations
        .where((i) =>
            i.status == TenderInvitationStatus.quoteSubmitted ||
            i.status == TenderInvitationStatus.awarded)
        .toList();
    final quotedAmount = submittedInvs.isNotEmpty
        ? submittedInvs.first.quotedAmountMinorUnits
        : null;

    String statusLabel;
    Color statusColor;
    Color statusBg;
    if (inAgreementStage) {
      statusLabel = 'Quotation Selected · Agreement Stage';
      statusColor = const Color(0xFF047857);
      statusBg = const Color(0xFFDCFCE7);
    } else if (hasQuotes) {
      statusLabel = tender.isDirect
          ? 'Quote Received'
          : '${tender.quoteSubmittedCount} Quote(s) Received';
      statusColor = const Color(0xFF047857);
      statusBg = const Color(0xFFDCFCE7);
    } else if (tender.acceptedCount > 0) {
      statusLabel = 'Accepted · Preparing Quote';
      statusColor = const Color(0xFFB45309);
      statusBg = const Color(0xFFFEF3C7);
    } else {
      statusLabel = 'Invited · Pending Response';
      statusColor = const Color(0xFF1D4ED8);
      statusBg = const Color(0xFFDBEAFE);
    }

    final tenderCoverUrl = ref
        .read(ownerProjectsProvider)
        .value
        ?.where((p) => p.id == tender.projectId)
        .map((p) => p.coverPhotoUrl)
        .firstOrNull;

    final contractorSummary = tender.isDirect && firstInv != null
        ? '${firstInv.contractorName} (${firstInv.contractorGrade})'
        : '${tender.invitations.length} Contractor(s) Invited';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (inAgreementStage || hasQuotes)
              ? const Color(0xFFA7F3D0)
              : AppColors.cardBorder,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            if (inAgreementStage) {
              await context.push(
                RoutePaths.agreementReviewByProject
                    .replaceFirst(':projectId', tender.projectId),
              );
            } else {
              await context.push(
                RoutePaths.tenderTracking.replaceFirst(':projectId', tender.projectId),
              );
            }
            _silentSyncAll();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SafeAssetImage(
                      assetPath: tenderCoverUrl,
                      width: 74,
                      height: 74,
                      fit: BoxFit.cover,
                      borderRadius: 14,
                      fallbackIcon: Icons.gavel_rounded,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  tender.projectTitle.isEmpty
                                      ? 'Project Tender'
                                      : tender.projectTitle,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                    letterSpacing: -0.2,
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
                                  color: tender.isDirect
                                      ? AppColors.primaryLight
                                      : const Color(0xFFE0E7FF),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  tender.isDirect ? 'DIRECT RFQ' : 'TENDERING',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: tender.isDirect
                                        ? AppColors.primary
                                        : AppColors.navy,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  '${tender.projectDistrict} · $contractorSummary',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          quotedAmount != null
                              ? 'Quoted Total: ${Formatters.formatLkr(quotedAmount)}'
                              : 'Tap to track live contractor response',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: quotedAmount != null
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: quotedAmount != null
                                ? const Color(0xFF065F46)
                                : AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            inAgreementStage
                                ? 'Open Agreement'
                                : (hasQuotes ? 'View Quotation' : 'Track Status'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: AppColors.primary,
                          ),
                        ],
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

  Future<void> _confirmDeleteDraft(ProjectDraft draft) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: BzDialogHeader(
          title: l10n?.myProjectsDeleteDraftTitle ?? 'Delete this draft?',
          icon: Icons.delete_outline_rounded,
          iconColor: AppTokens.dangerRed,
          badgeColor: AppTokens.dangerRedLight,
        ),
        content: Text(
          l10n?.myProjectsDeleteDraftMessage ??
              'This draft project will be permanently deleted. You can\'t undo this action.',
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontFamilyFallback: AppTypography.fontFamilyFallback,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n?.myProjectsDeleteDraftAction ?? 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingDraftIds.add(draft.id));
    try {
      await ref.read(ownerDraftsListProvider.notifier).deleteDraft(draft.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n?.myProjectsDeleteDraftSuccess ?? 'Draft project deleted',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            formatBuildZyncErrorMessage(
              error,
              fallback:
                  l10n?.myProjectsDeleteDraftFailed ??
                  'Could not delete this draft. Please try again.',
            ),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _deletingDraftIds.remove(draft.id));
    }
  }

  Widget _buildEmptyStateView({
    required IconData icon,
    required String title,
    required String description,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: AppColors.primary, size: 40),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 20),
                    BuildZyncButton(
                      text: actionLabel,
                      height: 40,
                      shrinkWrap: true,
                      onPressed: onAction,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContractorInvitesSection(
    BuildContext context,
    List<OwnerProjectInviteModel> invites,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.link_rounded, size: 17, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              'Contractor Project Invitations (${invites.length})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final inv in invites) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
              boxShadow: AppTokens.shadowSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTokens.accentOrangeLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${inv.contractorName} · ${inv.contractorGrade}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTokens.accentOrangeDark,
                        ),
                      ),
                    ),
                    Text(
                      inv.inviteCode,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  inv.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${inv.location}, ${inv.district} · ${inv.milestonesCount} Milestones',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    BzBadgePill(
                      label: Formatters.formatLkr(inv.approvedContractMinorUnits),
                      backgroundColor: AppTokens.infoBlueLight,
                      foregroundColor: AppTokens.infoBlue,
                      borderColor: Colors.transparent,
                    ),
                    BzBadgePill(
                      label: '${inv.retentionPct.toStringAsFixed(1)}% Retention · ${inv.defectLiabilityMonths}M DLP',
                      backgroundColor: AppTokens.surfaceSecondary,
                      foregroundColor: AppTokens.navyDark,
                      borderColor: AppTokens.borderLight,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () => _handleDeclineInvite(inv),
                      child: const Text('Decline'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _handleAcceptInvite(inv),
                        icon: const Icon(Icons.check_circle_outline, size: 17),
                        label: const Text('Accept & Connect'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _handleAcceptInvite(OwnerProjectInviteModel inv) async {
    try {
      final repo = ref.read(workspaceRepositoryProvider);
      final projectId = await repo.acceptOwnerProjectInvite(inv.id);
      ref.invalidate(ownerProjectsProvider);
      ref.invalidate(ownerProjectInvitesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connected to ${inv.title}'),
          backgroundColor: AppColors.success,
        ),
      );
      if (projectId.isNotEmpty) {
        context.push(RoutePaths.workspace.replaceFirst(':projectId', projectId));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(formatBuildZyncErrorMessage(e, fallback: 'Unable to accept invitation.')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _handleDeclineInvite(OwnerProjectInviteModel inv) async {
    try {
      await ref.read(workspaceRepositoryProvider).declineOwnerProjectInvite(inv.id);
      ref.invalidate(ownerProjectInvitesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project invitation declined.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(formatBuildZyncErrorMessage(e, fallback: 'Unable to decline invitation.')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _openClaimJoinCodeDialog(BuildContext context) async {
    final claimedProjectId = await showDialog<String>(
      context: context,
      builder: (_) => _ClaimJoinCodeDialog(
        onSubmitCode: (code) async {
          final projectId = await ref
              .read(workspaceRepositoryProvider)
              .claimOwnerProjectByCode(code);
          ref.invalidate(ownerProjectsProvider);
          ref.invalidate(ownerProjectInvitesProvider);
          return projectId;
        },
      ),
    );

    if (!mounted || claimedProjectId == null || claimedProjectId.isEmpty) {
      return;
    }

    ScaffoldMessenger.of(this.context).showSnackBar(
      const SnackBar(
        content: Text('Project linked successfully!'),
        backgroundColor: AppColors.success,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      this.context.push(
        RoutePaths.workspace.replaceFirst(':projectId', claimedProjectId),
      );
    });
  }
}

class _ClaimJoinCodeDialog extends StatefulWidget {
  const _ClaimJoinCodeDialog({required this.onSubmitCode});

  final Future<String> Function(String code) onSubmitCode;

  @override
  State<_ClaimJoinCodeDialog> createState() => _ClaimJoinCodeDialogState();
}

class _ClaimJoinCodeDialogState extends State<_ClaimJoinCodeDialog> {
  final TextEditingController _ctrl = TextEditingController();
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _ctrl.text.trim();
    if (code.isEmpty || _isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      final projectId = await widget.onSubmitCode(code);
      if (!mounted) return;
      Navigator.of(context).pop(projectId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = formatBuildZyncErrorMessage(
          e,
          fallback: 'Invalid or expired join code.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Connect Contractor Project'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enter the Join Code shared by your Contractor PM (e.g. BZ-7K9P2M).',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            enabled: !_isSubmitting,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'Project Join Code',
              hintText: 'BZ-XXXXXX',
              border: const OutlineInputBorder(),
              errorText: _errorText,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(_isSubmitting ? 'Connecting...' : 'Connect'),
        ),
      ],
    );
  }
}
