import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../domain/models/project_tender.dart';
import 'i_tender_repository.dart';

/// Real HTTP implementation of ITenderRepository aligned with `/v1/owner/projects/{projectId}/tenders`
/// and `/v1/owner/tenders*`.
class TenderRepositoryImpl implements ITenderRepository {
  final Dio _dio;

  TenderRepositoryImpl(this._dio);

  @override
  Future<ProjectTender> createTender(ProjectTender tender) async {
    final orgIds = tender.invitations.map((i) => i.contractorId).where((id) => id.isNotEmpty).toList();
    final response = await _dio.post(
      ApiEndpoints.ownerProjectTenders(tender.projectId),
      data: {
        'mode': tender.isDirect ? 'DirectQuotation' : 'PrivateTender',
        'contractorOrgIds': orgIds,
        // M2-07 backend contract explicitly prohibits target budget disclosure in tender invitations.
        'discloseBudget': false,
        'submissionDeadline': DateTime.now().add(const Duration(days: 7)).toIso8601String().split('T').first,
      },
    );
    return _mapTenderRound(response.data as Map<String, dynamic>, fallback: tender);
  }

  @override
  Future<ProjectTender?> getTenderByProjectId(String projectId) async {
    final response = await _dio.get(ApiEndpoints.ownerProjectTenders(projectId));
    final data = response.data;
    if (data is Map<String, dynamic>) {
      if (data['tenderRounds'] is List && (data['tenderRounds'] as List).isNotEmpty) {
        final rounds = data['tenderRounds'] as List;
        return _mapTenderRound(rounds.first as Map<String, dynamic>);
      }
      if (data.containsKey('id') || data.containsKey('tenderRoundId')) {
        return _mapTenderRound(data);
      }
    }
    return null;
  }

  @override
  Future<List<ProjectTender>> getTenders() async {
    final response = await _dio.get('${ApiEndpoints.apiVersion}/owner/tenders');
    final data = response.data;
    final list = data is Map<String, dynamic> && data['items'] is List
        ? data['items'] as List
        : (data is List ? data : const []);
    return list
        .map((item) => _mapTenderRound(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<ProjectTender> issueAddendum({
    required String tenderId,
    required String notes,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.ownerTenderAddenda(tenderId),
      data: {'noteText': notes, 'notes': notes},
    );
    final data = response.data as Map<String, dynamic>;
    if (data.containsKey('tenderRoundId') && !data.containsKey('roundReference')) {
      return _mapTenderRound(data);
    }
    return ProjectTender.fromJson(data);
  }

  @override
  Future<ProjectTender> cancelInvitation({
    required String tenderId,
    required String invitationId,
    required String reason,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.ownerInvitationCancel(tenderId, invitationId),
      data: {'reason': reason},
    );
    final data = response.data as Map<String, dynamic>;
    return data.containsKey('roundReference')
        ? ProjectTender.fromJson(data)
        : _mapTenderRound(data);
  }

  @override
  Future<ProjectTender> cancelTender({
    required String tenderId,
    required String reason,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.ownerTenderCancel(tenderId),
      data: {'reason': reason},
    );
    return _mapTenderRound(response.data as Map<String, dynamic>);
  }

  ProjectTender _mapTenderRound(Map<String, dynamic> json, {ProjectTender? fallback}) {
    if (json.containsKey('roundReference')) {
      return ProjectTender.fromJson(json);
    }
    final now = DateTime.now();
    return ProjectTender(
      id: (json['tenderRoundId'] ?? json['id'] ?? fallback?.id ?? '').toString(),
      projectId: (json['projectId'] ?? fallback?.projectId ?? '').toString(),
      projectTitle: (json['projectTitle'] ?? fallback?.projectTitle ?? 'Project Tender').toString(),
      projectDistrict: (json['projectDistrict'] ?? fallback?.projectDistrict ?? 'Colombo').toString(),
      isDirect: (json['kind'] ?? '').toString() == 'DirectQuotation' || (fallback?.isDirect ?? false),
      roundReference: 'Round 1 — Private Tender',
      status: (json['status'] ?? 'Open').toString(),
      targetBudgetDisclosed: json['targetBudgetDisclosed'] as bool? ?? false,
      createdAt: fallback?.createdAt ?? now,
      updatedAt: now,
    );
  }
}
