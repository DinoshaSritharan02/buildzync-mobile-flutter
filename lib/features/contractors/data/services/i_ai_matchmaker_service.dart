import '../../domain/models/contractor.dart';

/// Contract interface for AI 01 Contractor Matchmaker service.
abstract class IAiMatchmakerService {
  Future<List<ContractorAiMatch>> getRecommendations({
    required String district,
    String? scopeKeywords,
    int? budgetMinorUnits,
  });
}
