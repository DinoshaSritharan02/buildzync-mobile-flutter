import '../../domain/models/ai_budget_sanity.dart';
import '../../domain/models/ai_scope_draft.dart';

/// Abstract service contract for Phase-1 Pre-Award AI Co-Pilots:
/// - AI 02: Trilingual Scope Writer
/// - AI 03: Budget Sanity Check
abstract class IAiPreAwardService {
  /// Generates a structured construction scope draft from text or voice dictation in EN/TA/SI.
  Future<AiScopeDraft> generateScopeDraft({
    required String prompt,
    required String locale, // 'en', 'ta', 'si'
    String? finishTier,
    String? buildingType,
  });

  /// Evaluates owner target budget against regional Sri Lankan construction norms.
  Future<AiBudgetSanity> checkBudgetSanity({
    required String district,
    required double areaSqFt,
    required String buildingType,
    required int plannedBudgetMinorUnits,
  });
}
