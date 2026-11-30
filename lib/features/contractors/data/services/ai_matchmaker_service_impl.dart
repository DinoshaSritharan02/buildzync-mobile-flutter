import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../domain/models/contractor.dart';
import 'i_ai_matchmaker_service.dart';

/// Real HTTP AI 01 Contractor Matchmaker service calling POST /v1/owner/ai/contractor-match.
class AiMatchmakerServiceImpl implements IAiMatchmakerService {
  final Dio _dio;

  AiMatchmakerServiceImpl(this._dio);

  @override
  Future<List<ContractorAiMatch>> getRecommendations({
    required String district,
    String? scopeKeywords,
    int? budgetMinorUnits,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.ownerAiContractorMatch,
      data: {
        'district': district,
        if (scopeKeywords != null && scopeKeywords.isNotEmpty) 'scopeText': scopeKeywords,
      },
    );

    final data = response.data;
    if (data is Map<String, dynamic> && data['candidates'] is List) {
      return (data['candidates'] as List).map((item) {
        final m = item as Map<String, dynamic>;
        final contractor = Contractor(
          id: (m['organisationId'] ?? '').toString(),
          companyName: (m['tradingName'] ?? '').toString(),
          logoAsset: 'assets/images/phase1/contractor_logo.png',
          coverAsset: 'assets/images/phase1/contractor_cover.png',
          cidaGrade: (m['cidaGrade'] ?? 'C4').toString(),
          isVerified: true,
          yearsInBusiness: (m['experienceYears'] as num?)?.toInt() ?? 5,
          district: (m['locationSummary'] ?? district).toString(),
          province: 'Sri Lanka',
          completedProjectsCount: (m['completedBuildsCount'] as num?)?.toInt() ?? 0,
          rating: (m['ratingAvg'] as num?)?.toDouble() ?? 4.8,
          reviewCount: (m['reviewCount'] as num?)?.toInt() ?? 0,
        );
        return ContractorAiMatch(
          contractor: contractor,
          matchPercentage: (m['matchScore'] as num?)?.toInt() ?? 85,
          suitabilityRationale: (m['reasons'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const ['Verified CIDA grade & district coverage'],
          highlightBadge: 'AI Match',
        );
      }).toList();
    }
    return const [];
  }
}
