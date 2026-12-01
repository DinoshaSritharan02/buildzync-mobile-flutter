import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/routes/route_paths.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
import '../../../../shared/widgets/bz_card.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/models/contractor.dart';
import '../providers/contractor_providers.dart';

/// Contractor Directory Screen (OWN-SCR-006).
/// Supports searching, filtering by specialty/saved, and bookmarking
/// CIDA-registered contractors.
class ContractorDirectoryScreen extends ConsumerStatefulWidget {
  const ContractorDirectoryScreen({super.key});

  @override
  ConsumerState<ContractorDirectoryScreen> createState() =>
      _ContractorDirectoryScreenState();
}

class _ContractorDirectoryScreenState
    extends ConsumerState<ContractorDirectoryScreen> {
  late final TextEditingController _searchController;

  final List<String> _categories = const [
    'All',
    'Residential',
    'Eco Villas',
    'Commercial',
    'Renovations',
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _promptSignInToSave(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Sign in as a Project Owner to save contractors.'),
          action: SnackBarAction(
            label: 'Sign In',
            textColor: AppColors.primary,
            onPressed: () => context.push(RoutePaths.auth),
          ),
        ),
      );
  }

  Future<void> _handleBookmarkTap(
    BuildContext context,
    String contractorId,
    bool isGuest,
  ) async {
    if (isGuest) {
      _promptSignInToSave(context);
      return;
    }
    final ok = await ref
        .read(contractorListProvider.notifier)
        .toggleSave(contractorId);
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
    final contractorsAsync = ref.watch(contractorListProvider);
    final filterState = ref.watch(contractorFilterProvider);
    final isGuest = ref.watch(authNotifierProvider).isGuest;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(contractorListProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.space16,
              AppTokens.space12,
              AppTokens.space16,
              104,
            ),
            children: [
              // Clean Page Title Row (hosted inside GlobalShellScaffold)
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Find Verified Contractors',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Browse CIDA-registered construction firms',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: AppTypography.fontSizeCaption,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      filterState.savedOnly
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      color: filterState.savedOnly
                          ? AppColors.primary
                          : AppColors.navy,
                    ),
                    tooltip: 'Saved Contractors Only',
                    onPressed: () {
                      if (isGuest && !filterState.savedOnly) {
                        _promptSignInToSave(context);
                        return;
                      }
                      ref
                          .read(contractorFilterProvider.notifier)
                          .toggleSavedOnly();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Search Input Field
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search company, district or CIDA grade...',
                prefixIcon: const Icon(Icons.search, color: AppColors.navy),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref
                              .read(contractorFilterProvider.notifier)
                              .setSearchQuery('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
              ),
              onChanged: (val) {
                ref.read(contractorFilterProvider.notifier).setSearchQuery(val);
              },
            ),
            const SizedBox(height: 12),

            // Filter Chips Row
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // Saved Only Chip
                  FilterChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bookmark,
                          size: 14,
                          color: filterState.savedOnly
                              ? Colors.white
                              : AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        const Text('Saved Only'),
                      ],
                    ),
                      selected: filterState.savedOnly,
                      onSelected: (_) {
                        if (isGuest && !filterState.savedOnly) {
                          _promptSignInToSave(context);
                          return;
                        }
                        ref
                            .read(contractorFilterProvider.notifier)
                            .toggleSavedOnly();
                      },
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: filterState.savedOnly
                          ? Colors.white
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: filterState.savedOnly
                            ? AppColors.primary
                            : AppColors.cardBorder,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Category Chips
                  ..._categories.map((cat) {
                    final isSelected = filterState.specialization == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cat),
                        selected: isSelected,
                        onSelected: (_) {
                          ref
                              .read(contractorFilterProvider.notifier)
                              .setSpecialization(cat);
                        },
                        selectedColor: AppColors.navy,
                        labelStyle: TextStyle(
                          color:
                              isSelected ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.navy
                                : AppColors.cardBorder,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Contractors List / Async States
            contractorsAsync.when(
              data: (contractors) {
                if (contractors.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(32),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.search_off_outlined,
                          size: 48,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No Contractors Found',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppTypography.fontSizeCardTitle,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Try adjusting your search query or reset active filters.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: AppTypography.fontSizeCaption,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            _searchController.clear();
                            ref
                                .read(contractorFilterProvider.notifier)
                                .resetFilters();
                          },
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Reset All Filters'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: contractors.map((contractor) {
                    return _buildContractorCard(context, contractor, isGuest);
                  }).toList(),
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
              ),
              error: (err, _) {
                final isEndpointUnavailable = err is NotFoundException;
                final message = err is BuildZyncException
                    ? err.message
                    : 'Unable to reach the contractor directory service.';
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: isEndpointUnavailable
                        ? Colors.white
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isEndpointUnavailable
                          ? AppColors.cardBorder
                          : Colors.red.shade200,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        isEndpointUnavailable
                            ? Icons.engineering_outlined
                            : Icons.error_outline,
                        color: isEndpointUnavailable
                            ? AppColors.navy
                            : AppColors.error,
                        size: 40,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isEndpointUnavailable
                            ? 'Contractor Directory Pending Activation'
                            : 'Could Not Load Contractors',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: AppTypography.fontSizeCardTitle,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isEndpointUnavailable
                            ? 'The public contractor directory API endpoint is not yet active on this backend server.'
                            : message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: AppTypography.fontSizeCaption,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () =>
                            ref.read(contractorListProvider.notifier).refresh(),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Retry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.navy,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildContractorCard(
    BuildContext context,
    Contractor contractor,
    bool isGuest,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: BzCard(
        onTap: () {
          context.push(
            RoutePaths.contractorProfile
                .replaceFirst(':contractorId', contractor.id),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Logo, Title, Verification & Bookmark Button
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SafeAssetImage(
                    assetPath: contractor.logoAsset,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    fallbackIcon: Icons.business,
                  ),
                ),
                const SizedBox(width: 12),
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
                                fontSize: AppTokens.fontSizeCardTitle,
                                fontWeight: FontWeight.bold,
                                color: AppTokens.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (contractor.isVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        contractor.yearsInBusiness > 0
                            ? '${contractor.district} • ${contractor.yearsInBusiness} Years Exp'
                            : '${contractor.district} • Experience not listed',
                        style: const TextStyle(
                          fontSize: AppTokens.fontSizeCaption,
                          color: AppTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    contractor.isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: contractor.isSaved
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                  tooltip:
                      contractor.isSaved ? 'Remove Bookmark' : 'Save Contractor',
                  onPressed: () =>
                      _handleBookmarkTap(context, contractor.id, isGuest),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Bio preview
            if (contractor.bio.isNotEmpty) ...[
              Text(
                contractor.bio,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: AppTokens.fontSizeCaption,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Badges Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildBadge(contractor.cidaGrade, AppTokens.navyPrimary),
                      _buildBadge(
                        '${contractor.completedProjectsCount} Projects',
                        AppTokens.textSecondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (contractor.reviewCount > 0) ...[
                      const Icon(Icons.star, size: 16, color: AppTokens.amber),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      contractor.reviewCount > 0
                          ? contractor.rating.toStringAsFixed(1)
                          : 'New',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppTokens.fontSizeSecondaryBody,
                      ),
                    ),
                    if (contractor.reviewCount > 0)
                      Text(
                        ' (${contractor.reviewCount})',
                        style: const TextStyle(
                          fontSize: AppTokens.fontSizeCaption,
                          color: AppTokens.textMuted,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: AppTokens.fontSizeBadge,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
