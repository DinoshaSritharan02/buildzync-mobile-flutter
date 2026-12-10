import 'package:buildzync_mobile_flutter/features/contractors/domain/models/contractor.dart';
import 'fake_contractor_repository.dart';
import 'package:buildzync_mobile_flutter/features/contractors/data/services/i_ai_matchmaker_service.dart';

/// Seeded deterministic AI 01 Matchmaker service for pre-award contractor matching.
class FakeAiMatchmakerService implements IAiMatchmakerService {
  final FakeContractorRepository _repository;

  FakeAiMatchmakerService([FakeContractorRepository? repository])
      : _repository = repository ?? FakeContractorRepository();

  @override
  Future<List<ContractorAiMatch>> getRecommendations({
    required String district,
    String? scopeKeywords,
    int? budgetMinorUnits,
  }) async {
    final allContractors = await _repository.getContractors();

    // Match priority: District matching > CIDA grade > Experience
    final matches = <ContractorAiMatch>[];

    for (final c in allContractors) {
      int score = 75; // baseline
      final rationale = <String>[];

      final isExactDistrict =
          c.district.toLowerCase() == district.toLowerCase();
      if (isExactDistrict) {
        score += 15;
        rationale.add('Local construction hub with active sites in $district');
      } else {
        rationale.add('Regional mobilization coverage across ${c.province}');
      }

      if (c.cidaGrade == 'CIDA C1') {
        score += 8;
        rationale.add('CIDA C1 credential qualifies for multi-storey residential projects');
      } else if (c.cidaGrade == 'CIDA C2') {
        score += 5;
        rationale.add('CIDA C2 grade ensures high-spec engineering standards');
      }

      if (c.rating >= 4.8) {
        score += 5;
        rationale.add('${c.rating}★ rating across ${c.reviewCount} verified client reviews');
      }

      if (scopeKeywords != null && scopeKeywords.isNotEmpty) {
        final kw = scopeKeywords.toLowerCase();
        final matchesSpecialty = c.specializations.any((s) => kw.contains(s.toLowerCase()));
        if (matchesSpecialty) {
          score += 4;
          rationale.add('Demonstrated track record in requested project typology');
        }
      }

      final clampedScore = score.clamp(80, 98);
      String highlight = 'Verified Regional Partner';
      if (clampedScore >= 95) {
        highlight = '★ Top Match for $district';
      } else if (clampedScore >= 90) {
        highlight = 'High Quality Benchmark';
      }

      matches.add(
        ContractorAiMatch(
          contractor: c,
          matchPercentage: clampedScore,
          suitabilityRationale: rationale,
          highlightBadge: highlight,
        ),
      );
    }

    // Sort by highest match score
    matches.sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));
    return matches.take(3).toList();
  }
}
