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
  static const Duration _contractorsCacheTtl = Duration(minutes: 5);

  final Dio _dio;
  Map<String, Map<String, dynamic>>? _contractorsCache;
  DateTime? _contractorsCacheAt;
  Future<Map<String, Map<String, dynamic>>>? _contractorsInFlight;

  TenderRepositoryImpl(this._dio);

  @override
  Future<ProjectTender> createTender(ProjectTender tender) async {
    final orgIds = tender.invitations
        .map((i) => i.contractorId)
        .where((id) => id.isNotEmpty)
        .toList();
    try {
      final response = await _dio.post(
        ApiEndpoints.ownerProjectTenders(tender.projectId),
        data: {
          // Backend M2RequestMaps.Issue accepts 'DirectQuotation' or 'Competitive'.
          'mode': tender.isDirect ? 'DirectQuotation' : 'Competitive',
          'contractorOrgIds': orgIds,
          'discloseBudget': tender.targetBudgetDisclosed,
          'submissionWindowDays': tender.submissionDeadlineDays,
          'awardWindowDays': tender.awardWindowDays,
          'submissionDeadline': DateTime.now()
              .toUtc()
              .add(Duration(days: tender.submissionDeadlineDays))
              .toIso8601String()
              .split('T')
              .first,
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
    try {
      final response = await _dio.get(
        ApiEndpoints.ownerProjectTenders(projectId),
      );
      final data = response.data;
      ProjectTender? parsed;
      if (data is Map<String, dynamic>) {
        final rawRounds = data['rounds'] ?? data['tenderRounds'];
        final rawInvitations = data['invitations'] as List?;
        if (rawRounds is List && rawRounds.isNotEmpty) {
          final mergedRound = <String, dynamic>{
            if (data['projectTitle'] != null)
              'projectTitle': data['projectTitle'],
            if (data['projectDistrict'] != null)
              'projectDistrict': data['projectDistrict'],
            if (data['sharedAttachmentIds'] != null)
              'sharedAttachmentIds': data['sharedAttachmentIds'],
            if (data['sharedAttachmentNames'] != null)
              'sharedAttachmentNames': data['sharedAttachmentNames'],
            if (data['hasAgreement'] != null)
              'hasAgreement': data['hasAgreement'],
            ...(rawRounds.first as Map<String, dynamic>),
          };
          parsed = _mapTenderRound(
            mergedRound,
            invitationsJson: rawInvitations,
          );
        } else if (data.containsKey('id') ||
            data.containsKey('tenderRoundId')) {
          parsed = _mapTenderRound(data, invitationsJson: rawInvitations);
        }
      }
      if (parsed == null) return null;
      final orgsById = await _safeLoadContractorsIndex();
      final projectsById = <String, Map<String, dynamic>>{};
      try {
        final projRes = await _dio.get(ApiEndpoints.ownerProject(projectId));
        if (projRes.data is Map<String, dynamic>) {
          projectsById[projectId] = Map<String, dynamic>.from(
            projRes.data as Map,
          );
        }
      } catch (_) {}
      final enriched = await _enrichTender(
        parsed,
        projectsById: projectsById,
        orgsById: orgsById,
      );
      if (enriched.isExpired) {
        return null;
      }
      return enriched;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<List<ProjectTender>> getTenders() async {
    try {
      final response = await _dio.get(
        '${ApiEndpoints.apiVersion}/owner/tenders',
      );
      final data = response.data;
      final list = data is Map<String, dynamic> && data['items'] is List
          ? data['items'] as List
          : (data is List ? data : const []);
      final baseTenders = list
          .whereType<Map<String, dynamic>>()
          .map((item) => _mapTenderRound(item))
          .toList();
      if (baseTenders.isEmpty) return baseTenders;

      final results = await Future.wait([
        _safeLoadProjectsIndex(),
        _safeLoadContractorsIndex(),
      ]);
      final projectsById = results[0];
      final orgsById = results[1];

      final enriched = await Future.wait(
        baseTenders.map(
          (t) =>
              _enrichTender(t, projectsById: projectsById, orgsById: orgsById),
        ),
      );
      return enriched.where((t) => !t.isExpired).toList();
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  Future<Map<String, Map<String, dynamic>>> _safeLoadProjectsIndex() async {
    try {
      final res = await _dio.get(ApiEndpoints.ownerProjects);
      final data = res.data;
      final items = data is Map<String, dynamic> && data['items'] is List
          ? data['items'] as List
          : (data is List ? data : const []);
      final map = <String, Map<String, dynamic>>{};
      for (final item in items.whereType<Map<String, dynamic>>()) {
        final id = (item['id'] ?? item['projectId'] ?? '').toString();
        if (id.isNotEmpty) map[id] = item;
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  Future<Map<String, Map<String, dynamic>>> _safeLoadContractorsIndex() async {
    final cached = _contractorsCache;
    final cachedAt = _contractorsCacheAt;
    if (cached != null &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < _contractorsCacheTtl) {
      return cached;
    }

    final existingInFlight = _contractorsInFlight;
    if (existingInFlight != null) {
      return existingInFlight;
    }

    final future = _fetchContractorsIndex();
    _contractorsInFlight = future;
    return future;
  }

  Future<Map<String, Map<String, dynamic>>> _fetchContractorsIndex() async {
    try {
      final res = await _dio.get(
        '${ApiEndpoints.apiVersion}/public/contractors',
      );
      final data = res.data;
      final items = data is Map<String, dynamic> && data['items'] is List
          ? data['items'] as List
          : (data is List ? data : const []);
      final map = <String, Map<String, dynamic>>{};
      for (final item in items.whereType<Map<String, dynamic>>()) {
        final id = (item['organisationId'] ?? item['id'] ?? '').toString();
        if (id.isNotEmpty) map[id] = item;
      }
      _contractorsCache = map;
      _contractorsCacheAt = DateTime.now();
      return map;
    } catch (_) {
      return _contractorsCache ?? const <String, Map<String, dynamic>>{};
    } finally {
      _contractorsInFlight = null;
    }
  }

  Future<ProjectTender> _enrichTender(
    ProjectTender tender, {
    required Map<String, Map<String, dynamic>> projectsById,
    required Map<String, Map<String, dynamic>> orgsById,
  }) async {
    final proj = projectsById[tender.projectId];
    final title = (proj?['title']?.toString().trim().isNotEmpty == true)
        ? proj!['title'].toString().trim()
        : tender.projectTitle;
    final district = (proj?['district']?.toString().trim().isNotEmpty == true)
        ? proj!['district'].toString().trim()
        : tender.projectDistrict;

    // Merge real-time submitted quotations for active tenders so invitations reflect live v1+ quotes
    final bidsByInvitationId = <String, Map<String, dynamic>>{};
    final bidsByOrgId = <String, Map<String, dynamic>>{};
    if (!tender.isCancelled) {
      try {
        final qRes = await _dio.get(
          '${ApiEndpoints.ownerProjects}/${tender.projectId}/quotes',
        );
        final qData = qRes.data;
        final rawBids = qData is Map<String, dynamic>
            ? (qData['bids'] as List? ?? qData['items'] as List? ?? const [])
            : (qData is List ? qData : const []);
        for (final bid in rawBids.whereType<Map<String, dynamic>>()) {
          final invId = (bid['invitationId'] ?? '').toString();
          final orgId = (bid['organisationId'] ?? bid['orgId'] ?? '').toString();
          if (invId.isNotEmpty) bidsByInvitationId[invId] = bid;
          if (orgId.isNotEmpty) bidsByOrgId[orgId] = bid;
        }
      } catch (_) {
        // Non-fatal: keep invitation status as returned by tender endpoint
      }
    }

    int? parseMinor(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.round();
      return int.tryParse(val.toString());
    }

    final enrichedInvitations = tender.invitations.map((inv) {
      final org = orgsById[inv.contractorId];
      final bid = bidsByInvitationId[inv.id] ?? bidsByOrgId[inv.contractorId];

      final resolvedName =
          (bid?['tradingName']?.toString().trim().isNotEmpty == true)
          ? bid!['tradingName'].toString().trim()
          : (org?['tradingName']?.toString().trim().isNotEmpty == true
                ? org!['tradingName'].toString().trim()
                : inv.contractorName);
      final resolvedGrade =
          (bid?['cidaGrade']?.toString().trim().isNotEmpty == true)
          ? bid!['cidaGrade'].toString().trim()
          : (org?['cidaGrade']?.toString().trim().isNotEmpty == true
                ? org!['cidaGrade'].toString().trim()
                : inv.contractorGrade);

      final bidQuoteId = bid?['quotationId']?.toString();
      final hasSubmittedQuote = bidQuoteId != null && bidQuoteId.isNotEmpty;
      final bidLines = bid?['lines'] is List
          ? (bid!['lines'] as List).length
          : inv.attachedQuoteDocsCount;

      return inv.copyWith(
        contractorName: resolvedName,
        contractorGrade: resolvedGrade,
        status: hasSubmittedQuote
            ? TenderInvitationStatus.quoteSubmitted
            : inv.status,
        quotationId: hasSubmittedQuote ? bidQuoteId : inv.quotationId,
        quotedAmountMinorUnits: hasSubmittedQuote
            ? parseMinor(
                bid?['totalBidMinorUnits'] ?? bid?['totalAmountMinorUnits'],
              )
            : inv.quotedAmountMinorUnits,
        attachedQuoteDocsCount: hasSubmittedQuote
            ? bidLines
            : inv.attachedQuoteDocsCount,
        quoteSubmittedAt: hasSubmittedQuote && bid?['submittedAt'] != null
            ? DateTime.tryParse(bid!['submittedAt'].toString())
            : inv.quoteSubmittedAt,
      );
    }).toList();

    return tender.copyWith(
      projectTitle: title,
      projectDistrict: district,
      invitations: enrichedInvitations,
    );
  }

  @override
  Future<ProjectTender> issueAddendum({
    required String tenderId,
    required String notes,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.ownerTenderAddenda(tenderId),
        data: {'noteText': notes, 'notes': notes},
      );
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('tenderRoundId') &&
          !data.containsKey('roundReference')) {
        return _mapTenderRound(data);
      }
      return ProjectTender.fromJson(data);
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<ProjectTender> cancelInvitation({
    required String tenderId,
    required String invitationId,
    required String reason,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.ownerInvitationCancel(tenderId, invitationId),
        data: {'reason': reason},
      );
      final data = response.data as Map<String, dynamic>;
      return data.containsKey('roundReference')
          ? ProjectTender.fromJson(data)
          : _mapTenderRound(data);
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<ProjectTender> cancelTender({
    required String tenderId,
    required String reason,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.ownerTenderCancel(tenderId),
        data: {'reason': reason},
      );
      return _mapTenderRound(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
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
    final roundId = (json['tenderRoundId'] ?? json['id'] ?? fallback?.id ?? '')
        .toString();
    final projectId = (json['projectId'] ?? fallback?.projectId ?? '')
        .toString();
    final mode = (json['mode'] ?? json['kind'] ?? '').toString();
    final isDirect = mode == 'DirectQuotation' || (fallback?.isDirect ?? false);

    final fallbackByOrg = <String, TenderInvitation>{
      for (final inv in fallback?.invitations ?? const <TenderInvitation>[])
        inv.contractorId: inv,
    };

    final rawInvites = invitationsJson ?? (json['invitations'] as List?);
    final mappedInvitations = rawInvites != null
        ? rawInvites
              .whereType<Map<String, dynamic>>()
              .map((item) {
                final orgId =
                    (item['organisationId'] ??
                            item['orgId'] ??
                            item['contractorId'] ??
                            '')
                        .toString();
                final fb = fallbackByOrg[orgId];
                final parsed = TenderInvitation.fromJson(item);
                return TenderInvitation(
                  id: parsed.id.isNotEmpty ? parsed.id : (fb?.id ?? ''),
                  tenderId: parsed.tenderId.isNotEmpty
                      ? parsed.tenderId
                      : roundId,
                  projectId: parsed.projectId.isNotEmpty
                      ? parsed.projectId
                      : projectId,
                  contractorId: parsed.contractorId.isNotEmpty
                      ? parsed.contractorId
                      : orgId,
                  contractorName: parsed.contractorName.isNotEmpty
                      ? parsed.contractorName
                      : (fb?.contractorName ?? 'CIDA Contractor'),
                  contractorLogo: parsed.contractorLogo.isNotEmpty
                      ? parsed.contractorLogo
                      : (fb?.contractorLogo ??
                            'assets/images/phase1/contractor_logo.png'),
                  contractorGrade: parsed.contractorGrade.isNotEmpty
                      ? parsed.contractorGrade
                      : (fb?.contractorGrade ?? 'CIDA'),
                  status: parsed.status != TenderInvitationStatus.invited
                      ? parsed.status
                      : _parseInvitationStatus(
                          (item['status'] ?? 'Invited').toString(),
                        ),
                  invitedAt: fb?.invitedAt ?? parsed.invitedAt,
                  declineReason:
                      parsed.declineReason ?? item['explanation']?.toString(),
                  quotationId:
                      parsed.quotationId ??
                      item['submittedQuotationId']?.toString(),
                  quotedAmountMinorUnits: parsed.quotedAmountMinorUnits,
                );
              })
              .where(
                (inv) =>
                    roundId.isEmpty ||
                    inv.tenderId.isEmpty ||
                    inv.tenderId == roundId,
              )
              .toList()
        : (fallback?.invitations ?? const <TenderInvitation>[]);

    final sharedIds =
        (json['sharedAttachmentIds'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        fallback?.sharedAttachmentIds ??
        const <String>[];
    final sharedNames =
        (json['sharedAttachmentNames'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        fallback?.sharedAttachmentNames ??
        const <String>[];

    final parsedCreatedAt = json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt'].toString())
        : null;
    final parsedSubmissionDeadlineAt = json['submissionDeadlineAt'] != null
        ? DateTime.tryParse(json['submissionDeadlineAt'].toString())
        : (json['expiresAt'] != null
              ? DateTime.tryParse(json['expiresAt'].toString())
              : null);
    final parsedAwardClosesAt = json['awardClosesAt'] != null
        ? DateTime.tryParse(json['awardClosesAt'].toString())
        : null;
    final submissionWindowDays =
        (json['submissionWindowDays'] as num?)?.toInt() ??
        fallback?.submissionDeadlineDays ??
        7;
    final awardWindowDays =
        (json['awardWindowDays'] as num?)?.toInt() ??
        (json['acceptanceValidityDays'] as num?)?.toInt() ??
        fallback?.awardWindowDays ??
        10;

    return ProjectTender(
      id: roundId,
      projectId: projectId,
      projectTitle:
          (json['projectTitle'] ?? fallback?.projectTitle ?? 'Project Tender')
              .toString(),
      projectDistrict:
          (json['projectDistrict'] ?? fallback?.projectDistrict ?? 'Colombo')
              .toString(),
      isDirect: isDirect,
      roundReference: isDirect
          ? 'Direct Quotation Request'
          : 'Round 1 — Private Tender',
      status: (json['status'] ?? 'Open').toString(),
      addendumVersion:
          (json['scopeVersion'] as num?)?.toInt() ??
          (json['addendumVersion'] as num?)?.toInt() ??
          fallback?.addendumVersion ??
          1,
      targetBudgetDisclosed: json['targetBudgetDisclosed'] as bool? ?? false,
      submissionDeadlineDays: submissionWindowDays,
      awardWindowDays: awardWindowDays,
      submissionDeadlineAt:
          parsedSubmissionDeadlineAt ?? fallback?.submissionDeadlineAt,
      awardClosesAt: parsedAwardClosesAt ?? fallback?.awardClosesAt,
      sharedAttachmentIds: sharedIds,
      sharedAttachmentNames: sharedNames,
      invitations: mappedInvitations,
      createdAt: parsedCreatedAt ?? fallback?.createdAt ?? now,
      updatedAt: now,
      hasAgreement: json['hasAgreement'] as bool? ?? fallback?.hasAgreement ?? false,
    );
  }

  TenderInvitationStatus _parseInvitationStatus(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'accepted':
        return TenderInvitationStatus.accepted;
      case 'quotesubmitted':
      case 'quote_submitted':
      case 'submitted':
        return TenderInvitationStatus.quoteSubmitted;
      case 'awarded':
        return TenderInvitationStatus.awarded;
      case 'notselected':
      case 'not_selected':
        return TenderInvitationStatus.notSelected;
      case 'expired':
        return TenderInvitationStatus.expired;
      case 'declined':
        return TenderInvitationStatus.declined;
      case 'cancelled':
      case 'canceled':
        return TenderInvitationStatus.cancelled;
      default:
        return TenderInvitationStatus.invited;
    }
  }
}
