import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/models/project_tender.dart';
import '../../domain/models/tender_invitation.dart';
import 'i_tender_repository.dart';

/// Real HTTP implementation of ITenderRepository aligned with `/v1/owner/projects/{projectId}/tenders`
/// and `/v1/owner/tenders*`.
class TenderRepositoryImpl implements ITenderRepository {
  final Dio _dio;

  TenderRepositoryImpl(this._dio);

  @override
  Future<ProjectTender> createTender(ProjectTender tender) async {
    final orgIds = tender.invitations.map((i) => i.contractorId).where((id) => id.isNotEmpty).toList();
    try {
      final response = await _dio.post(
        ApiEndpoints.ownerProjectTenders(tender.projectId),
        data: {
          'mode': tender.isDirect ? 'DirectQuotation' : 'Competitive',
          'contractorOrgIds': orgIds,
          // M2-07 backend contract explicitly prohibits target budget disclosure in tender invitations.
          'discloseBudget': false,
          'submissionDeadline': DateTime.now().add(const Duration(days: 7)).toIso8601String().split('T').first,
        },
      );
      final payload = _asJsonMap(response.data);
      return _mapTenderRound(payload, fallback: tender);
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  Map<String, dynamic> _asJsonMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String && data.trim().isNotEmpty) {
      final decoded = jsonDecode(data);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    return const <String, dynamic>{};
  }

  @override
  Future<ProjectTender?> getTenderByProjectId(String projectId) async {
    final response = await _dio.get(ApiEndpoints.ownerProjectTenders(projectId));
    final data = response.data;
    if (data is Map<String, dynamic>) {
      final rawRounds = data['rounds'] ?? data['tenderRounds'];
      final rawInvitations = data['invitations'] as List?;
      if (rawRounds is List && rawRounds.isNotEmpty) {
        final mergedRound = <String, dynamic>{
          if (data['projectTitle'] != null) 'projectTitle': data['projectTitle'],
          if (data['projectDistrict'] != null) 'projectDistrict': data['projectDistrict'],
          if (data['sharedAttachmentIds'] != null) 'sharedAttachmentIds': data['sharedAttachmentIds'],
          if (data['sharedAttachmentNames'] != null) 'sharedAttachmentNames': data['sharedAttachmentNames'],
          ...(rawRounds.first as Map<String, dynamic>),
        };
        return _mapTenderRound(
          mergedRound,
          invitationsJson: rawInvitations,
        );
      }
      if (data.containsKey('id') || data.containsKey('tenderRoundId')) {
        return _mapTenderRound(data, invitationsJson: rawInvitations);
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

  ProjectTender _mapTenderRound(
    Map<String, dynamic> json, {
    ProjectTender? fallback,
    List<dynamic>? invitationsJson,
  }) {
    if (json.containsKey('roundReference')) {
      return ProjectTender.fromJson(json);
    }
    final now = DateTime.now();
    final roundId = (json['tenderRoundId'] ?? json['id'] ?? fallback?.id ?? '').toString();
    final rawInvites = invitationsJson ?? (json['invitations'] as List?);
    final parsedInvitations = rawInvites != null
        ? rawInvites
            .whereType<Map<String, dynamic>>()
            .map((inv) => TenderInvitation.fromJson(inv))
            .where((inv) => roundId.isEmpty || inv.tenderId.isEmpty || inv.tenderId == roundId)
            .toList()
        : (fallback?.invitations ?? const <TenderInvitation>[]);

    final sharedIds = (json['sharedAttachmentIds'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        fallback?.sharedAttachmentIds ??
        const <String>[];
    final sharedNames = (json['sharedAttachmentNames'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        fallback?.sharedAttachmentNames ??
        const <String>[];

    return ProjectTender(
      id: roundId,
      projectId: (json['projectId'] ?? fallback?.projectId ?? '').toString(),
      projectTitle: (json['projectTitle'] ?? fallback?.projectTitle ?? 'Project Tender').toString(),
      projectDistrict: (json['projectDistrict'] ?? fallback?.projectDistrict ?? 'Colombo').toString(),
      isDirect: (json['mode'] ?? json['kind'] ?? '').toString() == 'DirectQuotation' || (fallback?.isDirect ?? false),
      roundReference: 'Round 1 — Private Tender',
      status: (json['status'] ?? 'Open').toString(),
      addendumVersion: (json['scopeVersion'] as num?)?.toInt() ??
          (json['addendumVersion'] as num?)?.toInt() ??
          fallback?.addendumVersion ??
          1,
      targetBudgetDisclosed: json['targetBudgetDisclosed'] as bool? ?? false,
      sharedAttachmentIds: sharedIds,
      sharedAttachmentNames: sharedNames,
      invitations: parsedInvitations,
      createdAt: fallback?.createdAt ?? now,
      updatedAt: now,
    );
  }
}
