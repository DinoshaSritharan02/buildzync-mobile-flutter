import 'package:buildzync_mobile_flutter/features/discovery/domain/models/contractor.dart';

abstract final class ContractorFixtures {
  static List<Contractor> get all => [
        Contractor(
          id: 'c1_harborline',
          name: 'Harborline Builders',
          location: 'Colombo & Suburbs',
          services: const ['Residential', 'Renovations', 'Commercial'],
          verificationBadge: 'Verified Scope',
          thumbnail: 'assets/images/phase1/hero_villa.png',
          portfolioPhotos: const [
            'assets/images/phase1/hero_villa.png',
            'assets/images/phase1/portfolio_1.png',
            'assets/images/phase1/portfolio_2.png',
            'assets/images/site_survey.jpg',
          ],
          rating: 4.8,
          reviewCount: 32,
          experienceYears: '14 years',
          bio:
              'Premier residential builder specializing in modern concrete structures and high-end architectural finishes across Western Province.',
          isSaved: true,
          cidaGrade: 'CIDA SP-1 (National High-Rise)',
          businessRegNo: 'PV-00284910',
          onTimeRate: '98%',
          previousProjects: const [
            ContractorProject(
              title: 'Lotus Grove Luxury Villa',
              category: 'Residential',
              year: '2025',
              size: '4,500 sq.ft',
              image: 'assets/images/phase1/hero_villa.png',
              description:
                  'Two-storey reinforced concrete structure with cantilevered balconies, infinity plunge pool and teak timber finishes.',
            ),
            ContractorProject(
              title: 'Colombo 07 Modern Residence',
              category: 'High-End Residential',
              year: '2024',
              size: '3,800 sq.ft',
              image: 'assets/images/phase1/portfolio_1.png',
              description:
                  'Full architectural build including smart home conduits, terrazzo flooring and structural steel pergolas.',
            ),
            ContractorProject(
              title: 'Marine Drive Commercial Studio',
              category: 'Commercial Renovation',
              year: '2023',
              size: '6,200 sq.ft',
              image: 'assets/images/phase1/portfolio_2.png',
              description:
                  'Facade modernization, structural retrofitting and double-glazed acoustic curtain wall installation.',
            ),
          ],
          verifiedReviews: const [
            ContractorReview(
              author: 'Dr. Asela Perera',
              project: 'Two-Storey Residence in Thalawathugoda',
              rating: 5.0,
              date: 'Dec 2025',
              comment:
                  'Harborline delivered exceptional structural craftsmanship. Completed the roof slab and MEP 1st fix right on schedule with clean milestone reporting.',
            ),
            ContractorReview(
              author: 'Nimal Fernando',
              project: 'Modern Villa in Rajagiriya',
              rating: 4.8,
              date: 'Aug 2025',
              comment:
                  'Very professional contractor. Tender quotation matched the final baseline with no hidden surprises. Highly recommended for concrete engineering.',
            ),
            ContractorReview(
              author: 'Kavitha Sivarajah',
              project: 'Apartment Complex Renovation',
              rating: 4.7,
              date: 'Mar 2025',
              comment:
                  'Quality of materials and waterproofing execution was top-notch. BuildZync milestone approvals kept everything transparent.',
            ),
          ],
        ),
        Contractor(
          id: 'c2_ceylon',
          name: 'Ceylon Habitat Works',
          location: 'Kandy & Central Province',
          services: const ['Residential', 'Eco Villas', 'Renovations'],
          verificationBadge: 'Verified Scope',
          thumbnail: 'assets/images/phase1/portfolio_3.png',
          portfolioPhotos: const [
            'assets/images/phase1/portfolio_3.png',
            'assets/images/hero_team.jpg',
            'assets/images/site_photo_3.jpg',
            'assets/images/site_photo_4.jpg',
          ],
          rating: 4.9,
          reviewCount: 45,
          experienceYears: '18 years',
          bio:
              'Pioneering hillside architectural constructions, stone masonry foundations, and sustainable timber residential homes in Kandy and Nuwara Eliya.',
          isSaved: false,
          cidaGrade: 'CIDA C2 (Medium-Major Works)',
          businessRegNo: 'PV-00194821',
          onTimeRate: '96%',
          previousProjects: const [
            ContractorProject(
              title: 'Hanthana Cloud Eco Lodge',
              category: 'Eco Villa',
              year: '2025',
              size: '5,200 sq.ft',
              image: 'assets/images/phase1/portfolio_3.png',
              description:
                  'Steep-terrain hillside engineering with micro-piles, rammed-earth feature walls and expansive timber decks.',
            ),
            ContractorProject(
              title: 'Victoria Lake Residence',
              category: 'Residential',
              year: '2024',
              size: '4,100 sq.ft',
              image: 'assets/images/site_photo_3.jpg',
              description:
                  'Contemporary residence integrating natural granite outcrops into structural foundation retaining walls.',
            ),
          ],
          verifiedReviews: const [
            ContractorReview(
              author: 'Bandula Jayasuriya',
              project: 'Hillside Home in Digana',
              rating: 5.0,
              date: 'Jan 2026',
              comment:
                  'Mastery of difficult steep slopes. Retaining walls and drainage management were executed flawlessly. Outstanding supervisor communication.',
            ),
          ],
        ),
        Contractor(
          id: 'c3_southern',
          name: 'Southern Coastal Engineering',
          location: 'Galle & Matara',
          services: const ['Residential', 'Eco Villas', 'Commercial'],
          verificationBadge: 'Verified Scope',
          thumbnail: 'assets/images/phase1/portfolio_2.png',
          portfolioPhotos: const [
            'assets/images/phase1/portfolio_2.png',
            'assets/images/site_photo_1.jpg',
            'assets/images/site_photo_2.jpg',
          ],
          rating: 4.7,
          reviewCount: 28,
          experienceYears: '12 years',
          bio:
              'Marine-grade reinforced concrete, saline-resistant coatings, and boutique coastal resort villas across the Southern belt.',
          isSaved: false,
          cidaGrade: 'CIDA C3 (General Building)',
          businessRegNo: 'PV-00827164',
          onTimeRate: '95%',
          previousProjects: const [
            ContractorProject(
              title: 'Ahangama Surf Villa',
              category: 'Eco Villa',
              year: '2025',
              size: '3,400 sq.ft',
              image: 'assets/images/phase1/portfolio_2.png',
              description:
                  'Saline-resistant epoxy-coated rebar structure with polished lime plaster finish and deep overhangs.',
            ),
          ],
          verifiedReviews: const [
            ContractorReview(
              author: 'Roshan De Silva',
              project: 'Beach Villa in Thalpe',
              rating: 4.8,
              date: 'Nov 2025',
              comment:
                  'Deep knowledge of coastal conditions and concrete durability. All statutory approvals and inspections completed on time.',
            ),
          ],
        ),
        Contractor(
          id: 'c4_primebuild',
          name: 'PrimeBuild Construction Ltd',
          location: 'Colombo & Gampaha',
          services: const ['Residential', 'Commercial', 'Steel Framing'],
          verificationBadge: 'Verified Scope',
          thumbnail: 'assets/images/phase1/contractor_cover.png',
          portfolioPhotos: const [
            'assets/images/phase1/contractor_cover.png',
            'assets/images/phase1/interior_thumb.png',
            'assets/images/site_survey.jpg',
          ],
          rating: 4.9,
          reviewCount: 64,
          experienceYears: '20 years',
          bio:
              'Large-scale turnkey residential and light commercial builder with integrated architectural drafting, quantity surveying, and digital site management.',
          isSaved: true,
          cidaGrade: 'CIDA C1 (Major Building Works)',
          businessRegNo: 'PV-00109284',
          onTimeRate: '99%',
          previousProjects: const [
            ContractorProject(
              title: 'Colombo Horizon Luxury Residence',
              category: 'Residential',
              year: '2026',
              size: '5,500 sq.ft',
              image: 'assets/images/phase1/contractor_cover.png',
              description:
                  'Three-storey luxury residential residence with basement parking, double-height atrium, and smart energy automation.',
            ),
          ],
          verifiedReviews: const [
            ContractorReview(
              author: 'Nimal Jayawardena',
              project: 'Colombo Horizon Residence',
              rating: 5.0,
              date: 'Feb 2026',
              comment:
                  'Unrivaled transparency. The BuildZync digital daily logs and milestone payment verification ensured we always knew exactly where money went.',
            ),
          ],
        ),
        Contractor(
          id: 'c5_skyline',
          name: 'Skyline Urban Contractors',
          location: 'Colombo & Western Province',
          services: const ['Residential', 'Renovations', 'Steel Framing'],
          verificationBadge: 'Verified Scope',
          thumbnail: 'assets/images/phase1/skyline_thumb.png',
          portfolioPhotos: const [
            'assets/images/phase1/skyline_thumb.png',
            'assets/images/blueprint_bg.jpg',
          ],
          rating: 4.6,
          reviewCount: 19,
          experienceYears: '9 years',
          bio:
              'Compact urban infill homes, structural additions, rooftop steel structures, and interior fit-out precision.',
          isSaved: false,
          cidaGrade: 'CIDA C4 (General Building)',
          businessRegNo: 'PV-00918273',
          onTimeRate: '94%',
          previousProjects: const [
            ContractorProject(
              title: 'Rajagiriya Urban Infill Residence',
              category: 'Residential',
              year: '2025',
              size: '2,600 sq.ft',
              image: 'assets/images/phase1/skyline_thumb.png',
              description:
                  'Vertical steel framed 3-storey home on 4 perches of land with acoustic light-well courtyards.',
            ),
          ],
          verifiedReviews: const [
            ContractorReview(
              author: 'Chaminda Silva',
              project: 'Urban Renovation',
              rating: 4.6,
              date: 'Sep 2025',
              comment:
                  'Fast execution and very smart steel frame engineering. Finished inside the agreed schedule.',
            ),
          ],
        ),
      ];

