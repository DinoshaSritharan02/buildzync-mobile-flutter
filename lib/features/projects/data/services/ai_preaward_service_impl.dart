import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../domain/models/ai_budget_sanity.dart';
import '../../domain/models/ai_scope_draft.dart';
import 'i_ai_preaward_service.dart';

/// Real HTTP implementation of Pre-Award AI Service connecting to Dev1 Backend Gateway.
class AiPreAwardServiceImpl implements IAiPreAwardService {
  final Dio _dio;

  AiPreAwardServiceImpl(this._dio);

  @override
  Future<AiScopeDraft> generateScopeDraft({
    required String prompt,
    required String locale,
    String? finishTier,
    String? buildingType,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.ownerAiScopeDraft,
      data: {
        'text': prompt,
        'locale': locale,
        'finishTier': finishTier,
        'buildingType': buildingType,
      },
    );

    if (response.data is Map<String, dynamic>) {
      return AiScopeDraft.fromJson(response.data as Map<String, dynamic>);
    }
    throw StateError('Invalid response received from AI Scope Draft API');
  }

  @override
  Future<AiBudgetSanity> checkBudgetSanity({
    required String district,
    required double areaSqFt,
    required String buildingType,
    required int plannedBudgetMinorUnits,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.ownerAiBudgetSanity,
      data: {
        'district': district,
        'areaSqFt': areaSqFt,
        'buildingType': buildingType,
        'plannedBudgetMinorUnits': plannedBudgetMinorUnits,
      },
    );

    if (response.data is Map<String, dynamic>) {
      return AiBudgetSanity.fromJson(response.data as Map<String, dynamic>);
    }
    throw StateError('Invalid response received from AI Budget Sanity API');
  }
}
