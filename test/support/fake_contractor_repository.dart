import 'package:buildzync_mobile_flutter/features/contractors/domain/models/contractor.dart';
import 'package:buildzync_mobile_flutter/features/contractors/data/repositories/i_contractor_repository.dart';

/// Seeded in-memory fake repository for Contractor Discovery in development mode.
class FakeContractorRepository implements IContractorRepository {
  final Set<String> _savedContractorIds = {'contractor_primebuild_01'};

  late final List<Contractor> _contractors;

  FakeContractorRepository() {
    _contractors = [
      Contractor(
        id: 'contractor_primebuild_01',
        companyName: 'PrimeBuild Construction Ltd',
        logoAsset: 'assets/images/phase1/contractor_logo.png',
        coverAsset: 'assets/images/phase1/contractor_cover.png',
        cidaGrade: 'CIDA C1',
        isVerified: true,
        yearsInBusiness: 14,
        district: 'Colombo',
        province: 'Western Province',
        completedProjectsCount: 48,
        rating: 4.9,
        reviewCount: 38,
        specializations: const ['Residential', 'Eco Villas', 'Commercial'],
        bio:
            'Premier CIDA C1 contractor specializing in luxury residential multi-storey villas, sustainable eco-friendly structures, and high-spec structural concrete engineering across the Western & Southern provinces.',
        isSaved: true,
        portfolio: const [
          ContractorProject(
            id: 'proj_pb_01',
            title: 'Modern Two-Storey Residence',
            location: 'Colombo 07, Cinnamon Gardens',
            completionYear: 2024,
            sizeSqFt: 3800,
            costMinorUnits: 3850000000, // LKR 38.5M
            photoAsset: 'assets/images/phase1/portfolio_1.png',
            description:
                'Full turnkey architectural residential build featuring post-tensioned slabs, solar integration, and high-end mahogany wood finishings.',
          ),
          ContractorProject(
            id: 'proj_pb_02',
            title: 'Minimalist Contemporary Bungalow',
            location: 'Pelawatte, Battaramulla',
            completionYear: 2023,
            sizeSqFt: 2900,
            costMinorUnits: 2900000000, // LKR 29.0M
            photoAsset: 'assets/images/phase1/portfolio_2.png',
            description:
                'Eco-friendly luxury villa with rainwater harvesting system, cantilevered balconies, and polished terrazzo flooring.',
          ),
          ContractorProject(
            id: 'proj_pb_03',
            title: 'Havelock Luxury Penthouse',
            location: 'Havelock City, Colombo 05',
            completionYear: 2023,
            sizeSqFt: 4200,
            costMinorUnits: 4600000000, // LKR 46.0M
            photoAsset: 'assets/images/phase1/portfolio_3.png',
            description:
                'Interior structural retrofit, acoustics management, and imported Italian marble finishes.',
          ),
        ],
        reviews: const [
          ContractorReview(
            id: 'rev_pb_01',
            reviewerName: 'Dr. Rohan Samarasinghe',
            projectTitle: 'Modern Two-Storey Residence (Colombo 07)',
            rating: 5.0,
            reviewDate: 'Oct 2025',
            reviewText:
                'PrimeBuild delivered our Colombo 07 home strictly on schedule. Their structural engineering accuracy, transparent milestone claims, and BuildZync daily updates gave us complete peace of mind.',
          ),
          ContractorReview(
            id: 'rev_pb_02',
            reviewerName: 'Kumari Wickramasinghe',
            projectTitle: 'Minimalist Contemporary Bungalow',
            rating: 4.8,
            reviewDate: 'Jun 2025',
            reviewText:
                'Extremely professional project management team. Excellent workmanship on roof waterproofing and electrical conduits.',
          ),
        ],
      ),
      Contractor(
        id: 'contractor_lankaheritage_02',
        companyName: 'Lanka Heritage Builders',
        logoAsset: 'assets/images/phase1/contractor_logo.png',
        coverAsset: 'assets/images/phase1/contractor_cover.png',
        cidaGrade: 'CIDA C2',
        isVerified: true,
        yearsInBusiness: 11,
        district: 'Kandy',
        province: 'Central Province',
        completedProjectsCount: 32,
        rating: 4.8,
        reviewCount: 24,
        specializations: const ['Residential', 'Renovations', 'Eco Villas'],
        bio:
            'Dedicated Central Province builders with deep expertise in sloping terrain foundation engineering, heritage timber restoration, and modern hill-country vacation villas.',
        isSaved: false,
        portfolio: const [
          ContractorProject(
            id: 'proj_lh_01',
            title: 'Kandy Hill-Country Retreat',
            location: 'Peradeniya, Kandy',
            completionYear: 2024,
            sizeSqFt: 3100,
            costMinorUnits: 2750000000,
            photoAsset: 'assets/images/phase1/portfolio_2.png',
            description:
                'Multi-tier reinforced hillside retaining wall with exposed timber trusses and double-glazed climate control windows.',
          ),
          ContractorProject(
            id: 'proj_lh_02',
            title: 'Traditional Courtyard House',
            location: 'Anniewatte, Kandy',
            completionYear: 2023,
            sizeSqFt: 2500,
            costMinorUnits: 2100000000,
            photoAsset: 'assets/images/phase1/portfolio_1.png',
            description:
                'Authentic meda-midula central courtyard residence with modern structural safety and concealed wiring.',
          ),
        ],
        reviews: const [
          ContractorReview(
            id: 'rev_lh_01',
            reviewerName: 'Asela Bandara',
            projectTitle: 'Kandy Hill-Country Retreat',
            rating: 5.0,
            reviewDate: 'Sep 2025',
            reviewText:
                'Their geotechnical site survey and foundation work on our steep Kandy land was extraordinary. Highly recommended for hill country projects.',
          ),
        ],
      ),
      Contractor(
        id: 'contractor_southern_03',
        companyName: 'Southern Coastal Engineering',
        logoAsset: 'assets/images/phase1/contractor_logo.png',
        coverAsset: 'assets/images/phase1/contractor_cover.png',
        cidaGrade: 'CIDA C2',
        isVerified: true,
        yearsInBusiness: 9,
        district: 'Galle',
        province: 'Southern Province',
        completedProjectsCount: 26,
        rating: 4.7,
        reviewCount: 19,
        specializations: const ['Residential', 'Eco Villas', 'Commercial'],
        bio:
            'Specialists in coastal saline-resistant structural concrete, tropical modern beachfront villas, and resort development across Galle, Matara, and Bentota.',
        isSaved: false,
        portfolio: const [
          ContractorProject(
            id: 'proj_sc_01',
            title: 'Ahangama Coastal Villa',
            location: 'Ahangama, Galle',
            completionYear: 2024,
            sizeSqFt: 3400,
            costMinorUnits: 3200000000,
            photoAsset: 'assets/images/phase1/portfolio_3.png',
            description:
                'Sulfate-resisting cement structure, treated teak sun decks, and infinity pool integration.',
          ),
        ],
        reviews: const [
          ContractorReview(
            id: 'rev_sc_01',
            reviewerName: 'Liam O’Connor',
            projectTitle: 'Ahangama Coastal Villa',
            rating: 4.8,
            reviewDate: 'Nov 2025',
            reviewText:
                'Flawless execution of our beach villa. Marine-grade materials and exceptional quality control throughout.',
          ),
        ],
      ),
      Contractor(
        id: 'contractor_apex_04',
        companyName: 'Apex Urban Contractors',
        logoAsset: 'assets/images/phase1/contractor_logo.png',
        coverAsset: 'assets/images/phase1/contractor_cover.png',
        cidaGrade: 'CIDA C3',
        isVerified: true,
        yearsInBusiness: 7,
        district: 'Gampaha',
        province: 'Western Province',
        completedProjectsCount: 18,
        rating: 4.6,
        reviewCount: 14,
        specializations: const ['Residential', 'Renovations'],
        bio:
            'Value-engineered suburban residential homes and modern extensions in Gampaha, Negombo, and Kelaniya with transparent BOQs and prompt delivery.',
        isSaved: false,
        portfolio: const [
          ContractorProject(
            id: 'proj_ap_01',
            title: 'Kadawatha Modern Residence',
            location: 'Kadawatha, Gampaha',
            completionYear: 2023,
            sizeSqFt: 2200,
            costMinorUnits: 1750000000,
            photoAsset: 'assets/images/phase1/portfolio_1.png',
            description:
                'Two-storey compact suburban home with optimized natural ventilation and solar-ready roof design.',
          ),
        ],
        reviews: const [
          ContractorReview(
            id: 'rev_ap_01',
            reviewerName: 'Dinesh Perera',
            projectTitle: 'Kadawatha Modern Residence',
            rating: 4.7,
            reviewDate: 'Jul 2025',
            reviewText:
                'Very reasonable pricing, accurate estimation with no hidden costs, and honest builders.',
          ),
        ],
      ),
      Contractor(
        id: 'contractor_highlands_05',
        companyName: 'Central Highlands Structurals',
        logoAsset: 'assets/images/phase1/contractor_logo.png',
        coverAsset: 'assets/images/phase1/contractor_cover.png',
        cidaGrade: 'CIDA C2',
        isVerified: true,
        yearsInBusiness: 12,
        district: 'Nuwara Eliya',
        province: 'Central Province',
        completedProjectsCount: 29,
        rating: 4.8,
        reviewCount: 22,
        specializations: const ['Residential', 'Eco Villas'],
        bio:
            'Engineered cold-climate construction, high-tensile steel roofing, and moisture barrier insulation for Nuwara Eliya and Hatton mountain homes.',
        isSaved: false,
        portfolio: const [
          ContractorProject(
            id: 'proj_ch_01',
            title: 'Gregory Lake Estate',
            location: 'Lake Round, Nuwara Eliya',
            completionYear: 2024,
            sizeSqFt: 3600,
            costMinorUnits: 3400000000,
            photoAsset: 'assets/images/phase1/portfolio_2.png',
            description:
                'Colonial-inspired brick cottage with modern double-glazed insulation and hydronic heating provisions.',
          ),
        ],
        reviews: const [
          ContractorReview(
            id: 'rev_ch_01',
            reviewerName: 'Mahesh Gunawardena',
            projectTitle: 'Gregory Lake Estate',
            rating: 5.0,
            reviewDate: 'Aug 2025',
            reviewText:
                'Superb attention to damp-proofing and cold-weather thermal insulation.',
          ),
        ],
      ),
    ];
  }

