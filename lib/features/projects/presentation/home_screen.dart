import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/buildzync_button.dart';
import '../../../shared/widgets/owner_ui_kit.dart';
import '../../../shared/widgets/safe_asset_image.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../contractors/domain/models/contractor.dart' as api_contractor;
import '../../contractors/presentation/providers/contractor_providers.dart';
import '../../workspace/presentation/providers/workspace_providers.dart';
import 'widgets/home_hero_usp_carousel.dart';

/// OWN-SCR-002: Main Home Page (HomeScreen / /home)
/// 100% UI, typography, color, and user journey parity with the official Owner Prototype:
/// - Reused inside GlobalShellScaffold (with GlobalAppHeader and GlobalBottomBar)
/// - Authenticated State: Executive Welcome Back Card, Action Tiles, My Projects preview, and Pending Owner Actions
/// - Guest State: Guest Explorer Welcome Card, Start a Project lock CTA, Sign In Promotion Card, and Featured Contractors preview
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        blueprintOpacity: 0.06,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
            child: authState.isGuest
                ? _buildGuestHome(context, ref)
                : _buildAuthenticatedHome(context, ref, authState),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // AUTHENTICATED OWNER HOME VIEW
  // ===========================================================================
  Widget _buildAuthenticatedHome(
    BuildContext context,
    WidgetRef ref,
    dynamic authState,
  ) {
    final session = authState.sessionOrNull;
    final userName = session?.fullName ?? 'Project Owner';
    final projectsAsync = ref.watch(ownerProjectsProvider);
    final activeList = (projectsAsync.value ?? [])
        .where((p) {
          final st = p.status.toUpperCase();
          return st == 'ACTIVE' || st == 'HANDOVER' || st == 'COMPLETED' || st == 'ONHOLD';
        })
        .toList()
      ..sort((a, b) {
        int rank(String status) {
          switch (status.toUpperCase()) {
            case 'ACTIVE':
              return 0;
            case 'HANDOVER':
              return 1;
            case 'ONHOLD':
              return 2;
            case 'COMPLETED':
              return 3;
            default:
              return 4;
          }
        }
        return rank(a.status).compareTo(rank(b.status));
      });
    final activeProject = activeList.isNotEmpty ? activeList.first : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero Carousel: Slide 1 = Executive Welcome Back Card, Slides 2..5 = USP Banners (3s auto-scroll)
        HomeHeroUspCarousel(
          welcomeCard: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.white, Color(0xFFFBFBFD)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cardBorder, width: 1.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back,\n$userName',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                          letterSpacing: -0.2,
                          height: 1.15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 36,
                        height: 3,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Oversee construction milestones, review claims & approve architectural variations.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: const SafeAssetImage(
                    assetPath: 'assets/images/hero_team.jpg',
                    width: 102,
                    height: 94,
                    fit: BoxFit.cover,
                    fallbackIcon: Icons.engineering_rounded,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Action Tiles Row: Create Project (Orange) & Explore Contractors (White)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    final newDraftId = 'draft_${DateTime.now().millisecondsSinceEpoch}';
                    context.push(
                      RoutePaths.projectIntakeBasic.replaceFirst(':projectId', newDraftId),
                    );
                  },
                  borderRadius: BorderRadius.circular(AppTokens.cardRadius),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFF8514), AppColors.primary],
                      ),
                      borderRadius: BorderRadius.circular(AppTokens.cardRadius),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(AppTokens.radiusMd + 2),
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Create Project',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontFamilyFallback: AppTypography.fontFamilyFallback,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Start a new construction project',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontFamilyFallback: AppTypography.fontFamilyFallback,
                            fontSize: 12,
                            color: Colors.white,
                            height: 1.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: BzSurfaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
                  onTap: () => context.go(RoutePaths.contractorDirectory),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: AppTokens.infoBlueLight,
                              borderRadius: BorderRadius.circular(AppTokens.radiusMd + 2),
                            ),
                            child: const Icon(
                              Icons.person_search_outlined,
                              color: AppTokens.infoBlue,
                              size: 18,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: const BoxDecoration(
                              color: AppTokens.infoBlueLight,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              color: AppTokens.infoBlue,
                              size: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Explore Contractors',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontFamilyFallback: AppTypography.fontFamilyFallback,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppTokens.navyDark,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Find & compare verified builders',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontFamilyFallback: AppTypography.fontFamilyFallback,
                          fontSize: 12,
                          color: AppTokens.textSecondary,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // My Projects Section
        BzSectionHeader(
          title: 'My Projects',
          trailing: TextButton(
            onPressed: () => context.go(RoutePaths.myProjects),
            style: TextButton.styleFrom(
              foregroundColor: AppTokens.accentOrange,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            child: const Text(
              'View All →',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontFamilyFallback: AppTypography.fontFamilyFallback,
                fontWeight: FontWeight.w700,
                color: AppTokens.accentOrange,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Active Project Card
        if (projectsAsync.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator(color: AppTokens.accentOrange)),
          )
        else if (activeProject == null)
          const BzEmptyStateCard(
            icon: Icons.home_work_outlined,
            title: 'No Active Builds Yet',
            subtitle:
                'Create a project draft or accept a quotation to activate live workspace tracking.',
            accentColor: AppTokens.navyPrimary,
          )
        else
          BzSurfaceCard(
            padding: const EdgeInsets.all(16),
            onTap: () {
              context.go(
                RoutePaths.workspace.replaceFirst(':projectId', activeProject.id),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SafeAssetImage(
                      assetPath: activeProject.coverPhotoUrl,
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                      borderRadius: 12,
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
                                  activeProject.title,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontFamilyFallback:
                                        AppTypography.fontFamilyFallback,
                                    fontSize: 16,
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
                                child: StatusBadge(status: activeProject.status),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: AppTokens.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  activeProject.siteLocation,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.fontFamily,
                                    fontFamilyFallback:
                                        AppTypography.fontFamilyFallback,
                                    color: AppTokens.textSecondary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                                  child: LinearProgressIndicator(
                                    value: activeProject.reportedProgress,
                                    minHeight: 7,
                                    backgroundColor: AppTokens.borderLight,
                                    valueColor: const AlwaysStoppedAnimation<Color>(
                                      AppTokens.accentOrange,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${(activeProject.reportedProgress * 100).toInt()}%',
                                style: const TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontFamilyFallback:
                                      AppTypography.fontFamilyFallback,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: AppTokens.navyDark,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTokens.backgroundLight,
                    borderRadius: BorderRadius.circular(AppTokens.innerRadius),
                    border: Border.all(color: AppTokens.borderLight),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildCompactProjectMetric(
                          label: 'Contract',
                          value: _formatCompactLkr(
                            activeProject.contractAmountMinorUnits,
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: AppTokens.borderLight,
                      ),
                      Expanded(
                        child: _buildCompactProjectMetric(
                          label: 'Certified',
                          value: _formatCompactLkr(
                            activeProject.paidAmountMinorUnits > 0
                                ? activeProject.paidAmountMinorUnits
                                : activeProject.claimedAmountMinorUnits,
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        color: AppTokens.borderLight,
                      ),
                      Expanded(
                        child: _buildCompactProjectMetric(
                          label: 'Contractor',
                          value: activeProject.contractorName.split(' ').first,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),

        // Pending Owner Actions Section
        BzSectionHeader(
          title: 'Pending Owner Actions',
          trailing: TextButton(
            onPressed: () {
              if (activeProject != null) {
                context.go(
                  RoutePaths.workspace.replaceFirst(':projectId', activeProject.id),
                );
              } else {
                context.go(RoutePaths.myProjects);
              }
            },
            style: TextButton.styleFrom(
              foregroundColor: AppTokens.accentOrange,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            child: const Text(
              'View All →',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontFamilyFallback: AppTypography.fontFamilyFallback,
                fontWeight: FontWeight.w700,
                color: AppTokens.accentOrange,
                fontSize: 13,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        if (activeProject != null)
          _buildActionTile(
            context,
            title: 'Inspect Published Site Milestones',
            subtitle: '${activeProject.title} · Open active project workspace',
            icon: Icons.assignment_turned_in_outlined,
            iconColor: AppColors.primary,
            iconBg: AppColors.primaryLight,
            onTap: () {
              context.go(
                RoutePaths.workspace.replaceFirst(':projectId', activeProject.id),
              );
            },
          )
        else
          _buildActionTile(
            context,
            title: 'Start Your First Construction Draft',
            subtitle: 'Use AI Scope Assistant to outline rooms & target district',
            icon: Icons.add_home_work_outlined,
            iconColor: AppColors.primary,
            iconBg: AppColors.primaryLight,
            onTap: () => context.go(RoutePaths.myProjects),
          ),
      ],
    );
  }

  // ===========================================================================
  // GUEST EXPLORER HOME VIEW (OWN-UC-001)
  // ===========================================================================
  Widget _buildGuestHome(BuildContext context, WidgetRef ref) {
    final contractorsAsync = ref.watch(contractorListProvider);
    final contractors =
        (contractorsAsync.value ?? const <api_contractor.Contractor>[])
            .take(3)
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero Carousel for Guest Explorer: Slide 1 = Guest Welcome Card, Slides 2..5 = USP Banners (3s auto-scroll)
        HomeHeroUspCarousel(
          welcomeCard: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.white, Color(0xFFFBFBFD)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.cardBorder, width: 1.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'GUEST EXPLORER',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                            letterSpacing: 0.8,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Welcome to\nBuildZync',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                          height: 1.15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 36,
                        height: 3,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Discover verified contractors and explore construction services in Sri Lanka.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                  child: SafeAssetImage(
                    assetPath: 'assets/images/hero_team.jpg',
                    width: 102,
                    height: 94,
                    fit: BoxFit.cover,
                    fallbackIcon: Icons.engineering_rounded,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Action Tiles Row: Start a Project (Gates Auth) & Explore Contractors (Public)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => context.push(RoutePaths.auth),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    constraints: const BoxConstraints(minHeight: 140),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_outline_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Start a Project',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Sign in to draft & tender',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () => context.go(RoutePaths.contractorDirectory),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    constraints: const BoxConstraints(minHeight: 140),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.search,
                            color: AppColors.navy,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Explore Contractors',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Verified profiles & ratings',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Sign In Promotion Card
        Card(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: AppColors.primary.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Sign In for Full Project Control',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Registered Project Owners can create projects, invite up to 3 contractors to tender, compare itemized quotes, and track milestones with zero hidden fees.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: BuildZyncButton(
                        text: 'Sign In',
                        icon: Icons.login_rounded,
                        onPressed: () => context.push(RoutePaths.auth),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BuildZyncButton(
                        text: 'Register',
                        icon: Icons.person_add_outlined,
                        isOutlined: true,
                        onPressed: () => context.push('${RoutePaths.auth}?mode=register'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Featured Verified Contractors
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(
              child: Text(
                'Featured Contractors',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: () => context.go(RoutePaths.contractorDirectory),
              child: const Text(
                'View All →',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        ...contractors.map((c) => _buildFeaturedContractorCard(context, c)),
        const SizedBox(height: 8),

        // Why BuildZync? Trust Summary Card (matches prototype 104014)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Why BuildZync?',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              SizedBox(height: 14),
              _WhyBuildZyncRow(
                icon: Icons.verified_user_outlined,
                title: 'Verified Credentials',
                description:
                    'Business registration, tax IDs, and CIDA gradings are checked.',
              ),
              SizedBox(height: 12),
              _WhyBuildZyncRow(
                icon: Icons.show_chart_rounded,
                title: 'Milestone Oversight',
                description:
                    'Approve completed stages with photographic evidence before payments.',
              ),
              SizedBox(height: 12),
              _WhyBuildZyncRow(
                icon: Icons.handshake_outlined,
                title: 'Fair Tendering',
                description:
                    'Invite up to 3 competitive bids and compare quotes side-by-side.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatCompactLkr(int minorUnits) {
    final lkr = minorUnits / 100.0;
    if (lkr >= 1000000) {
      return 'LKR ${(lkr / 1000000).toStringAsFixed(1)}M';
    }
    if (lkr >= 1000) {
      return 'LKR ${(lkr / 1000).toStringAsFixed(0)}K';
    }
    return 'LKR ${lkr.toStringAsFixed(0)}';
  }

  Widget _buildCompactProjectMetric({
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedContractorCard(
    BuildContext context,
    api_contractor.Contractor c,
  ) {
    final tier = c.effectiveTrustTier;
    final hasPositiveTrust = tier != 'None';
    final Color badgeBg;
    final Color badgeIconColor;
    final Color badgeTextColor;
    switch (tier) {
      case 'CidaVerified':
        badgeBg = const Color(0xFFFEF3C7);
        badgeIconColor = const Color(0xFFD97706);
        badgeTextColor = const Color(0xFF1E3A8A);
        break;
      case 'BusinessVerified':
        badgeBg = const Color(0xFFCCFBF1);
        badgeIconColor = const Color(0xFF0F766E);
        badgeTextColor = const Color(0xFF0F766E);
        break;
      case 'IdentityVerified':
        badgeBg = const Color(0xFFDBEAFE);
        badgeIconColor = const Color(0xFF2563EB);
        badgeTextColor = const Color(0xFF1E40AF);
        break;
      default:
        badgeBg = const Color(0xFFF1F5F9);
        badgeIconColor = AppColors.textSecondary;
        badgeTextColor = AppColors.textSecondary;
        break;
    }
    final thumbnailAsset = c.coverAsset.trim().isNotEmpty
        ? c.coverAsset
        : c.logoAsset;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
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
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/contractor/${c.id}'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SafeAssetImage(
                    assetPath: thumbnailAsset,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    fallbackIcon: Icons.apartment_outlined,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.companyName,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            c.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        c.district,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasPositiveTrust) ...[
                              Icon(
                                Icons.verified_rounded,
                                size: 13,
                                color: badgeIconColor,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Flexible(
                              child: Text(
                                c.trustBadgeLabel,
                                style: TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontFamilyFallback:
                                      AppTypography.fontFamilyFallback,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: badgeTextColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required VoidCallback onTap,
  }) {
    return BzSurfaceCard(
      borderRadius: AppTokens.cardRadius,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(AppTokens.innerRadius),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontFamilyFallback: AppTypography.fontFamilyFallback,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTokens.navyDark,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontFamilyFallback: AppTypography.fontFamilyFallback,
                    fontSize: 12.5,
                    color: AppTokens.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 14,
            color: AppTokens.textMuted,
          ),
        ],
      ),
    );
  }
}

class _WhyBuildZyncRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _WhyBuildZyncRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
