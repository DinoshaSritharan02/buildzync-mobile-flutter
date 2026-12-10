import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../domain/models/agreement_draft.dart';
import '../../domain/models/ai_agreement_explanation.dart';
import 'i_agreement_repository.dart';

/// Real HTTP implementation of IAgreementRepository communicating with Dev1 backend.
/// Aligned with Shared API Contract v2.4 (Section 04 & 14 Agreements & Dual Confirmation).
class AgreementRepositoryImpl implements IAgreementRepository {
  final Dio _dio;

  AgreementRepositoryImpl(this._dio);

  @override
  Future<AgreementDraft?> getAgreementById(String agreementId) async {
    // Aligned with GET /v1/agreements/{agreementId}
    final response = await _dio.get(ApiEndpoints.agreementDetail(agreementId));
    if (response.data != null && response.data is Map<String, dynamic>) {
      return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
    }
    return null;
  }

  @override
  Future<AgreementDraft?> getAgreementByProject(String projectId) async {
    // Aligned with GET /v1/owner/projects/{projectId}/agreement
    try {
      final response = await _dio.get(ApiEndpoints.ownerAgreementByProject(projectId));
      if (response.data != null && response.data is Map<String, dynamic>) {
        return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      rethrow;
    }
    return null;
  }

  @override
  Future<AgreementDraft> createOrGetAgreementForQuotation({
    required String projectId,
    required String quotationId,
    required int quotationVersion,
  }) async {
    // Aligned with POST /v1/owner/projects/{projectId}/award-quote
    final response = await _dio.post(
      ApiEndpoints.ownerAwardQuote(projectId),
      data: {
        'quotationId': quotationId,
        'quotationVersion': quotationVersion,
      },
    );
    return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AgreementDraft> selectQuotationForAward({
    required String projectId,
    required String quotationId,
    required int quotationVersion,
    required String contractorId,
    String? tenderId,
  }) async {
    if (tenderId != null && tenderId.isNotEmpty) {
      final response = await _dio.post(
        '${ApiEndpoints.ownerProjects}/$projectId/tenders/$tenderId/quotes/$quotationId/select',
        data: {
          'quotationVersion': quotationVersion,
        },
      );
      return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
    }

    // Fallback legacy path
    final payload = <String, dynamic>{
      'quotationId': quotationId,
      'quotationVersion': quotationVersion,
      'contractorId': contractorId,
      'timestamp': DateTime.now().toIso8601String(),
    };

    final response = await _dio.post(
      ApiEndpoints.ownerAwardQuote(projectId),
      data: payload,
    );
    return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AgreementDraft> activateAgreementAuthoritatively({
    required String agreementId,
  }) async {
    // Aligned with POST /v1/agreements/{agreementId}/activate
    final response = await _dio.post(
      '${ApiEndpoints.agreementDetail(agreementId)}/activate',
      data: {
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
    return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AgreementDraft> confirmAgreementAsOwner({
    required String agreementId,
    required int expectedRevision,
    String? expectedFingerprint,
    String? expectedRowVersion,
  }) async {
    // Aligned with POST /v1/owner/agreements/{agreementId}/sign
    final cleanRowVersion = expectedRowVersion?.replaceAll('"', '').trim();
    final parsedRowVersion =
        cleanRowVersion != null ? int.tryParse(cleanRowVersion) : null;
    final response = await _dio.post(
      ApiEndpoints.ownerAgreementSign(agreementId),
      data: {
        'expectedVersion': expectedRevision,
        'confirmedRevision': expectedRevision,
        'expectedFingerprint': ?(expectedFingerprint != null && expectedFingerprint.isNotEmpty
            ? expectedFingerprint
            : null),
        'expectedRowVersion': ?parsedRowVersion,
        'timestamp': DateTime.now().toIso8601String(),
      },
      options: parsedRowVersion != null
          ? Options(headers: {'If-Match': '"$parsedRowVersion"'})
          : null,
    );
    return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AiAgreementSummary> getAiAgreementExplanation({
    required String agreementId,
    String language = 'en',
  }) async {
    // Aligned with POST /v1/owner/agreements/{agreementId}/ai/explain
    final response = await _dio.post(
      ApiEndpoints.ownerAgreementAiExplain(agreementId),
      data: {
        'locale': language,
      },
    );
    return AiAgreementSummary.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AgreementDraft> returnForAmendment({
    required String agreementId,
    required String reason,
  }) async {
    // Aligned with POST /v1/owner/agreements/{agreementId}/amendment-request
    final response = await _dio.post(
      ApiEndpoints.ownerAgreementAmendmentRequest(agreementId),
      data: {
        'amendmentReason': reason,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
    return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AgreementDraft> reviseAgreement({
    required String agreementId,
    required int agreedContractSumMinorUnits,
    String? amendmentReason,
  }) async {
    // Aligned with POST /v1/owner/agreements/{agreementId}/revise
    final response = await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/agreements/$agreementId/revise',
      data: {
        'agreedContractSumMinorUnits': agreedContractSumMinorUnits,
        if (amendmentReason != null && amendmentReason.trim().isNotEmpty)
          'amendmentReason': amendmentReason.trim(),
      },
    );
    return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AgreementDraft> simulateContractorConfirmation({
    required String agreementId,
    required int revision,
  }) {
    throw UnsupportedError(
      'Simulation methods are disabled outside test doubles.',
    );
  }

  @override
  Future<AgreementDraft> simulateAgreementRevision({
    required String agreementId,
    required String amendmentReason,
  }) {
    throw UnsupportedError(
      'Simulation methods are disabled outside test doubles.',
    );
  }

  @override
  Future<AgreementDraft> cancelAgreement({
    required String agreementId,
    required String reason,
  }) async {
    final response = await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/agreements/$agreementId/cancel',
      data: {'reason': reason.trim()},
    );
    return AgreementDraft.fromJson(response.data as Map<String, dynamic>);
  }
}
