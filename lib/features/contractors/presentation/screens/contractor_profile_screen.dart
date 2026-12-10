import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/buildzync_button.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
import '../../../auth/domain/auth_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/models/contractor.dart';
import '../providers/contractor_providers.dart';
import '../widgets/photo_viewer_modal.dart';

/// Contractor Public Profile Screen (OWN-SCR-007).
/// Matches Owner Prototype screenshots 103526–103544:
/// - Curved dark navy header with bookmark action
/// - Hero cover card with CIDA Registered & CIDA grade badges
/// - Identity card with Verified Scope badge, bio, and specialization chips
/// - 3-card KPI strip (Experience, Completed Builds, Rating)
/// - Segmented Portfolio / Reviews tabs
/// - Direct 1-on-1 Engagement CTA card with real direct quote & save actions
class ContractorProfileScreen extends ConsumerStatefulWidget {
  final String contractorId;

  const ContractorProfileScreen({
    super.key,
    required this.contractorId,
  });

  @override
  ConsumerState<ContractorProfileScreen> createState() =>
      _ContractorProfileScreenState();
}

class _ContractorProfileScreenState
    extends ConsumerState<ContractorProfileScreen> {
  int _selectedTabIndex = 0; // 0 = Portfolio, 1 = Reviews

  void _handleRequestDirectQuotation(
    BuildContext context,
    Contractor contractor,
  ) {
    final authState = ref.read(authNotifierProvider);
    final directRoute = RoutePaths.directContractorIntake
        .replaceFirst(':contractorId', contractor.id);

    if (authState is AuthAuthenticated) {
      context.push(directRoute);
    } else {
      context.push(
        '${RoutePaths.auth}?mode=login&intendedRoute=${Uri.encodeComponent(directRoute)}',
      );
    }
  }

  Future<void> _handleToggleSave(
    BuildContext context,
    Contractor contractor,
  ) async {
    final authState = ref.read(authNotifierProvider);
    if (authState is! AuthAuthenticated) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'Sign in as a Project Owner to save contractors.',
            ),
            action: SnackBarAction(
              label: 'Sign In',
              textColor: AppColors.primary,
              onPressed: () => context.push(RoutePaths.auth),
            ),
          ),
        );
      return;
    }

    final ok = await ref
        .read(contractorDetailProvider(contractor.id).notifier)
        .toggleSave();
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update saved contractor right now.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final contractorAsync =
        ref.watch(contractorDetailProvider(widget.contractorId));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: contractorAsync.when(
          data: (contractor) {
            if (contractor == null) {
              return Scaffold(
                appBar: _buildCurvedAppBar(context, title: 'Contractor Profile'),
                body: const Center(child: Text('Contractor not found')),
              );
            }
            return _buildProfileContent(context, contractor);
          },
          loading: () => Scaffold(
            backgroundColor: AppColors.background,
            appBar: _buildCurvedAppBar(context, title: 'Contractor Profile'),
            body: const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ),
          error: (err, _) => Scaffold(
            backgroundColor: AppColors.background,
            appBar: _buildCurvedAppBar(context, title: 'Contractor Profile'),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: AppColors.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      formatBuildZyncErrorMessage(
                        err,
                        fallback: 'Could not load contractor profile.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => ref
                          .read(contractorDetailProvider(widget.contractorId)
                              .notifier)
                          .refresh(),
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildCurvedAppBar(
    BuildContext context, {
    required String title,
    Contractor? contractor,
  }) {
    return AppBar(
      backgroundColor: AppTokens.navyPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(RoutePaths.contractorDirectory);
          }
        },
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontFamilyFallback: AppTypography.fontFamilyFallback,
          fontSize: AppTypography.fontSizeSectionHeading,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        if (contractor != null)
          IconButton(
            tooltip: contractor.isSaved ? 'Remove bookmark' : 'Save contractor',
            icon: Icon(
              contractor.isSaved ? Icons.bookmark : Icons.bookmark_border,
              color: contractor.isSaved ? AppColors.primary : Colors.white,
            ),
            onPressed: () => _handleToggleSave(context, contractor),
          ),
      ],
    );
  }

  Widget _buildProfileContent(BuildContext context, Contractor contractor) {
    final tier = contractor.effectiveTrustTier;
    final isCida = tier == 'CidaVerified';
    final isBusiness = tier == 'BusinessVerified';
    final cidaLabel = contractor.cidaGrade.trim().isEmpty
        ? ''
        : (contractor.cidaGrade.toUpperCase().startsWith('CIDA')
            ? contractor.cidaGrade
            : 'CIDA ${contractor.cidaGrade}');
    final badgeBg = isCida
        ? const Color(0xFFFEF3C7)
        : isBusiness
            ? const Color(0xFFCCFBF1)
            : const Color(0xFFDBEAFE);
    final badgeFg = isCida
        ? const Color(0xFF1E3A8A)
        : isBusiness
            ? const Color(0xFF0F766E)
            : const Color(0xFF1E40AF);
    final badgeIconColor = isCida
        ? const Color(0xFFD97706)
        : isBusiness
            ? const Color(0xFF0D9488)
            : const Color(0xFF2563EB);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildCurvedAppBar(
        context,
        title: contractor.companyName,
        contractor: contractor,
      ),
      body: AppBackground(
        blueprintOpacity: 0.05,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Hero Cover Card with CIDA badges (matches prototype 103526)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 196,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SafeAssetImage(
                        assetPath: contractor.coverAsset,
                        fit: BoxFit.cover,
                        fallbackIcon: Icons.business,
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.12),
                              Colors.black.withValues(alpha: 0.58),
                            ],
                          ),
                        ),
                      ),
                      if (contractor.isVerified)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: badgeIconColor.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_rounded,
                                  color: badgeIconColor,
                                  size: 13,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  contractor.trustBadgeLabel,
                                  style: TextStyle(
                                    color: badgeFg,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (isCida && cidaLabel.isNotEmpty)
                        Positioned(
                          bottom: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.navy.withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              cidaLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2. Contractor Identity Card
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                contractor.companyName,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 14,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      '${contractor.district}, ${contractor.province}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFF59E0B),
                                size: 16,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                contractor.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (contractor.isVerified)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_rounded,
                                  size: 13,
                                  color: badgeIconColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  contractor.trustBadgeLabel,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: badgeFg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$cidaLabel · ${contractor.reviewCount} reviews',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (contractor.bio.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        contractor.bio,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                    if (contractor.specializations.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: contractor.specializations.map((spec) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              spec,
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. Three KPI Cards Row (matches prototype 103526)
              Row(
                children: [
                  Expanded(
                    child: _buildKpiCard(
                      value: '${contractor.yearsInBusiness}+ Yrs',
                      label: 'Experience',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildKpiCard(
                      value: '${contractor.completedProjectsCount}',
                      label: 'Completed Builds',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildKpiCard(
                      value: '${contractor.rating.toStringAsFixed(1)} ★',
                      label: 'Client Rating',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 4. Segmented Tabs: Portfolio (N) | Reviews (N) (matches prototype 103530 & 103540)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildSegmentButton(
                        label: 'Portfolio (${contractor.portfolio.length})',
                        isSelected: _selectedTabIndex == 0,
                        onTap: () => setState(() => _selectedTabIndex = 0),
                      ),
                    ),
                    Expanded(
                      child: _buildSegmentButton(
                        label: 'Reviews (${contractor.reviews.length})',
                        isSelected: _selectedTabIndex == 1,
                        onTap: () => setState(() => _selectedTabIndex = 1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 5. Active Tab Content
              if (_selectedTabIndex == 0)
                _buildPortfolioSection(context, contractor)
              else
                _buildReviewsSection(contractor),
              const SizedBox(height: 18),

              // 6. Direct 1-on-1 Engagement CTA Card (matches prototype 103530 & 103544)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x08000000),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Direct 1-on-1 Engagement',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Invite ${contractor.companyName} directly to submit a private itemized quotation for your build.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    BuildZyncButton(
                      text: 'Request Direct Quotation',
                      icon: Icons.request_quote_outlined,
                      onPressed: () =>
                          _handleRequestDirectQuotation(context, contractor),
                    ),
                    const SizedBox(height: 10),
                    BuildZyncButton(
                      text: contractor.isSaved ? 'Saved' : 'Save Contractor',
                      icon: contractor.isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      isOutlined: true,
                      onPressed: () => _handleToggleSave(context, contractor),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpiCard({required String value, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
        border: Border.all(color: AppTokens.borderLight),
        boxShadow: AppTokens.shadowCard,
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontFamilyFallback: AppTypography.fontFamilyFallback,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTokens.navyDark,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontFamilyFallback: AppTypography.fontFamilyFallback,
              fontSize: 12,
              color: AppTokens.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x12000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.navy : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildPortfolioSection(BuildContext context, Contractor contractor) {
    if (contractor.portfolio.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 36,
              color: AppColors.textMuted,
            ),
            SizedBox(height: 8),
            Text(
              'No portfolio projects published yet',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: contractor.portfolio
          .map((project) => _buildPortfolioCard(context, project))
          .toList(),
    );
  }

  Widget _buildPortfolioCard(BuildContext context, ContractorProject project) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          PhotoViewerModal.show(
            context,
            imageAsset: project.photoAsset,
            title: project.title,
            subtitle: '${project.location} · ${project.completionYear}',
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(15)),
              child: SafeAssetImage(
                assetPath: project.photoAsset,
                height: 168,
                width: double.infinity,
                fit: BoxFit.cover,
                fallbackIcon: Icons.photo_outlined,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          project.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                      if (project.sizeSqFt > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${project.sizeSqFt.toStringAsFixed(0)} sq.ft',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${project.completionYear} · ${project.location}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (project.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      project.description,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (project.costMinorUnits != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      Formatters.formatLkr(project.costMinorUnits!),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewsSection(Contractor contractor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Reviews Summary Card (matches prototype 103540)
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Text(
                contractor.rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(5, (index) {
                        final filled = index < contractor.rating.round();
                        return Icon(
                          filled ? Icons.star_rounded : Icons.star_border_rounded,
                          color: AppTokens.amber,
                          size: 18,
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Based on ${contractor.reviewCount} client reviews',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (contractor.reviews.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Center(
              child: Text(
                'No verified client reviews yet.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          ...contractor.reviews.map((rev) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                rev.reviewerName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                  color: AppColors.navy,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Verified Owner',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF059669),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        rev.reviewDate,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      ...List.generate(5, (i) {
                        return Icon(
                          i < rev.rating.round()
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 14,
                          color: AppTokens.amber,
                        );
                      }),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rev.projectTitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    rev.reviewText,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
