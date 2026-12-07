import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../domain/models/ai_quotation_analysis.dart';
import '../../domain/models/owner_quotation.dart';
import '../../domain/models/quotation_clarification.dart';
import 'i_quotation_repository.dart';

/// Real HTTP implementation of IQuotationRepository communicating with Dev1 backend.
class QuotationRepositoryImpl implements IQuotationRepository {
  final Dio _dio;

  QuotationRepositoryImpl(this._dio);

  @override
  Future<List<OwnerQuotation>> getQuotationsForProject(String projectId) async {
    // Aligned with GET /v1/owner/projects/{projectId}/tenders/{tenderId}/quotes
    final response = await _dio.get(
      '${ApiEndpoints.ownerProjects}/$projectId/quotes',
    );
    final data = response.data;
    final hasAgreement = data is Map<String, dynamic> && data['hasAgreement'] == true;
    final selectedQuotationId = data is Map<String, dynamic>
        ? data['selectedQuotationId']?.toString().trim()
        : null;
    final raw = data is Map<String, dynamic>
        ? (data['bids'] as List? ?? data['items'] as List? ?? const [])
        : (data is List ? data : const []);
    return raw
        .whereType<Map<String, dynamic>>()
        .where((item) {
          final qId = (item['quotationId'] ?? item['id'])?.toString().trim();
          return qId != null && qId.isNotEmpty;
        })
        .map((item) {
          final qId = (item['quotationId'] ?? item['id'])?.toString().trim();
          final merged = <String, dynamic>{
            ...item,
            if (hasAgreement) 'hasAgreement': true,
            if (selectedQuotationId != null &&
                selectedQuotationId.isNotEmpty &&
                qId == selectedQuotationId)
              'status': 'Awarded',
          };
          return OwnerQuotation.fromJson(merged);
        })
        .toList();
  }

  @override
  Future<OwnerQuotation?> getQuotationById(String quoteId) async {
    // Aligned with GET /v1/owner/quotations/{quotationId}
    final response = await _dio.get(ApiEndpoints.ownerQuotationDetail(quoteId));
    if (response.data != null && response.data is Map<String, dynamic>) {
      var quote = OwnerQuotation.fromJson(response.data as Map<String, dynamic>);
      if (quote.clarificationMessages.isEmpty) {
        try {
          final clrResp = await _dio.get(ApiEndpoints.tenderClarifications(quoteId));
          final clrData = clrResp.data;
          final rawClrs = clrData is Map<String, dynamic>
              ? (clrData['items'] as List? ?? const [])
              : (clrData is List ? clrData : const []);
          if (rawClrs.isNotEmpty) {
            quote = quote.copyWith(
              clarificationMessages: rawClrs
                  .whereType<Map<String, dynamic>>()
                  .map(QuotationClarificationMessage.fromJson)
                  .toList(),
            );
          }
        } catch (_) {
          // Non-blocking fallback if clarifications endpoint is unavailable
        }
      }
      return quote;
    }
    return null;
  }

  @override
  Future<AiQuotationComparisonSummary> compareQuotations({
    required String projectId,
    required List<OwnerQuotation> quotes,
    int? ownerBudgetMinorUnits,
  }) async {
    // Aligned with POST /v1/owner/projects/{projectId}/ai/compare-quotations
    final payload = <String, dynamic>{
      'quotationVersionIds': quotes.map((q) => q.id).toList(),
    };
    if (ownerBudgetMinorUnits != null) {
      payload['ownerBudgetMinorUnits'] = ownerBudgetMinorUnits;
    }
    final response = await _dio.post(
      ApiEndpoints.ownerAiCompareQuotations(projectId),
      data: payload,
    );
    return AiQuotationComparisonSummary.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<AiQuotationAnalysis> analyzeQuotation({
    required String quoteId,
    required OwnerQuotation quote,
    List<OwnerQuotation> peerQuotes = const [],
    int? ownerBudgetMinorUnits,
  }) async {
    // Aligned with POST /v1/owner/quotations/{quotationId}/ai/boq-risks
    final payload = <String, dynamic>{
      'quotationVersionId': quote.id,
    };
    if (ownerBudgetMinorUnits != null) {
      payload['ownerBudgetMinorUnits'] = ownerBudgetMinorUnits;
    }
    final response = await _dio.post(
      ApiEndpoints.ownerAiBoqRisks(quoteId),
      data: payload,
    );
    return AiQuotationAnalysis.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<QuotationClarificationMessage> addClarification({
    required String quoteId,
    required String messageText,
  }) async {
    // Aligned with POST /v1/tender-clarifications
    final response = await _dio.post(
      ApiEndpoints.tenderClarificationPost,
      data: {
        'quotationId': quoteId,
        'messageText': messageText,
      },
    );
    return QuotationClarificationMessage.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<void> rejectQuotation({
    required String quoteId,
    required String reason,
  }) async {
    await _dio.post(
      '${ApiEndpoints.ownerQuotationDetail(quoteId)}/reject',
      data: {'reason': reason},
    );
  }
}