  static List<ContractorAiMatch> rankContractors({
    required List<Contractor> contractors,
    String category = 'All',
    String district = 'Colombo',
    int? targetBudgetLkr,
  }) {
    final normDistrict = district.trim().toLowerCase();
    final results = <ContractorAiMatch>[];

    for (final c in contractors) {
      int score = 70;
      final reasons = <String>[];
      String? watchOut;

      if (category != 'All' && c.services.contains(category)) {
        score += 15;
        reasons.add('Specialized in $category projects');
      }

      final loc = c.location.toLowerCase();
      if (normDistrict.isNotEmpty && loc.contains(normDistrict)) {
        score += 10;
        reasons.add('Active field presence in $district');
      } else {
        reasons.add('Regional contractor with provincial coverage');
      }

      if (c.onTimeRate.contains('9') || c.onTimeRate.contains('8')) {
        score += 5;
        reasons.add('${c.onTimeRate} on-time milestone delivery');
      }

      if (c.rating >= 4.8) {
        reasons.add('High satisfaction (${c.rating}★ over ${c.reviewCount} verified owners)');
      }

      if (targetBudgetLkr != null && targetBudgetLkr < 10000000 && c.cidaGrade.contains('SP-1')) {
        watchOut = 'CIDA SP-1 tier firm typically carries higher overhead for small projects.';
      }

      results.add(ContractorAiMatch(
        contractor: c,
        matchPercent: score.clamp(50, 99),
        reasons: reasons,
        watchOut: watchOut,
      ));
    }

    results.sort((a, b) => b.matchPercent.compareTo(a.matchPercent));
    return results;
  }
}
