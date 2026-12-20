import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_paths.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/realtime_sync_service.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/theme/app_tokens.dart';
import '../../../../shared/theme/app_typography.dart';
import '../../../../shared/widgets/safe_asset_image.dart';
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
    extends ConsumerState<ContractorDirectoryScreen>
    with WidgetsBindingObserver {
  late final TextEditingController _searchController;
  StreamSubscription<RealtimeSyncEvent>? _sseSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchController = TextEditingController();
    final realtime = ref.read(realtimeSyncServiceProvider);
    _sseSub = realtime.events.listen((evt) {
      if (!mounted) return;
      if (evt.topic == 'contractors' || evt.topic == 'verification') {
        ref.read(contractorListProvider.notifier).refresh(silent: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(contractorListProvider.notifier).refresh(silent: true);
    }
  }

  @override
  void dispose() {
    _sseSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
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
    final directoryMeta = ref.watch(contractorDirectoryMetaProvider);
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
              const Text(
                'Explore Contractors',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontFamilyFallback: AppTypography.fontFamilyFallback,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: AppTokens.navyDark,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 14),

              // Search Input Field
              TextField(
                controller: _searchController,
                style: const TextStyle(fontSize: 14.5, color: AppColors.navy),
                decoration: InputDecoration(
                  hintText: 'Search by contractor, location or specialty...',
                  hintStyle: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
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
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                onChanged: (val) {
                  ref
                      .read(contractorFilterProvider.notifier)
                      .setSearchQuery(val);
                },
              ),
              const SizedBox(height: 12),

              // Dynamic Filter Chips Row:
              // - Always shows 'All'
              // - Shows 'Saved' only when signed in AND >= 1 contractor is saved
              // - Shows only specialization categories that have >= 1 contractor
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected:
                            !filterState.savedOnly &&
                            filterState.specialization == 'All',
                        showCheckmark: false,
                        onSelected: (_) {
                          ref
                              .read(contractorFilterProvider.notifier)
                              .selectAll();
                        },
                        selectedColor: AppColors.primary,
                        backgroundColor: const Color(0xFFF1F5F9),
                        labelPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 1,
                        ),
                        labelStyle: TextStyle(
                          color:
                              (!filterState.savedOnly &&
                                  filterState.specialization == 'All')
                              ? Colors.white
                              : AppColors.navy,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                          side: BorderSide(
                            color:
                                (!filterState.savedOnly &&
                                    filterState.specialization == 'All')
                                ? AppColors.primary
                                : Colors.transparent,
                          ),
                        ),
                      ),
                    ),
                    if (!isGuest && directoryMeta.hasSavedContractors)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          avatar: Icon(
                            Icons.bookmark_rounded,
                            size: 16,
                            color: filterState.savedOnly
                                ? Colors.white
                                : AppColors.primary,
                          ),
                          label: Text('Saved (${directoryMeta.savedCount})'),
                          selected: filterState.savedOnly,
                          showCheckmark: false,
                          onSelected: (_) {
                            ref
                                .read(contractorFilterProvider.notifier)
                                .toggleSavedOnly();
                          },
                          selectedColor: AppColors.primary,
                          backgroundColor: const Color(0xFFF1F5F9),
                          labelPadding: const EdgeInsets.only(
                            left: 2,
                            right: 8,
                            top: 1,
                            bottom: 1,
                          ),
                          labelStyle: TextStyle(
                            color: filterState.savedOnly
                                ? Colors.white
                                : AppColors.navy,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                            side: BorderSide(
                              color: filterState.savedOnly
                                  ? AppColors.primary
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                      ),
                    ...directoryMeta.availableCategories.map((cat) {
                      final isSelected = filterState.specialization == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          showCheckmark: false,
                          onSelected: (_) {
                            ref
                                .read(contractorFilterProvider.notifier)
                                .setSpecialization(cat);
                          },
                          selectedColor: AppColors.primary,
                          backgroundColor: const Color(0xFFF1F5F9),
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 1,
                          ),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.navy,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.transparent,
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
                          ? AppTokens.surfaceWhite
                          : AppTokens.dangerRedLight,
                      borderRadius: BorderRadius.circular(AppTokens.cardRadius),
                      border: Border.all(
                        color: isEndpointUnavailable
                            ? AppTokens.borderLight
                            : AppTokens.dangerRed.withValues(alpha: 0.35),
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
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: openProfile,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 96,
                        height: 104,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SafeAssetImage(
                              assetPath: contractor.coverAsset.isNotEmpty
                                  ? contractor.coverAsset
                                  : contractor.logoAsset,
                              width: 96,
                              height: 104,
                              fit: BoxFit.cover,
                              fallbackIcon: Icons.business,
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.82),
                                    ],
                                  ),
                                ),
                                child: Text(
                                  contractor.trustBadgeShortTag,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  contractor.companyName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  contractor.isSaved
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_border_rounded,
                                  size: 22,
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
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  '${contractor.district}, ${contractor.province}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 16,
                                color: Color(0xFFF59E0B),
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    children: contractor.reviewCount > 0
                                        ? [
                                            TextSpan(
                                              text: contractor.rating
                                                  .toStringAsFixed(1),
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.navy,
                                              ),
                                            ),
                                            TextSpan(
                                              text:
                                                  ' (${contractor.reviewCount} reviews)',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ]
                                        : const [
                                            TextSpan(
                                              text: 'New contractor',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            contractor.specializations.join(' • '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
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
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      if (contractor.isVerified) ...[
                        Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: contractor.effectiveTrustTier == 'CidaVerified'
                              ? const Color(0xFFD97706)
                              : contractor.effectiveTrustTier == 'BusinessVerified'
                                  ? const Color(0xFF0F766E)
                                  : const Color(0xFF2563EB),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            contractor.trustBadgeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: contractor.effectiveTrustTier == 'CidaVerified'
                                  ? const Color(0xFF1E3A8A)
                                  : contractor.effectiveTrustTier == 'BusinessVerified'
                                      ? const Color(0xFF0F766E)
                                      : const Color(0xFF1E40AF),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ] else
                        const Expanded(
                          child: Text(
                            'Profile Submitted',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      const Text(
                        'View Profile',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppColors.primary,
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