  @override
  Future<List<Contractor>> getContractors({
    String? searchQuery,
    String? district,
    String? specialization,
    bool savedOnly = false,
  }) async {
    return _contractors.where((c) {
      final isSaved = _savedContractorIds.contains(c.id);
      if (savedOnly && !isSaved) return false;

      if (district != null &&
          district.isNotEmpty &&
          district.toLowerCase() != 'all') {
        if (!c.district.toLowerCase().contains(district.toLowerCase())) {
          return false;
        }
      }

      if (specialization != null &&
          specialization.isNotEmpty &&
          specialization.toLowerCase() != 'all') {
        final matchesSpec = c.specializations.any(
          (s) => s.toLowerCase() == specialization.toLowerCase(),
        );
        if (!matchesSpec) return false;
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        final matchesName = c.companyName.toLowerCase().contains(q);
        final matchesDistrict = c.district.toLowerCase().contains(q);
        final matchesCida = c.cidaGrade.toLowerCase().contains(q);
        final matchesSpec = c.specializations.any((s) => s.toLowerCase().contains(q));
        if (!matchesName && !matchesDistrict && !matchesCida && !matchesSpec) {
          return false;
        }
      }

      return true;
    }).map((c) {
      return c.copyWith(isSaved: _savedContractorIds.contains(c.id));
    }).toList();
  }

  Contractor? getContractorByIdSync(String id) {
    final index = _contractors.indexWhere((c) => c.id == id);
    if (index == -1) return null;
    return _contractors[index].copyWith(
      isSaved: _savedContractorIds.contains(id),
    );
  }

  @override
  Future<Contractor?> getContractorById(String id) async {
    return getContractorByIdSync(id);
  }

  @override
  Future<bool> toggleSaveContractor(String id) async {
    await Future.delayed(const Duration(milliseconds: 30));
    if (_savedContractorIds.contains(id)) {
      _savedContractorIds.remove(id);
      return false; // Now unsaved
    } else {
      _savedContractorIds.add(id);
      return true; // Now saved
    }
  }

  @override
  Future<Set<String>> getSavedContractorIds() async {
    return Set<String>.from(_savedContractorIds);
  }
}
