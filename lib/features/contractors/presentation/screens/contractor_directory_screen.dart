import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/models/contractor.dart';
import '../providers/contractor_providers.dart';
import '../widgets/ai_matchmaker_banner.dart';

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
  bool _matchEnabled = false;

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
              // Directory heading from the approved mobile prototype.
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    color: AppColors.primaryLight,
                    child: const Text(
                      'PROJECT OWNER · DIRECTORY',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${contractorsAsync.value?.length ?? 0} Verified Firms',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Explore Contractors',
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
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
                  hintText: 'Search by contractor, location or specialty...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.primary,
                  ),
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
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                ),
                onChanged: (val) {
                  ref
                      .read(contractorFilterProvider.notifier)
                      .setSearchQuery(val);
                },
              ),
              const SizedBox(height: 12),

              // Filter Chips Row
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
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
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          backgroundColor: const Color(0xFFF1F3F5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primary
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

              Container(
                margin: const EdgeInsets.only(bottom: 13),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F5F7),
                  border: Border.all(color: AppColors.cardBorder),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 17,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Smart Contractor Match',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Rank firms by CIDA fit, location & on-time record',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: _matchEnabled,
                      onChanged: (value) =>
                          setState(() => _matchEnabled = value),
                    ),
                  ],
                ),
              ),
              if (_matchEnabled) const AiMatchmakerBanner(),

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
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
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
                          onPressed: () => ref
                              .read(contractorListProvider.notifier)
                              .refresh(),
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
    void openProfile() => context.push(
      RoutePaths.contractorProfile.replaceFirst(':contractorId', contractor.id),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: openProfile,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SafeAssetImage(
                      assetPath: contractor.coverAsset.isNotEmpty
                          ? contractor.coverAsset
                          : contractor.logoAsset,
                      width: 78,
                      height: 91,
                      fit: BoxFit.cover,
                      fallbackIcon: Icons.business,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                contractor.companyName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                contractor.isSaved
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              tooltip: contractor.isSaved
                                  ? 'Remove bookmark'
                                  : 'Save contractor',
                              onPressed: () => _handleBookmarkTap(
                                context,
                                contractor.id,
                                isGuest,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${contractor.district} & ${contractor.province}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              size: 12,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              contractor.reviewCount > 0
                                  ? '${contractor.rating.toStringAsFixed(1)} (${contractor.reviewCount} reviews)'
                                  : 'New contractor',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          contractor.specializations.join(' ? '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 13),
              Row(
                children: [
                  if (contractor.isVerified) ...[
                    const Icon(
                      Icons.verified,
                      size: 13,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 3),
                    const Text(
                      'Verified Scope',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ] else
                    const Text(
                      'Declared Details',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  const Spacer(),
                  const Text(
                    'View Profile',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 15,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
