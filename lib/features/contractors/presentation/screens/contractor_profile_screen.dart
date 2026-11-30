import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes/route_paths.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../auth/domain/auth_state.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/models/contractor.dart';
import '../providers/contractor_providers.dart';
import '../widgets/photo_viewer_modal.dart';

/// Contractor Public Profile Screen (OWN-SCR-007).
/// Displays CIDA credentials, portfolio gallery with zoom modal, client reviews,
/// and an authentication-gated "Request Direct Quotation" CTA.
class ContractorProfileScreen extends ConsumerWidget {
  final String contractorId;

  const ContractorProfileScreen({
    super.key,
    required this.contractorId,
  });

  void _handleRequestDirectQuotation(
      BuildContext context, WidgetRef ref, Contractor contractor) {
    final authState = ref.read(authNotifierProvider);
    final directRoute = RoutePaths.directContractorIntake
        .replaceFirst(':contractorId', contractor.id);

    if (authState is AuthAuthenticated) {
      // Authenticated Owner -> navigate directly to Direct Contractor Intake
      context.push(directRoute);
    } else {
      // Guest -> redirect to Auth with intended destination preserved
      context.push(
        '${RoutePaths.auth}?mode=login&intendedRoute=${Uri.encodeComponent(directRoute)}',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contractorAsync = ref.watch(contractorDetailProvider(contractorId));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: contractorAsync.when(
        data: (contractor) {
          if (contractor == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Contractor Profile')),
              body: const Center(child: Text('Contractor not found')),
            );
          }
          return _buildProfileContent(context, ref, contractor);
        },
        loading: () => const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
        error: (err, _) => Column(
          children: [
            AppBar(
              title: const Text('Contractor Profile'),
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          size: 48, color: AppColors.error),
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
                            .read(contractorDetailProvider(contractorId).notifier)
                            .refresh(),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent(
      BuildContext context, WidgetRef ref, Contractor contractor) {
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              // Hero Sliver AppBar with Cover Photo
              SliverAppBar(
                expandedHeight: 220,
                pinned: true,
                backgroundColor: AppColors.navy,
                leading: IconButton(
                  icon: const CircleAvatar(
                    backgroundColor: Colors.black45,
                    child: Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  ),
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(RoutePaths.contractorDirectory);
                    }
                  },
                ),
                actions: [
                  IconButton(
                    icon: CircleAvatar(
                      backgroundColor: Colors.black45,
                      child: Icon(
                        contractor.isSaved
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        color: contractor.isSaved
                            ? AppColors.primary
                            : Colors.white,
                        size: 20,
                      ),
                    ),
                    onPressed: () async {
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
                            content: Text(
                              'Could not update saved contractor right now.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        contractor.coverAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: AppColors.navy,
                          child: const Icon(Icons.business,
                              size: 64, color: Colors.white30),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.3),
                              Colors.black.withValues(alpha: 0.7),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Profile Content Body
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Card: Logo, Company Name, CIDA Grade & Rating
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              contractor.logoAsset,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                width: 60,
                                height: 60,
                                color: AppColors.primaryLight,
                                child: const Icon(Icons.business,
                                    color: AppColors.primary),
                              ),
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
                                        contractor.companyName,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    ),
                                    if (contractor.isVerified) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.verified,
                                          size: 18, color: AppColors.primary),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${contractor.district}, ${contractor.province}',
                                  style: const TextStyle(
                                    fontSize: AppTypography.fontSizeSecondaryBody,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Metric Stats Row (CIDA Grade, Years, Completed Builds, Star Rating)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildStatItem('GRADE', contractor.cidaGrade),
                            ),
                            _buildDivider(),
                            Expanded(
                              child: _buildStatItem(
                                  'EXPERIENCE', '${contractor.yearsInBusiness} Yrs'),
                            ),
                            _buildDivider(),
                            Expanded(
                              child: _buildStatItem(
                                  'PROJECTS', '${contractor.completedProjectsCount}'),
                            ),
                            _buildDivider(),
                            Expanded(
                              child: _buildStatItem('RATING',
                                  '${contractor.rating.toStringAsFixed(1)} ★'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // About Company & Specializations
                      const Text(
                        'About Company',
                        style: TextStyle(
                          fontSize: AppTokens.fontSizeSectionHeading,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        contractor.bio,
                        style: const TextStyle(
                          fontSize: AppTypography.fontSizeSecondaryBody,
                          color: AppColors.textPrimary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Specialization Chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: contractor.specializations.map((spec) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              spec,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),

                      // Completed Portfolio Showcase
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Completed Portfolio',
                              style: TextStyle(
                                fontSize: AppTokens.fontSizeSectionHeading,
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          Text(
                            '${contractor.portfolio.length} Projects',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Horizontal Portfolio List
                      SizedBox(
                        height: 230,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: contractor.portfolio.length,
                          itemBuilder: (ctx, index) {
                            final project = contractor.portfolio[index];
                            return _buildPortfolioCard(context, project);
                          },
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Verified Client Reviews
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Verified Client Reviews',
                              style: TextStyle(
                                fontSize: AppTokens.fontSizeSectionHeading,
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star,
                                  color: AppTokens.amber, size: 18),
                              const SizedBox(width: 4),
                              Text(
                                '${contractor.rating.toStringAsFixed(1)} (${contractor.reviewCount})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Reviews List
                      Column(
                        children: contractor.reviews.map((rev) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        rev.reviewerName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      rev.reviewDate,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  rev.projectTitle,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  rev.reviewText,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 80), // Padding for sticky bottom bar
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Sticky Bottom CTA Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                OutlinedButton(
                  onPressed: () {
                    ref
                        .read(contractorDetailProvider(contractor.id).notifier)
                        .toggleSave();
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(50, 50),
                    padding: const EdgeInsets.all(14),
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Icon(
                    contractor.isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color:
                        contractor.isSaved ? AppColors.primary : AppColors.navy,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _handleRequestDirectQuotation(
                        context, ref, contractor),
                    icon: const Icon(Icons.request_quote_outlined,
                        color: Colors.white),
                    label: const Text(
                      'Request Direct Quotation',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: AppTypography.fontSizeButton,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPortfolioCard(BuildContext context, ContractorProject project) {
    return Container(
      width: 220,
      margin: const EdgeInsets.only(right: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: InkWell(
        onTap: () {
          PhotoViewerModal.show(
            context,
            imageAsset: project.photoAsset,
            title: project.title,
            subtitle: '${project.location} • ${project.completionYear}',
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
              child: Image.asset(
                project.photoAsset,
                height: 120,
                width: 220,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 120,
                  width: 220,
                  color: AppColors.surface,
                  child: const Icon(Icons.photo_outlined,
                      color: AppColors.textMuted),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.navy,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    project.location,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  if (project.costMinorUnits != null)
                    Text(
                      Formatters.formatLkr(project.costMinorUnits!),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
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

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.navy,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 24,
      color: AppColors.cardBorder,
    );
  }
}
