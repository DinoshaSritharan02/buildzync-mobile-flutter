import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/safe_asset_image.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../contractors/domain/models/contractor.dart' as api_contractor;
import '../../contractors/presentation/providers/contractor_providers.dart';
import '../domain/models/contractor.dart';

/// OWN-SCR-005: Public & Authenticated Contractor Discovery Directory
/// Pixel-perfect alignment with BuildZync Project Owner Prototype:
/// - Directory header with verified contractor count pill
/// - Instant search by name, district, or building specialty
/// - Category filter chips with animated active indicator
/// - Rich contractor cards with CIDA grade, on-time rate, and portfolio preview
class ContractorDirectoryScreen extends ConsumerStatefulWidget {
  const ContractorDirectoryScreen({super.key});

  @override
  ConsumerState<ContractorDirectoryScreen> createState() =>
      _ContractorDirectoryScreenState();
}

class _ContractorDirectoryScreenState
    extends ConsumerState<ContractorDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';
  String _searchQuery = '';

  final List<String> _categories = const [
    'All',
    'Residential',
    'Eco Villas',
    'Renovations',
    'Commercial',
    'Steel Framing',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Contractor _mapApiContractor(api_contractor.Contractor c) {
    return Contractor(
      id: c.id,
      name: c.companyName,
      location: c.district,
      services: c.specializations,
      verificationBadge: c.isVerified ? 'CIDA Verified' : 'Pending',
      thumbnail: c.coverAsset,
      portfolioPhotos: c.portfolio.map((p) => p.photoAsset).toList(),
      rating: c.rating,
      reviewCount: c.reviewCount,
      experienceYears: '${c.yearsInBusiness} yrs',
      bio: c.bio,
      isSaved: c.isSaved,
      cidaGrade: c.cidaGrade,
      previousProjects: c.portfolio
          .map((p) => ContractorProject(
                title: p.title,
                category: c.specializations.isNotEmpty ? c.specializations.first : 'Residential',
                year: '${p.completionYear}',
                size: p.location,
                image: p.photoAsset,
                description: p.description,
              ))
          .toList(),
      verifiedReviews: c.reviews
          .map((r) => ContractorReview(
                author: r.reviewerName,
                project: r.projectTitle,
                rating: r.rating,
                date: r.reviewDate,
                comment: r.reviewText,
              ))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isGuest = authState.isGuest;
    final listAsync = ref.watch(contractorListProvider);
    final apiContractors = listAsync.value ?? const <api_contractor.Contractor>[];
    final allContractors = apiContractors.map(_mapApiContractor).toList();

    final filtered = allContractors.where((c) {
      if (_selectedFilter != 'All' && !c.services.contains(_selectedFilter)) {
        return false;
      }
      if (_searchQuery.isNotEmpty &&
          !c.name.toLowerCase().contains(_searchQuery.toLowerCase()) &&
          !c.location.toLowerCase().contains(_searchQuery.toLowerCase()) &&
          !c.services.any((s) => s.toLowerCase().contains(_searchQuery.toLowerCase()))) {
        return false;
      }
      return true;
    }).toList();

    final displayedContractors = filtered;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        blueprintOpacity: 0.06,
        child: Column(
          children: [
            // Top Search & Category Filter Header
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: AppColors.cardBorder, width: 1),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'PROJECT OWNER · DIRECTORY',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            letterSpacing: 0.8,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${displayedContractors.length} Verified Firms',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Explore Contractors',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                      letterSpacing: -0.3,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Search Field
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.navy,
                        fontFamily: 'Inter',
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search by contractor, location or specialty...',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          fontFamily: 'Inter',
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.cancel,
                                  color: AppColors.textMuted,
                                  size: 18,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((category) {
                        final isSelected = _selectedFilter == category;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedFilter = category),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : Colors.transparent,
                                ),
                                boxShadow: isSelected
                                    ? const [
                                        BoxShadow(
                                          color: Color(0x30FF7A00),
                                          blurRadius: 6,
                                          offset: Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Text(
                                category,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 12.5,
                                  fontFamily: 'Inter',
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),

            // Contractors List
            Expanded(
              child: displayedContractors.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'No matching contractors found',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navy,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Try clearing your search query or selecting "All" categories.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                fontFamily: 'Inter',
                              ),
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _selectedFilter = 'All';
                                });
                              },
                              child: const Text('Reset All Filters'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      itemCount: displayedContractors.length,
                      itemBuilder: (context, index) {
                        final contractor = displayedContractors[index];
                        return _buildContractorCard(contractor, isGuest);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContractorCard(
    Contractor contractor,
    bool isGuest,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header with Thumbnail & Credentials
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SafeAssetImage(
                    assetPath: contractor.thumbnail,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    fallbackIcon: Icons.business_rounded,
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
                              contractor.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFBFDBFE)),
                        ),
                        child: Text(
                          contractor.cidaGrade,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1D4ED8),
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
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
                              contractor.location,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                fontFamily: 'Inter',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Rating, Handover Rate & Badge Stats Ribbon
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFF8FAFC),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, size: 16, color: Color(0xFFEAB308)),
                const SizedBox(width: 4),
                Text(
                  contractor.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                    fontFamily: 'Inter',
                  ),
                ),
                Text(
                  ' (${contractor.reviewCount})',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(width: 14),
                const Icon(
                  Icons.verified_outlined,
                  size: 14,
                  color: Color(0xFF10B981),
                ),
                const SizedBox(width: 4),
                Text(
                  contractor.onTimeRate,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF065F46),
                    fontFamily: 'Inter',
                  ),
                ),
                const Spacer(),
                Text(
                  contractor.experienceYears,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),

          // Portfolio Preview Photo Row (Phase 1 Imagery)
          if (contractor.portfolioPhotos.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: SizedBox(
                height: 60,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: contractor.portfolioPhotos.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SafeAssetImage(
                        assetPath: contractor.portfolioPhotos[i],
                        width: 85,
                        height: 60,
                        fit: BoxFit.cover,
                        fallbackIcon: Icons.image_outlined,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          // Action Buttons: View Profile & Direct Inquiry
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      context.push('/contractor/${contractor.id}');
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.cardBorder, width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    child: const Text(
                      'View Profile',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (isGuest) {
                        context.push(RoutePaths.auth);
                      } else {
                        // Start direct project intake pre-linked to contractor
                        context.push(
                          RoutePaths.projectIntakeBasic
                              .replaceFirst(':projectId', 'direct_${contractor.id}'),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    child: const Text(
                      'Direct Inquiry',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
