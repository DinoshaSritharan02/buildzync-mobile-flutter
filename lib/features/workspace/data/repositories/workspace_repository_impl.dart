import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/problem_details.dart';
import '../../domain/models/active_project_models.dart';
import '../../domain/models/app_notification_item.dart';
import '../../domain/models/digital_handover_package.dart';
import '../../domain/models/document_comment.dart';
import '../../domain/models/document_revision.dart';
import '../../domain/models/external_payment_record.dart';
import '../../domain/models/owner_decision_item.dart';
import '../../domain/models/owner_finance_summary.dart';
import '../../domain/models/project_chat_message.dart';
import '../../domain/models/project_chat_thread.dart';
import '../../domain/models/project_claim.dart';
import '../../domain/models/project_document.dart';
import '../../domain/models/project_variation.dart';
import '../../domain/models/published_evidence_revision.dart';
import '../../domain/models/published_revision_notification.dart';
import '../../domain/models/rectification_history_entry.dart';
import '../../domain/repositories/i_workspace_repository.dart';

/// Production HTTP implementation of [IWorkspaceRepository] backed by BuildZync PostgreSQL APIs.
class WorkspaceRepositoryImpl implements IWorkspaceRepository {
  final Dio _dio;
  final Dio? _directHttpClient;
  final Map<String, Future<Map<String, dynamic>>> _inFlightSnapshots = {};
  final Map<String, ({DateTime fetchedAt, Map<String, dynamic> data})> _snapshotCache = {};
  static const Duration _snapshotCacheTtl = Duration(seconds: 3);

  WorkspaceRepositoryImpl(this._dio, [this._directHttpClient]);

  void _invalidateProjectSnapshot(String projectId) {
    _snapshotCache.remove(projectId);
    _inFlightSnapshots.remove(projectId);
  }

  Future<Map<String, dynamic>> _fetchWorkspaceSnapshot(
    String projectId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = _snapshotCache[projectId];
      if (cached != null && DateTime.now().difference(cached.fetchedAt) < _snapshotCacheTtl) {
        return cached.data;
      }
      final existing = _inFlightSnapshots[projectId];
      if (existing != null) {
        return existing;
      }
    }

    Future<Map<String, dynamic>> load() async {
      try {
        final res = await _dio.get('${ApiEndpoints.apiVersion}/owner/projects/$projectId/workspace');
        final data = Map<String, dynamic>.from(res.data as Map);
        _snapshotCache[projectId] = (fetchedAt: DateTime.now(), data: data);
        return data;
      } on DioException catch (e) {
        throw _mapError(e);
      } finally {
        _inFlightSnapshots.remove(projectId);
      }
    }

    final future = load();
    _inFlightSnapshots[projectId] = future;
    return future;
  }

  /// List Owner's projects across Draft, Tender, Active, Handover, and Completed states.
  Future<List<ActiveProjectModel>> listOwnerProjects() async {
    try {
      final res = await _dio.get('${ApiEndpoints.apiVersion}/owner/projects');
      final data = res.data as Map<String, dynamic>? ?? const {};
      final items = (data['items'] as List? ?? const []).whereType<Map<String, dynamic>>();
      return items.map(_mapProjectSummary).toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ActiveProjectModel> getActiveProject(String projectId) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final p = Map<String, dynamic>.from(snapshot['project'] as Map);
    final milestones = (snapshot['milestones'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(_mapMilestone)
        .toList();
    final notifications = (snapshot['notifications'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((n) => ActiveProjectNotice(
              id: n['id']?.toString() ?? '',
              title: n['title']?.toString() ?? '',
              message: n['body']?.toString() ?? '',
              category: n['category']?.toString() ?? 'General',
              timestamp: DateTime.tryParse(n['createdAt']?.toString() ?? '') ?? DateTime.now(),
            ))
        .toList();

    return _mapProjectSummary(p).copyWith(milestones: milestones, notices: notifications);
  }

  @override
  Future<List<ActiveMilestoneModel>> getMilestones(String projectId) async {
    final project = await getActiveProject(projectId);
    return project.milestones;
  }

  @override
  Future<ActiveTaskModel> getTaskDetail(String projectId, String taskId) async {
    final milestones = await getMilestones(projectId);
    for (final m in milestones) {
      for (final t in m.tasks) {
        if (t.id == taskId) return t;
      }
    }
    throw const NotFoundException('Task not found or not yet published to Owner.');
  }

  @override
  Future<List<ActiveProjectNotice>> getProjectNotices(String projectId) async {
    final project = await getActiveProject(projectId);
    return project.notices;
  }

  @override
  Future<ActiveMilestoneModel> getMilestoneDetail(String projectId, String milestoneId) async {
    final milestones = await getMilestones(projectId);
    return milestones.firstWhere(
      (m) => m.id == milestoneId,
      orElse: () => throw const NotFoundException('Milestone not found.'),
    );
  }

  @override
  Future<ActiveTaskModel> acceptTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  }) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/tasks/$taskId/accept',
        data: {'version': version},
      );
      _invalidateProjectSnapshot(projectId);
      return await getTaskDetail(projectId, taskId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ActiveTaskModel> flagTaskIssue({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required String issueNote,
    required String issueTitle,
  }) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/tasks/$taskId/flag-issue',
        data: {'version': version, 'issueNote': issueNote, 'issueTitle': issueTitle},
      );
      _invalidateProjectSnapshot(projectId);
      return await getTaskDetail(projectId, taskId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  }) async {
    try {
      await _dio.post('${ApiEndpoints.apiVersion}/owner/projects/$projectId/milestones/$milestoneId/accept-quality');
      _invalidateProjectSnapshot(projectId);
      return await getMilestoneDetail(projectId, milestoneId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ActiveMilestoneModel> rejectMilestoneQuality({
    required String projectId,
    required String milestoneId,
    required String reason,
  }) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/milestones/$milestoneId/reject-quality',
        data: {'reason': reason},
      );
      _invalidateProjectSnapshot(projectId);
      return await getMilestoneDetail(projectId, milestoneId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<AiPhotoCheckModel> runMilestoneVisualPrecheck({
    required String projectId,
    required String milestoneId,
    String? stageHint,
    List<String>? photoAssetIds,
  }) async {
    try {
      final res = await _dio.post(
        ApiEndpoints.ownerMilestoneVisualPrecheck(projectId, milestoneId),
        data: {
          'stageHint': ?stageHint,
          'photoAssetIds': ?photoAssetIds,
        },
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      return _mapAiCheck(data) ??
          const AiPhotoCheckModel(
            readinessScore: 0,
            summary: 'AI visual check did not return any inspection items.',
            checkItems: [],
          );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<RectificationHistoryEntry>> getTaskRectificationHistory({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) async {
    try {
      final res = await _dio.get(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/tasks/$taskId/rectification-history',
      );
      final raw = ((res.data as Map)['items'] as List? ?? const []).whereType<Map<String, dynamic>>();
      return raw.map((e) {
        final typeStr = e['eventType']?.toString() ?? 'originalPublished';
        final eventType = RectificationEventType.values.firstWhere(
          (v) => v.name.toLowerCase() == typeStr.toLowerCase(),
          orElse: () => RectificationEventType.originalPublished,
        );
        return RectificationHistoryEntry(
          id: e['id']?.toString() ?? '',
          taskId: e['taskId']?.toString() ?? taskId,
          eventType: eventType,
          timestamp: DateTime.tryParse(e['timestamp']?.toString() ?? '') ?? DateTime.now(),
          version: (e['version'] as num?)?.toInt() ?? 1,
          actorRole: e['actorRole']?.toString() ?? 'Contractor PM',
          note: e['note']?.toString(),
          photoUrls: (e['photoUrls'] as List? ?? const []).map((p) => p.toString()).toList(),
          status: e['status']?.toString(),
          isOwnerAction: e['isOwnerAction'] == true,
          safeSummary: e['safeSummary']?.toString(),
        );
      }).toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<PublishedEvidenceRevision>> getTaskEvidenceRevisions({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) async {
    try {
      final res = await _dio.get(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/tasks/$taskId/evidence-revisions',
      );
      final raw = ((res.data as Map)['items'] as List? ?? const []).whereType<Map<String, dynamic>>();
      return raw.map((e) {
        return PublishedEvidenceRevision(
          id: e['id']?.toString() ?? '',
          taskId: e['taskId']?.toString() ?? taskId,
          revisionNumber: (e['revisionNumber'] as num?)?.toInt() ?? 1,
          publishedAt: DateTime.tryParse(e['publishedAt']?.toString() ?? '') ?? DateTime.now(),
          publishedBy: e['publishedBy']?.toString() ?? 'Contractor PM',
          description: e['description']?.toString(),
          photoUrls: (e['photoUrls'] as List? ?? const []).map((p) => p.toString()).toList(),
          status: e['status']?.toString() ?? 'CurrentPublished',
          isCurrent: e['isCurrent'] == true,
          defectNoteAtRevision: e['defectNoteAtRevision']?.toString(),
        );
      }).toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<PublishedRevisionNotification>> getRevisionNotifications(String projectId) async {
    try {
      final res = await _dio.get(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/notifications/revisions',
      );
      final raw = ((res.data as Map)['items'] as List? ?? const []).whereType<Map<String, dynamic>>();
      return raw.map(_mapRevisionNotification).toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<PublishedRevisionNotification> markNotificationAsRead({
    required String projectId,
    required String notificationId,
  }) async {
    try {
      final res = await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/notifications/revisions/$notificationId/read',
      );
      return _mapRevisionNotification(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ActiveTaskModel> reinspectTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required bool accept,
    String? furtherIssueNote,
  }) async {
    if (accept) {
      return acceptTaskWork(projectId: projectId, milestoneId: milestoneId, taskId: taskId, version: version);
    }
    return flagTaskIssue(
      projectId: projectId,
      milestoneId: milestoneId,
      taskId: taskId,
      version: version,
      issueNote: furtherIssueNote ?? 'Further rectification required.',
      issueTitle: 'Reinspection Issue',
    );
  }

  @override
  Future<List<ProjectDocument>> getProjectDocuments(String projectId, {String? category}) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final raw = (snapshot['documents'] as List? ?? const []).whereType<Map<String, dynamic>>();
    final docs = raw.map((d) {
      final revLabel = d['currentRevision']?.toString() ?? 'v1.0';
      final explicitRev = (d['currentRevisionNumber'] as num?)?.toInt();
      final match = RegExp(r'(\d+)').firstMatch(revLabel);
      final parsedRev = explicitRev ?? (match != null ? int.tryParse(match.group(1)!) ?? 1 : 1);
      final mimeType = d['mimeType']?.toString() ?? '';
      final rawFileType = d['fileType']?.toString() ??
          (mimeType.toLowerCase().startsWith('image/') ? 'IMAGE' : 'PDF');
      final rawFileSize = d['fileSize']?.toString();
      final resolvedFileSize = (rawFileSize != null && rawFileSize.trim().isNotEmpty)
          ? rawFileSize
          : '1.0 MB';
      final upperType = rawFileType.toUpperCase();
      final resolvedPreviewType = mimeType.toLowerCase().startsWith('image/') ||
              upperType == 'IMAGE' ||
              upperType == 'PNG' ||
              upperType == 'JPG' ||
              upperType == 'JPEG' ||
              upperType == 'WEBP'
          ? 'image'
          : (upperType == 'DWG' || upperType == 'DXF' || upperType == 'RVT' || upperType == 'IFC')
              ? 'unsupported'
              : 'pdf';
      return ProjectDocument(
        id: d['id']?.toString() ?? '',
        projectId: projectId,
        title: d['title']?.toString() ?? '',
        category: d['category']?.toString() ?? 'General',
        documentCode: d['docCode']?.toString() ?? '',
        currentRevisionNumber: parsedRev > 0 ? parsedRev : 1,
        currentVersionLabel: revLabel,
        status: 'CurrentPublished',
        publishedToOwner: true,
        requiresAcknowledgment: d['requiresOwnerAcknowledgement'] == true,
        isAcknowledged: d['acknowledgedByOwnerAt'] != null,
        publishedAt: DateTime.tryParse(d['updatedAt']?.toString() ?? '') ?? DateTime.now(),
        uploaderRole: 'Contractor PM',
        fileType: rawFileType,
        fileSize: resolvedFileSize,
        isDownloadPermitted: true,
        previewType: resolvedPreviewType,
      );
      });
    return category == null || category == 'All'
        ? docs.toList()
        : docs.where((d) => d.category == category).toList();
  }

  @override
  Future<ProjectDocument> getDocumentDetail(String projectId, String documentId) async {
    final docs = await getProjectDocuments(projectId);
    return docs.firstWhere((d) => d.id == documentId, orElse: () => throw const NotFoundException('Document not found.'));
  }

  @override
  Future<List<DocumentRevision>> getDocumentRevisions(String projectId, String documentId) async {
    try {
      final res = await _dio.get(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/documents/$documentId/revision-history',
      );
      final raw = ((res.data as Map)['items'] as List? ?? const []).whereType<Map<String, dynamic>>();
      return raw
          .map((r) => DocumentRevision(
                id: r['id']?.toString() ?? '',
                documentId: r['documentId']?.toString() ?? documentId,
                revisionNumber: (r['revisionNumber'] as num?)?.toInt() ?? 1,
                versionLabel: r['versionLabel']?.toString() ?? 'Rev-01',
                publishedAt: DateTime.tryParse(r['publishedAt']?.toString() ?? '') ?? DateTime.now(),
                publishedBy: r['publishedBy']?.toString() ?? 'Contractor PM',
                revisionNotes: r['revisionNotes']?.toString() ?? '',
                status: r['status']?.toString() ?? 'CurrentPublished',
                publishedToOwner: r['publishedToOwner'] != false,
                isCurrent: r['isCurrent'] == true,
                requiresAcknowledgment: r['requiresAcknowledgment'] == true,
                isAcknowledged: r['isAcknowledged'] == true,
                acknowledgedAt: DateTime.tryParse(r['acknowledgedAt']?.toString() ?? ''),
                fileUrl: r['fileUrl']?.toString(),
                fileType: r['fileType']?.toString() ?? 'PDF',
                fileSize: r['fileSize']?.toString() ?? '1.0 KB',
                pageCount: (r['pageCount'] as num?)?.toInt() ?? 1,
              ))
          .toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<DocumentComment>> getDocumentComments(String projectId, String documentId) async {
    try {
      final res = await _dio.get(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/documents/$documentId/comments',
      );
      final raw = ((res.data as Map)['items'] as List? ?? const []).whereType<Map<String, dynamic>>();
      return raw.map(_mapDocumentComment).toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<DocumentComment> submitDocumentComment({
    required String projectId,
    required String documentId,
    required String comment,
    int? revisionNumber,
  }) async {
    try {
      String? targetRevisionId;
      if (revisionNumber != null) {
        final revs = await getDocumentRevisions(projectId, documentId);
        for (final r in revs) {
          if (r.revisionNumber == revisionNumber) {
            targetRevisionId = r.id;
            break;
          }
        }
      }
      final res = await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/documents/$documentId/comments',
        data: {
          'comment': comment,
          'documentRevisionId': targetRevisionId,
        },
      );
      return _mapDocumentComment(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ProjectDocument> acknowledgeDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
  }) async {
    try {
      final revs = await getDocumentRevisions(projectId, documentId);
      final target = revs.firstWhere(
        (r) => r.revisionNumber == revisionNumber,
        orElse: () => revs.firstWhere(
          (r) => r.isCurrent,
          orElse: () => throw const NotFoundException('Document revision not found.'),
        ),
      );
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/documents/$documentId/revisions/${target.id}/acknowledge',
      );
      _invalidateProjectSnapshot(projectId);
      return await getDocumentDetail(projectId, documentId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<String> downloadDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
    String? targetDirectoryPath,
  }) async {
    try {
      final revs = await getDocumentRevisions(projectId, documentId);
      final target = revs.firstWhere(
        (r) => r.revisionNumber == revisionNumber,
        orElse: () => revs.firstWhere(
          (r) => r.isCurrent,
          orElse: () => throw const NotFoundException('Document revision not found.'),
        ),
      );
      final res = await _dio.get(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/documents/$documentId/revisions/${target.id}/download',
      );
      final body = Map<String, dynamic>.from(res.data as Map);
      final fileName = body['fileName']?.toString() ?? 'document_$documentId.pdf';
      final downloadUrl = body['downloadUrl']?.toString();
      final contentB64 = body['contentBase64']?.toString();
      final dir = targetDirectoryPath ?? Directory.systemTemp.path;
      final outFile = File('$dir${Platform.pathSeparator}$fileName');

      List<int>? downloadedBytes;
      if (downloadUrl != null && downloadUrl.isNotEmpty) {
        try {
          final isExternal = downloadUrl.startsWith('http://') ||
              downloadUrl.startsWith('https://');
          final client = isExternal ? (_directHttpClient ?? Dio()) : _dio;
          final fileRes = await client.get<List<int>>(
            downloadUrl,
            options: Options(responseType: ResponseType.bytes),
          );
          if (fileRes.data != null && fileRes.data!.isNotEmpty) {
            downloadedBytes = fileRes.data!;
          }
        } catch (_) {
          // Fall back cleanly to inline base64 payload when offline/test stub
        }
      }

      if (downloadedBytes != null && downloadedBytes.isNotEmpty) {
        await outFile.writeAsBytes(downloadedBytes);
      } else if (contentB64 != null && contentB64.isNotEmpty) {
        await outFile.writeAsBytes(base64Decode(contentB64));
      }
      return outFile.path;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<OwnerFinanceSummary> getFinanceSummary(String projectId) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final p = Map<String, dynamic>.from(snapshot['project'] as Map);
    final variations = (snapshot['variations'] as List? ?? const []).whereType<Map<String, dynamic>>();
    final payments = (snapshot['payments'] as List? ?? const []).whereType<Map<String, dynamic>>();

    final approvedVarCents = variations
        .where((v) => v['appliedToContract'] == true || v['status'] == 'Approved')
        .fold<int>(0, (sum, v) => sum + ((v['costImpactMinorUnits'] as num?)?.toInt() ?? 0));
    final pendingPayCents = payments
        .where((r) => r['pmVerificationStatus'] != 'Verified' && r['pmVerificationStatus'] != 'Disputed')
        .fold<int>(0, (sum, r) => sum + ((r['amountPaidMinorUnits'] as num?)?.toInt() ?? 0));

    final contractMinor = (p['contractAmountMinorUnits'] as num?)?.toInt() ?? 0;
    final explicitBaseline = (p['baselineBudgetMinorUnits'] as num?)?.toInt();
    final baselineMinor = explicitBaseline ??
        (contractMinor >= approvedVarCents ? contractMinor - approvedVarCents : contractMinor);

    return OwnerFinanceSummary(
      projectId: projectId,
      baselineContractCents: baselineMinor,
      approvedVariationsCents: approvedVarCents,
      verifiedPaidTotalCents: (p['paidAmountMinorUnits'] as num?)?.toInt() ?? 0,
      paymentSentPendingCents: pendingPayCents,
    );
  }

  @override
  Future<List<ProjectClaim>> getProjectClaims(String projectId, {ClaimStatus? statusFilter}) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final raw = (snapshot['claims'] as List? ?? const []).whereType<Map<String, dynamic>>();
    final mapped = raw.map(_mapClaim).toList();
    return statusFilter == null ? mapped : mapped.where((c) => c.status == statusFilter).toList();
  }

  @override
  Future<ProjectClaim> getClaimDetail(String projectId, String claimId) async {
    final claims = await getProjectClaims(projectId);
    return claims.firstWhere((c) => c.id == claimId, orElse: () => throw const NotFoundException('Claim not found.'));
  }

  @override
  Future<ProjectClaim> approveClaim({required String projectId, required String claimId, required int version}) async {
    await _dio.post('${ApiEndpoints.apiVersion}/owner/projects/$projectId/claims/$claimId/approve');
    _invalidateProjectSnapshot(projectId);
    return await getClaimDetail(projectId, claimId);
  }

  @override
  Future<ProjectClaim> rejectClaim({required String projectId, required String claimId, required int version, required String reason}) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/claims/$claimId/reject',
        data: {'reason': reason, 'rejectionReason': reason},
      );
      _invalidateProjectSnapshot(projectId);
      return await getClaimDetail(projectId, claimId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ExternalPaymentRecord> recordExternalPaymentSent({
    required String projectId,
    required String claimId,
    required int amountSentCents,
    required String paymentMethod,
    required String referenceNumber,
    String? bankName,
    DateTime? paymentDate,
    String? receiptDocumentName,
    String? receiptAssetPath,
    String? slipFileAssetId,
    String? receiptMimeType,
  }) async {
    final cleanRef = referenceNumber.trim();
    final res = await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/projects/$projectId/payments',
      data: {
        'claimId': claimId,
        'paymentRef': cleanRef,
        'paymentMethod': paymentMethod,
        'bankName': (bankName != null && bankName.trim().isNotEmpty)
            ? bankName.trim()
            : paymentMethod,
        'amountPaidMinorUnits': amountSentCents,
        'paymentDate': (paymentDate ?? DateTime.now()).toIso8601String().split('T').first,
        if (slipFileAssetId != null && slipFileAssetId.isNotEmpty)
          'slipFileAssetId': slipFileAssetId,
        if (receiptAssetPath != null &&
            receiptAssetPath.isNotEmpty &&
            !receiptAssetPath.startsWith('file://'))
          'slipImageUrl': receiptAssetPath,
        if (receiptDocumentName != null && receiptDocumentName.isNotEmpty)
          'receiptFileName': receiptDocumentName,
        if (receiptMimeType != null && receiptMimeType.isNotEmpty)
          'receiptMimeType': receiptMimeType,
        if (receiptDocumentName != null && receiptDocumentName.isNotEmpty)
          'notes': receiptDocumentName,
      },
    );
    _invalidateProjectSnapshot(projectId);
    return _mapPayment(Map<String, dynamic>.from(res.data as Map));
  }

  @override
  Future<List<ExternalPaymentRecord>> getPaymentHistory(String projectId, {String? claimId}) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final raw = (snapshot['payments'] as List? ?? const []).whereType<Map<String, dynamic>>();
    final all = raw.map(_mapPayment).toList();
    return claimId == null ? all : all.where((p) => p.claimId == claimId).toList();
  }

  @override
  Future<List<ProjectVariation>> getProjectVariations(String projectId, {VariationStatus? statusFilter}) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final raw = (snapshot['variations'] as List? ?? const []).whereType<Map<String, dynamic>>();
    final all = raw.map(_mapVariation).toList();
    return statusFilter == null ? all : all.where((v) => v.status == statusFilter).toList();
  }

  @override
  Future<ProjectVariation> getVariationDetail(String projectId, String variationId) async {
    final all = await getProjectVariations(projectId);
    return all.firstWhere((v) => v.id == variationId, orElse: () => throw const NotFoundException('Variation not found.'));
  }

  @override
  Future<ProjectVariation> submitScopeChangeRequest({
    required String projectId,
    required String title,
    required String workItem,
    required String description,
    required String reason,
    int? estimatedCostCents,
    int? estimatedDays,
    String? originalScope,
    String? proposedScope,
    String? supportingAttachmentName,
    String? supportingAttachmentPath,
  }) async {
    try {
      final res = await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/variations/scope-change',
        data: {
          'title': title,
          'workItem': workItem,
          'description': description,
          'reason': reason,
          'desiredScheduleShiftDays': estimatedDays ?? 0,
        },
      );
      _invalidateProjectSnapshot(projectId);
      return _mapVariation(Map<String, dynamic>.from(res.data as Map));
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ProjectVariation> approveVariation({required String projectId, required String variationId, required int version}) async {
    await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/projects/$projectId/variations/$variationId/decide',
      data: {'approved': true},
    );
    _invalidateProjectSnapshot(projectId);
    return await getVariationDetail(projectId, variationId);
  }

  @override
  Future<ProjectVariation> rejectVariation({required String projectId, required String variationId, required int version, required String reason}) async {
    await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/projects/$projectId/variations/$variationId/decide',
      data: {'approved': false, 'reason': reason},
    );
    _invalidateProjectSnapshot(projectId);
    return await getVariationDetail(projectId, variationId);
  }

  @override
  Future<ProjectVariation> requestVariationClarification({required String projectId, required String variationId, required int version, required String clarificationNote}) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/variations/$variationId/clarify',
        data: {'clarificationNote': clarificationNote},
      );
      _invalidateProjectSnapshot(projectId);
      return await getVariationDetail(projectId, variationId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ProjectVariation> withdrawVariationRequest({required String projectId, required String variationId, required int version}) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/variations/$variationId/withdraw',
      );
      _invalidateProjectSnapshot(projectId);
      return await getVariationDetail(projectId, variationId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ContractImpactProjection> getContractImpactProjection(String projectId, {String? variationId}) async {
    final finance = await getFinanceSummary(projectId);
    final subject = variationId != null ? await getVariationDetail(projectId, variationId) : null;
    final proposedCents = subject?.assessedCostImpactCents ?? 0;
    return ContractImpactProjection(
      originalContractCents: finance.baselineContractCents,
      alreadyApprovedAdjustmentsCents: finance.approvedVariationsCents,
      currentApprovedTotalCents: finance.totalAuthorizedBudgetCents,
      proposedCostImpactCents: proposedCents,
      projectedTotalCents: finance.totalAuthorizedBudgetCents + proposedCents,
      currentDurationDays: 270,
      proposedScheduleDays: subject?.assessedScheduleDays ?? 0,
      projectedDurationDays: 270 + (subject?.assessedScheduleDays ?? 0),
    );
  }

  @override
  Future<List<OwnerDecisionItem>> getProjectDecisions(String projectId, {DecisionStatus? statusFilter}) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final raw = (snapshot['decisions'] as List? ?? const []).whereType<Map<String, dynamic>>();
    final items = raw.map((entry) {
      final d = Map<String, dynamic>.from(entry['decision'] as Map);
      final opts = (entry['options'] as List? ?? const []).whereType<Map<String, dynamic>>();
      final decisionTypeRaw = d['decisionType']?.toString().toLowerCase() ?? '';
      final categoryRaw = d['category']?.toString() ?? 'Finishes';
      final hasCuratedChoices = opts.length >= 2 && decisionTypeRaw != 'materialadvance';
      final decisionType = (!hasCuratedChoices &&
              (decisionTypeRaw == 'materialadvance' ||
                  decisionTypeRaw == 'standardmaterialspec' ||
                  categoryRaw.toLowerCase().contains('advance') ||
                  categoryRaw.toLowerCase().contains('material')))
          ? DecisionType.standardMaterialSpec
          : DecisionType.curatedFinishPackage;
      return OwnerDecisionItem(
        id: d['id']?.toString() ?? '',
        projectId: projectId,
        title: d['title']?.toString() ?? '',
        workItem: d['decisionCode']?.toString() ?? '',
        category: categoryRaw,
        decisionType: decisionType,
        status: _mapDecisionStatus(d['status']?.toString()),
        version: (d['rowVersion'] as num?)?.toInt() ?? 1,
        dueDate: DateTime.tryParse(d['dueDate']?.toString() ?? '') ?? DateTime.now(),
        createdAt: DateTime.tryParse(d['createdAt']?.toString() ?? '') ?? DateTime.now(),
        contractorContext: d['description']?.toString() ?? '',
        selectedOptionId: d['selectedOptionId']?.toString(),
        ownerSelectionNotes: d['ownerChoiceNote']?.toString(),
        rejectionReason: d['status']?.toString().toLowerCase() == 'rejected'
            ? d['ownerChoiceNote']?.toString()
            : null,
        standardSpecDescription: d['standardSpecDescription']?.toString(),
        productReference: d['productReference']?.toString(),
        technicalComplianceNotes: d['technicalComplianceNotes']?.toString(),
        linkedClaimId: entry['linkedClaimId']?.toString(),
        linkedClaimStatus: entry['linkedClaimStatus']?.toString(),
        linkedClaimAmountCents:
            (entry['linkedClaimAmountMinorUnits'] as num?)?.toInt(),
        requiresAdvancePayment: d['requiresAdvancePayment'] == true,
        advanceAmountCents: (d['advanceAmountMinorUnits'] as num?)?.toInt() ?? 0,
        advanceReferenceNumber: d['advanceReferenceNumber']?.toString(),
        advanceDateSent: DateTime.tryParse(d['advanceDateSent']?.toString() ?? ''),
        advanceReceiptName: d['advanceReceiptName']?.toString(),
        contractorBankVerified: d['contractorBankVerified'] == true,
        contractorReceiptNumber: d['contractorReceiptNumber']?.toString(),
        options: opts
            .map((o) {
              final supplier = o['supplierName']?.toString().trim() ?? '';
              final desc = o['description']?.toString().trim() ?? '';
              final combinedDetails = supplier.isNotEmpty
                  ? (desc.isNotEmpty ? 'Supplier: $supplier · $desc' : 'Supplier: $supplier')
                  : desc;
              final rawImg = o['imageUrl']?.toString().trim() ?? '';
              final cleanImg = (rawImg.isNotEmpty &&
                      rawImg != '/assets/images/material-sample.jpg')
                  ? rawImg
                  : null;
              return DecisionOption(
                id: o['id']?.toString() ?? '',
                name: o['optionName']?.toString() ?? '',
                brand: o['brand']?.toString() ?? '',
                details: combinedDetails,
                unitPriceCents: (o['unitPriceMinorUnits'] as num?)?.toInt() ??
                    (o['allowanceMinorUnits'] as num?)?.toInt() ??
                    (o['unitCostImpactMinorUnits'] as num?)?.toInt() ??
                    0,
                costVarianceCents: (o['unitCostImpactMinorUnits'] as num?)?.toInt() ?? 0,
                isRecommended: o['isRecommended'] == true,
                imageUrl: cleanImg,
              );
            })
            .toList(),
      );
    }).toList();
    return statusFilter == null ? items : items.where((i) => i.status == statusFilter).toList();
  }

  @override
  Future<OwnerDecisionItem> getDecisionDetail(String projectId, String decisionId) async {
    final all = await getProjectDecisions(projectId);
    return all.firstWhere((d) => d.id == decisionId, orElse: () => throw const NotFoundException('Decision not found.'));
  }

  @override
  Future<OwnerDecisionItem> selectDecisionOption({
    required String projectId,
    required String decisionId,
    required int version,
    required String optionId,
    String? notes,
  }) async {
    await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/projects/$projectId/decisions/$decisionId/select',
      data: {'selectedOptionId': optionId, 'choiceNote': notes},
    );
    _invalidateProjectSnapshot(projectId);
    return await getDecisionDetail(projectId, decisionId);
  }

  @override
  Future<OwnerDecisionItem> rejectDecisionOptions({required String projectId, required String decisionId, required int version, required String reason}) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/decisions/$decisionId/reject',
        data: {'reason': reason, 'rejectionReason': reason},
      );
      _invalidateProjectSnapshot(projectId);
      return await getDecisionDetail(projectId, decisionId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<OwnerDecisionItem> decideStandardMaterial({required String projectId, required String decisionId, required int version, required bool approve, String? notes, String? rejectionReason}) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/decisions/$decisionId/material-decision',
        data: {
          'approved': approve,
          'notes': notes,
          'reason': rejectionReason,
        },
      );
      _invalidateProjectSnapshot(projectId);
      return await getDecisionDetail(projectId, decisionId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<OwnerDecisionItem> recordMaterialAdvancePaymentSent({required String projectId, required String decisionId, required int version, required int amountCents, required String referenceNumber, required DateTime dateSent, String? receiptName, String? note}) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/decisions/$decisionId/advance-remittance',
        data: {
          'referenceNumber': referenceNumber,
          'receiptName': receiptName,
          'amountMinorUnits': amountCents,
        },
      );
      _invalidateProjectSnapshot(projectId);
      return await getDecisionDetail(projectId, decisionId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<ProjectChatThread> getProjectChatThread(String projectId) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final threads = (snapshot['chatThreads'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();
    final t = threads.isNotEmpty ? threads.first : const <String, dynamic>{};
    return ProjectChatThread(
      id: t['id']?.toString() ?? 'thr_$projectId',
      projectId: projectId,
      threadType: ProjectThreadType.ownerPm,
      title: 'Project Owner & Contractor PM',
      contractorName: (snapshot['project']?['contractorName'])?.toString() ?? 'Contractor PM',
      contractorRole: 'Lead Project Manager',
      isConfirmedAgreement: true,
      lastMessageAt: DateTime.now(),
      unreadCount: 0,
    );
  }

  @override
  Future<List<ProjectChatMessage>> getChatMessages(String projectId, String threadId, {int limit = 50, String? beforeMessageId}) async {
    final cached = _snapshotCache[projectId];
    final shouldRefresh = cached == null ||
        DateTime.now().difference(cached.fetchedAt) > const Duration(milliseconds: 750);
    final snapshot = await _fetchWorkspaceSnapshot(projectId, forceRefresh: shouldRefresh);
    final ownerUserId = (snapshot['project'] as Map?)?['ownerUserId']?.toString();
    final msgs = (snapshot['chatMessages'] as List? ?? const []).whereType<Map<String, dynamic>>();
    return msgs.map((m) {
      final senderId = m['senderUserId']?.toString() ?? '';
      final roleRaw = (m['senderRole']?.toString() ?? '').toLowerCase();
      final isOwner = roleRaw == 'owner' ||
          roleRaw == 'projectowner' ||
          (ownerUserId != null && ownerUserId.isNotEmpty && senderId == ownerUserId) ||
          (roleRaw.isEmpty && ownerUserId == null && senderId.contains('own'));
      final senderName = (m['senderName']?.toString().trim().isNotEmpty ?? false)
          ? m['senderName'].toString().trim()
          : (isOwner ? 'You' : 'Contractor PM');
      return ProjectChatMessage(
        id: m['id']?.toString() ?? '',
        threadId: m['threadId']?.toString() ?? threadId,
        projectId: projectId,
        senderId: senderId,
        senderName: isOwner ? 'You' : senderName,
        senderRole: isOwner ? ChatSenderRole.owner : ChatSenderRole.contractorPm,
        text: m['bodyText']?.toString() ?? '',
        createdAt: DateTime.tryParse(m['sentAt']?.toString() ?? '') ?? DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<ProjectChatMessage> sendChatMessage({required String projectId, required String threadId, required String text, String? idempotencyKey, List<MessageAttachment>? attachments}) async {
    final res = await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/projects/$projectId/chat/messages',
      data: {'bodyText': text, 'threadId': threadId},
    );
    _invalidateProjectSnapshot(projectId);
    final m = Map<String, dynamic>.from(res.data as Map);
    return ProjectChatMessage(
      id: m['id']?.toString() ?? '',
      threadId: m['threadId']?.toString() ?? threadId,
      projectId: projectId,
      senderId: m['senderUserId']?.toString() ?? '',
      senderName: 'You',
      senderRole: ChatSenderRole.owner,
      text: m['bodyText']?.toString() ?? text,
      createdAt: DateTime.tryParse(m['sentAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  @override
  Future<String> translateChatMessage({required String projectId, required String threadId, required String messageId, required String targetLanguage}) async {
    try {
      final res = await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/chat/translate',
        data: {'messageId': messageId, 'targetLocale': targetLanguage},
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      return data['translatedText']?.toString() ?? '';
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<String> polishDraftForContractor({required String projectId, required String draftText, required String sourceLanguage}) async {
    try {
      final res = await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/projects/$projectId/chat/formalize',
        data: {'draftText': draftText, 'targetLocale': sourceLanguage},
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      return data['formalizedText']?.toString() ?? draftText;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<AppNotificationItem>> getNotifications({String? projectId, bool unreadOnly = false}) async {
    try {
      final res = await _dio.get(ApiEndpoints.ownerNotifications(projectId));
      final raw = ((res.data as Map)['items'] as List? ?? const []).whereType<Map<String, dynamic>>();
      return raw
          .map(_mapAppNotification)
          .where((n) => !unreadOnly || !n.isRead)
          .toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    try {
      await _dio.post('${ApiEndpoints.apiVersion}/owner/notifications/$notificationId/read');
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<void> markAllNotificationsRead({String? projectId}) async {
    try {
      await _dio.post(ApiEndpoints.ownerNotificationReadAll(projectId));
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<DeepLinkResolutionResult> validateAndResolveDeepLink({required String currentProjectId, required AppNotificationItem notification}) async {
    try {
      final useGlobalResolver = currentProjectId.trim().isEmpty ||
          notification.targetRoute.trim() == '/projects' ||
          notification.targetRoute.trim().startsWith('/projects/');
      final res = await _dio.get(
        ApiEndpoints.ownerDeepLinkResolve(useGlobalResolver ? null : currentProjectId),
        queryParameters: {'route': notification.targetRoute},
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      return DeepLinkResolutionResult(
        status: DeepLinkAccessStatus.authorized,
        targetRoute: data['resolvedRoute']?.toString() ?? notification.targetRoute,
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 403 || status == 400) {
        final msg = (e.response?.data is Map) ? (e.response?.data as Map)['error']?.toString() : null;
        final wrongProject = (msg ?? '').toLowerCase().contains('cross-project');
        return DeepLinkResolutionResult(
          status: wrongProject ? DeepLinkAccessStatus.deniedWrongProject : DeepLinkAccessStatus.invalidDestination,
          targetRoute: notification.targetRoute,
          denialReason: msg ?? 'Deep link rejected by server.',
        );
      }
      throw _mapError(e);
    }
  }

  @override
  Future<DigitalHandoverPackage> getDigitalHandoverPackage(String projectId) async {
    try {
      final res = await _dio.get(ApiEndpoints.ownerHandover(projectId));
      final mapped = _mapHandoverPackage(Map<String, dynamic>.from(res.data as Map), projectId);
      if (mapped.status == HandoverStatus.draft || !mapped.isPublishedToOwner) {
        throw const ForbiddenException(
          'Unpublished draft handover packages are not accessible to Project Owner.',
        );
      }
      return mapped;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw const NotFoundException('No digital handover package published yet.');
      }
      throw _mapError(e);
    }
  }

  @override
  Future<List<HandoverHistoryEvent>> getHandoverHistory(String projectId) async {
    try {
      final res = await _dio.get(ApiEndpoints.ownerHandoverEvents(projectId));
      final raw = ((res.data as Map)['items'] as List? ?? const []).whereType<Map<String, dynamic>>();
      return raw.map(HandoverHistoryEvent.fromJson).toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return const [];
      throw _mapError(e);
    }
  }

  @override
  Future<DigitalHandoverPackage> acknowledgeHandoverPackage({required String projectId, required String packageId, required int expectedVersion, String? idempotencyKey}) async {
    try {
      await _dio.post(
        ApiEndpoints.ownerHandoverAcknowledge(projectId),
        data: {
          'packageId': packageId,
          'expectedVersion': expectedVersion,
          'decision': 'Acknowledge',
          if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty)
            'idempotencyKey': idempotencyKey.trim(),
        },
        options: idempotencyKey != null && idempotencyKey.trim().isNotEmpty
            ? Options(headers: {'Idempotency-Key': idempotencyKey.trim()})
            : null,
      );
      return await getDigitalHandoverPackage(projectId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<DigitalHandoverPackage> returnHandoverForRectification({required String projectId, required String packageId, required int expectedVersion, required String reason, String? idempotencyKey}) async {
    if (reason.trim().isEmpty) {
      throw ApiException(
        ProblemDetails.clientError(
          title: 'Validation Error',
          detail: 'A mandatory return reason is required when returning a handover package.',
          status: 400,
        ),
      );
    }
    try {
      final res = await _dio.post(
        ApiEndpoints.ownerHandoverReturn(projectId),
        data: {
          'packageId': packageId,
          'expectedVersion': expectedVersion,
          'decision': 'Return',
          'returnReason': reason.trim(),
          'reason': reason.trim(),
          if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty)
            'idempotencyKey': idempotencyKey.trim(),
        },
        options: idempotencyKey != null && idempotencyKey.trim().isNotEmpty
            ? Options(headers: {'Idempotency-Key': idempotencyKey.trim()})
            : null,
      );
      return _mapHandoverPackage(Map<String, dynamic>.from(res.data as Map), projectId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<DigitalHandoverPackage> submitContractorReview({required String projectId, required String packageId, required int overallRating, int? punctualityRating, int? qualityRating, int? budgetRating, required String reviewComment}) async {
    try {
      final res = await _dio.post(
        ApiEndpoints.ownerReviews(projectId),
        data: {
          'overallRating': overallRating,
          'punctualityRating': punctualityRating,
          'qualityRating': qualityRating,
          'budgetRating': budgetRating,
          'comment': reviewComment,
        },
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      if (data.containsKey('checklistItems')) {
        return _mapHandoverPackage(data, projectId);
      }
      return await getDigitalHandoverPackage(projectId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  // Simulation hooks belong only in test doubles, never production HTTP repositories.
  @override
  Future<void> simulatePmRepublishRevision({required String projectId, required String milestoneId, required String taskId, required List<String> newPhotoUrls, required String rectificationSummary}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<void> simulatePmReturnedCorrection({required String projectId, required String milestoneId, required String taskId, required String returnReason}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<void> simulatePmPublishNewRevision({required String projectId, required String documentId, required int newRevisionNumber, required String newVersionLabel, required String revisionNotes, bool requiresAcknowledgment = true}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<void> simulatePmWithdrawRevision({required String projectId, required String documentId, required int revisionNumber, required String reason}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<void> simulatePmVerifyBankPayment({required String projectId, required String paymentRecordId, required int verifiedAmountCents, String? receiptNumber}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<void> simulatePmAssessVariation({required String projectId, required String variationId, required int costImpactCents, required int scheduleDays, required String contractorNotes, int? newVersion}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<void> simulatePmVerifyMaterialAdvancePayment({required String projectId, required String decisionId, required int verifiedAmountCents, String? receiptNumber}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<void> simulatePmPublishRevisedDecision({required String projectId, required String decisionId, required List<DecisionOption> newOptions, required int newVersion}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<void> simulatePmPublishRevisedHandover({required String projectId, required String packageId, required int newVersion, required List<HandoverChecklistItem> revisedChecklist, String? publicationNote}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<void> simulateBackendCompleteProject({required String projectId, required String packageId}) =>
      throw UnsupportedError('Simulation methods are disabled outside test doubles.');

  @override
  Future<List<OwnerProjectInviteModel>> getOwnerProjectInvites() async {
    try {
      final res = await _dio.get('${ApiEndpoints.apiVersion}/owner/project-invites');
      final data = res.data as Map<String, dynamic>? ?? const {};
      final items = (data['items'] as List? ?? const []).whereType<Map>();
      return items.map((raw) {
        final m = Map<String, dynamic>.from(raw);
        final rawMs = (m['milestonesPreview'] as List? ?? const []).whereType<Map>();
        return OwnerProjectInviteModel(
          id: m['id']?.toString() ?? '',
          projectId: m['projectId']?.toString() ?? '',
          projectCode: m['projectCode']?.toString() ?? '',
          title: m['title']?.toString() ?? 'BuildZync Project',
          projectType: m['projectType']?.toString() ?? 'Residential',
          location: m['location']?.toString() ?? '',
          district: m['district']?.toString() ?? '',
          contractorName: m['contractorName']?.toString() ?? 'Verified Contractor',
          contractorGrade: m['contractorGrade']?.toString() ?? 'Verified',
          inviteCode: m['inviteCode']?.toString() ?? '',
          invitedOwnerEmail: m['invitedOwnerEmail']?.toString(),
          approvedContractMinorUnits: (m['approvedContractMinorUnits'] as num?)?.toInt() ?? 0,
          retentionPct: (m['retentionPct'] as num?)?.toDouble() ?? 5.0,
          defectLiabilityMonths: (m['defectLiabilityMonths'] as num?)?.toInt() ?? 12,
          paymentTermsText: m['paymentTermsText']?.toString(),
          startDate: m['startDate']?.toString() ?? '',
          expectedCompletionDate: m['expectedCompletionDate']?.toString() ?? '',
          milestonesCount: (m['milestonesCount'] as num?)?.toInt() ?? 0,
          milestonesPreview: rawMs.map((ms) {
            final mm = Map<String, dynamic>.from(ms);
            return OwnerProjectInviteMilestonePreview(
              title: mm['title']?.toString() ?? '',
              plannedAmountMinorUnits: (mm['plannedAmountMinorUnits'] as num?)?.toInt() ?? 0,
              targetDate: mm['targetDate']?.toString() ?? '',
            );
          }).toList(),
          status: m['status']?.toString() ?? 'PendingOwnerLink',
        );
      }).toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<String> acceptOwnerProjectInvite(String inviteId) async {
    try {
      final res = await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/project-invites/${Uri.encodeComponent(inviteId)}/accept',
        data: const <String, dynamic>{},
      );
      final data = res.data as Map<String, dynamic>? ?? const {};
      final projectId = data['projectId']?.toString() ?? '';
      _snapshotCache.remove(projectId);
      return projectId;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<String> claimOwnerProjectByCode(String inviteCode) async {
    try {
      final res = await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/project-invites/claim',
        data: {'inviteCode': inviteCode.trim().toUpperCase()},
      );
      final data = res.data as Map<String, dynamic>? ?? const {};
      final projectId = data['projectId']?.toString() ?? '';
      _snapshotCache.remove(projectId);
      return projectId;
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<void> declineOwnerProjectInvite(String inviteId, {String? reason}) async {
    try {
      await _dio.post(
        '${ApiEndpoints.apiVersion}/owner/project-invites/${Uri.encodeComponent(inviteId)}/decline',
        data: {'reason': reason},
      );
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  ActiveProjectModel _mapProjectSummary(Map<String, dynamic> p) {
    final reportedFraction = (p['reportedProgressFraction'] as num?)?.toDouble();
    final acceptedFraction = (p['acceptedProgressFraction'] as num?)?.toDouble();
    final reportedRaw = (p['reportedProgress'] as num?)?.toDouble() ?? 0.0;
    final acceptedRaw = (p['acceptedProgress'] as num?)?.toDouble() ?? 0.0;
    final reported = (reportedFraction ?? (reportedRaw > 1.0 ? reportedRaw / 100.0 : reportedRaw)).clamp(0.0, 1.0);
    final accepted = (acceptedFraction ?? (acceptedRaw > 1.0 ? acceptedRaw / 100.0 : acceptedRaw)).clamp(0.0, 1.0);
    return ActiveProjectModel(
      id: p['id']?.toString() ?? '',
      agreementId: p['agreementId']?.toString(),
      title: p['title']?.toString() ?? 'BuildZync Project',
      siteLocation: p['siteLocation']?.toString() ?? p['district']?.toString() ?? 'Sri Lanka',
      contractorName: p['contractorName']?.toString() ?? 'Verified Contractor',
      contractorGrade: p['contractorGrade']?.toString() ?? 'Verified',
      status: (p['status']?.toString() ?? 'DRAFT').trim().toUpperCase(),
      isDirect: p['isDirect'] == true ||
          p['kind']?.toString() == 'DirectQuotation' ||
          p['status']?.toString().toUpperCase() == 'DIRECT_REQUEST',
      coverPhotoUrl: (p['coverPhotoUrl'] ?? p['coverImageUrl'])?.toString(),
      contractAmountMinorUnits: (p['contractAmountMinorUnits'] as num?)?.toInt() ?? 0,
      claimedAmountMinorUnits: (p['claimedAmountMinorUnits'] as num?)?.toInt() ?? 0,
      paidAmountMinorUnits: (p['paidAmountMinorUnits'] as num?)?.toInt() ?? 0,
      reportedProgress: reported,
      acceptedProgress: accepted,
      startDate: DateTime.tryParse(p['startDate']?.toString() ?? '') ?? DateTime.now(),
      targetCompletionDate: DateTime.tryParse(p['targetCompletionDate']?.toString() ?? '') ?? DateTime.now().add(const Duration(days: 180)),
      milestones: const [],
      totalMilestonesCount: (p['totalMilestonesCount'] as num?)?.toInt(),
      completedMilestonesCount: (p['completedMilestonesCount'] as num?)?.toInt(),
      allMilestonesAccepted: p['allMilestonesAccepted'] is bool ? p['allMilestonesAccepted'] as bool : null,
    );
  }

  ActiveMilestoneModel _mapMilestone(Map<String, dynamic> m) {
    final tasks = (m['tasks'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((t) {
          final photos = _decodeStringList(t['evidencePhotosJson']?.toString());
          final rawDocs = t['evidenceDocuments'] as List? ?? const [];
          final docs = rawDocs.whereType<Map>().map((d) {
            return TaskEvidenceDocumentModel(
              url: d['url']?.toString() ?? '',
              fileName: d['fileName']?.toString() ?? d['name']?.toString() ?? 'document.pdf',
              mimeType: d['mimeType']?.toString() ?? 'application/pdf',
              fileAssetId: d['fileAssetId']?.toString(),
            );
          }).toList();
          final pct = ((t['completionPct'] as num?)?.toDouble() ?? 0.0) / 100.0;
          final accepted = t['ownerAccepted'] == true;
          final issueStatus = t['ownerIssueStatus']?.toString();
          final rawStatus = t['status']?.toString();
          final resolvedStatus = accepted
              ? 'Accepted'
              : (issueStatus == 'Flagged' || issueStatus == 'Open' || rawStatus == 'FlaggedIssue')
                  ? 'FlaggedIssue'
                  : (issueStatus == 'Rectified' || rawStatus == 'ReinspectionRequired')
                      ? 'ReinspectionRequired'
                      : 'Reported';
          return ActiveTaskModel(
            id: t['id']?.toString() ?? '',
            title: t['title']?.toString() ?? '',
            reportedProgress: pct,
            acceptedProgress: accepted ? 1.0 : 0.0,
            status: resolvedStatus,
            description: t['description']?.toString(),
            assigneeName: t['assigneeName']?.toString() ?? 'Site Supervisor',
            isCompletedOnSite: t['isCompletedOnSite'] != false,
            publishedToOwner: t['publishedToOwner'] != false,
            ownerAccepted: accepted,
            ownerAcceptedAt: DateTime.tryParse(t['ownerAcceptedAt']?.toString() ?? ''),
            ownerIssueStatus: issueStatus,
            ownerIssueNote: t['ownerIssueNote']?.toString(),
            flaggedIssueReason: t['ownerIssueNote']?.toString(),
            completionNote: t['completionNote']?.toString(),
            completedAt: DateTime.tryParse(t['completedAt']?.toString() ?? ''),
            verificationPhotos: photos,
            evidenceDocuments: docs,
            version: (t['version'] as num?)?.toInt() ?? 1,
          );
        })
        .toList();

    final wbsTasks = (m['wbsTasks'] as List? ?? const [])
        .whereType<Map>()
        .map((wt) {
          final w = Map<String, dynamic>.from(wt);
          return WbsTaskStatusItem(
            id: w['id']?.toString() ?? '',
            title: w['title']?.toString() ?? '',
            status: w['status']?.toString() ?? 'Pending',
            completionPct: (w['completionPct'] as num?)?.toInt() ?? 0,
            assigneeName: w['assigneeName']?.toString() ?? 'Site Team',
            publishedToOwner: w['publishedToOwner'] == true,
            ownerAccepted: w['ownerAccepted'] == true,
            ownerIssueStatus: w['ownerIssueStatus']?.toString(),
            photoCount: (w['photoCount'] as num?)?.toInt() ?? 0,
          );
        })
        .toList();

    final msReportedFrac = (m['reportedProgressFraction'] as num?)?.toDouble();
    final msAcceptedFrac = (m['acceptedProgressFraction'] as num?)?.toDouble();
    final fallbackReported = tasks.isEmpty ? 0.0 : tasks.map((t) => t.reportedProgress).reduce((a, b) => a + b) / tasks.length;
    final fallbackAccepted = tasks.isEmpty ? 0.0 : tasks.map((t) => t.acceptedProgress).reduce((a, b) => a + b) / tasks.length;

    final fbRaw = m['financeBreakdown'] ?? m['finance_breakdown'];
    MilestoneFinanceBreakdown? financeBreakdown;
    if (fbRaw is Map) {
      final fb = Map<String, dynamic>.from(fbRaw);
      financeBreakdown = MilestoneFinanceBreakdown(
        plannedBaseMinorUnits: (fb['plannedBaseMinorUnits'] as num?)?.toInt() ?? 0,
        baseSalaryMinorUnits: (fb['baseSalaryMinorUnits'] as num?)?.toInt() ?? 0,
        baseMaterialMinorUnits: (fb['baseMaterialMinorUnits'] as num?)?.toInt() ?? 0,
        acceptedClaimsBaseMinorUnits: (fb['acceptedClaimsBaseMinorUnits'] as num?)?.toInt() ?? 0,
        extraVariationMinorUnits: (fb['extraVariationMinorUnits'] as num?)?.toInt() ?? 0,
        extraUnforeseenMinorUnits: (fb['extraUnforeseenMinorUnits'] as num?)?.toInt() ?? 0,
        extraSalaryMinorUnits: (fb['extraSalaryMinorUnits'] as num?)?.toInt() ?? 0,
        extraMaterialMinorUnits: (fb['extraMaterialMinorUnits'] as num?)?.toInt() ?? 0,
        totalExtraMinorUnits: (fb['totalExtraMinorUnits'] as num?)?.toInt() ?? 0,
        acceptedClaimsTotalMinorUnits: (fb['acceptedClaimsTotalMinorUnits'] as num?)?.toInt() ?? 0,
        pendingExtraMinorUnits: (fb['pendingExtraMinorUnits'] as num?)?.toInt() ?? 0,
      );
    }

    return ActiveMilestoneModel(
      id: m['id']?.toString() ?? '',
      title: m['title']?.toString() ?? '',
      order: (m['order'] as num?)?.toInt() ?? 1,
      reportedProgress: (msReportedFrac ?? fallbackReported).clamp(0.0, 1.0),
      acceptedProgress: (msAcceptedFrac ?? fallbackAccepted).clamp(0.0, 1.0),
      status: m['status']?.toString() ?? 'InProgress',
      targetAmountMinorUnits: (m['plannedAmountMinorUnits'] as num?)?.toInt() ?? 0,
      targetDate: DateTime.tryParse(m['targetDate']?.toString() ?? ''),
      acceptedDate: DateTime.tryParse(m['acceptedDate']?.toString() ?? ''),
      aiCheck: null,
      financeBreakdown: financeBreakdown,
      tasks: tasks,
      wbsTasks: wbsTasks,
      serverTotalTasksCount: (m['totalTasksCount'] as num?)?.toInt(),
      serverAcceptedTasksCount: (m['acceptedTasksCount'] as num?)?.toInt(),
      serverPublishedTasksCount: (m['publishedTasksCount'] as num?)?.toInt(),
    );
  }

  AiPhotoCheckModel? _mapAiCheck(Map<String, dynamic> raw) {
    final score = (raw['readinessScore'] as num?)?.toInt();
    final summary = raw['summary']?.toString() ?? raw['summaryText']?.toString();
    if (score == null && summary == null) return null;
    final items = (raw['checkItems'] as List? ?? const [])
        .whereType<Map>()
        .map((c) {
          final m = Map<String, dynamic>.from(c);
          return AiInspectionItem(
            category: (m['category'] ?? m['Category'] ?? 'Visual Check').toString(),
            observation: (m['observation'] ?? m['Observation'] ?? '').toString(),
            passed: m['passed'] == true || m['Passed'] == true,
          );
        })
        .toList();
    return AiPhotoCheckModel(
      readinessScore: score ?? 75,
      summary: summary ?? 'Visual readiness pre-check complete.',
      checkItems: items,
      disclaimer: raw['disclaimer']?.toString() ??
          'Visual photo aid only — not structural certification. Final acceptance remains with Project Owner.',
    );
  }

  ProjectClaim _mapClaim(Map<String, dynamic> c) {
    final statusStr = (c['status']?.toString() ?? 'Submitted').trim().toLowerCase();
    final status = switch (statusStr) {
      'approved' || 'approvedbyowner' => ClaimStatus.approved,
      'paid' || 'paidacknowledged' || 'paymentverified' || 'reconciled' =>
        ClaimStatus.paidAcknowledged,
      'paidsent' || 'paymentsent' || 'partiallypaid' => ClaimStatus.paidSent,
      'clarificationrequested' => ClaimStatus.clarificationRequested,
      'disputed' => ClaimStatus.disputed,
      'rejected' => ClaimStatus.rejected,
      _ => ClaimStatus.submitted,
    };
    final rawMsTitle = c['milestoneTitle']?.toString();
    return ProjectClaim(
      id: c['id']?.toString() ?? '',
      projectId: c['projectId']?.toString() ?? '',
      claimNumber: c['claimNumber']?.toString() ?? '',
      milestoneId: c['milestoneId']?.toString() ?? '',
      milestoneTitle: (rawMsTitle != null && rawMsTitle.isNotEmpty)
          ? rawMsTitle
          : 'Interim Claim ${c['claimNumber'] ?? ''}',
      claimAmountCents: (c['totalClaimedMinorUnits'] as num?)?.toInt() ?? 0,
      status: status,
      version: (c['rowVersion'] as num?)?.toInt() ?? 1,
      submittedAt: DateTime.tryParse(c['submittedAt']?.toString() ?? '') ?? DateTime.now(),
      supportingEvidenceTitle: c['claimType']?.toString() ?? 'Milestone Valuation',
      rejectionReason: c['rejectionReason']?.toString(),
      plannedBaseCostCents: (c['baseAmountMinorUnits'] as num?)?.toInt(),
      variationExtraCostCents: (c['variationAmountMinorUnits'] as num?)?.toInt(),
      unforeseenExtraCostCents: (c['unforeseenAmountMinorUnits'] as num?)?.toInt(),
      isOwnerEligibleToDecide: status == ClaimStatus.submitted,
      contractorName: 'Awarded Contractor',
      claimType: c['claimType']?.toString() ?? 'MilestoneProgress',
    );
  }

  ExternalPaymentRecord _mapPayment(Map<String, dynamic> p) {
    final pmVerStatus = p['pmVerificationStatus']?.toString() ?? '';
    final claimId = p['claimId']?.toString() ?? '';
    final claimTitleRaw = p['claimTitle']?.toString();
    final slipFileAssetId = p['slipFileAssetId']?.toString();
    final receiptFileName = p['receiptFileName']?.toString();
    final slipImageUrl = p['slipImageUrl']?.toString();
    final notes = p['notes']?.toString();
    return ExternalPaymentRecord(
      id: p['id']?.toString() ?? '',
      projectId: p['projectId']?.toString() ?? '',
      claimId: claimId,
      claimTitle: (claimTitleRaw != null && claimTitleRaw.isNotEmpty)
          ? claimTitleRaw
          : 'Claim $claimId',
      amountSentCents: (p['amountPaidMinorUnits'] as num?)?.toInt() ?? 0,
      amountAcknowledgedCents: (p['receivedAmountMinorUnits'] as num?)?.toInt(),
      dateSent: DateTime.tryParse(p['paymentDate']?.toString() ?? '') ?? DateTime.now(),
      paymentMethod: p['paymentMethod']?.toString() ?? 'BankTransfer',
      bankName: p['bankName']?.toString(),
      referenceNumber: p['paymentRef']?.toString() ?? '',
      receiptDocumentName: (receiptFileName != null && receiptFileName.isNotEmpty)
          ? receiptFileName
          : (notes != null && notes.isNotEmpty ? notes : null),
      receiptAssetPath: (slipImageUrl != null && slipImageUrl.isNotEmpty)
          ? slipImageUrl
          : null,
      slipFileAssetId: (slipFileAssetId != null && slipFileAssetId.isNotEmpty)
          ? slipFileAssetId
          : null,
      receiptMimeType: p['receiptMimeType']?.toString(),
      contractorAcknowledged: pmVerStatus == 'Verified',
      acknowledgedAt: DateTime.tryParse(p['verifiedAt']?.toString() ?? ''),
      officialReceiptNumber:
          p['officialReceiptNumber']?.toString() ?? p['receiptNumber']?.toString(),
      isDiscrepancy: pmVerStatus == 'Disputed',
      pmNotes: notes,
    );
  }

  ProjectVariation _mapVariation(Map<String, dynamic> v) {
    final statusStr = (v['status']?.toString() ?? 'PendingOwner').toLowerCase();
    final status = switch (statusStr) {
      'proposed' || 'draft' => VariationStatus.proposed,
      'underreview' => VariationStatus.underReview,
      'clarificationrequested' => VariationStatus.clarificationRequested,
      'withdrawn' => VariationStatus.withdrawn,
      'approved' => VariationStatus.approved,
      'rejected' => VariationStatus.rejected,
      'implementing' => VariationStatus.implementing,
      'completed' => VariationStatus.completed,
      _ => VariationStatus.assessed,
    };
    final initiatorRaw = (v['initiatorRole'] ?? v['initiator'] ?? 'Contractor').toString().toLowerCase();
    return ProjectVariation(
      id: v['id']?.toString() ?? '',
      projectId: v['projectId']?.toString() ?? '',
      variationNumber: (v['requestCode'] ?? v['variationNumber'])?.toString() ?? '',
      title: v['title']?.toString() ?? '',
      workItem: (v['workItem'] ?? v['title'])?.toString() ?? '',
      description: v['description']?.toString() ?? '',
      reason: (v['reason'] ?? v['description'])?.toString() ?? '',
      initiator: initiatorRaw == 'owner' ? VariationInitiator.owner : VariationInitiator.contractor,
      status: status,
      version: (v['rowVersion'] as num?)?.toInt() ?? (v['version'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.tryParse(v['createdAt']?.toString() ?? '') ?? DateTime.now(),
      assessedCostImpactCents: (v['costImpactMinorUnits'] as num?)?.toInt(),
      assessedScheduleDays: (v['timeImpactDays'] as num?)?.toInt() ?? (v['assessedScheduleDays'] as num?)?.toInt(),
      relatedMilestoneId: v['relatedMilestoneId']?.toString(),
      relatedMilestoneTitle: v['relatedMilestoneTitle']?.toString(),
      ownerClarificationNotes: status == VariationStatus.clarificationRequested ? v['rejectionReason']?.toString() : null,
      rejectionReason: status == VariationStatus.rejected ? v['rejectionReason']?.toString() : null,
      appliedToContract: v['appliedToContract'] == true,
    );
  }

  DecisionStatus _mapDecisionStatus(String? raw) => switch ((raw ?? '').toLowerCase()) {
        'selected' || 'approved' => DecisionStatus.approved,
        'rejected' => DecisionStatus.rejected,
        'paymentsent' => DecisionStatus.paymentSent,
        'paidacknowledged' => DecisionStatus.paidAcknowledged,
        _ => DecisionStatus.pending,
      };

  PublishedRevisionNotification _mapRevisionNotification(Map<String, dynamic> n) {
    return PublishedRevisionNotification(
      id: n['id']?.toString() ?? '',
      projectId: n['projectId']?.toString() ?? '',
      milestoneId: n['milestoneId']?.toString() ?? '',
      taskId: n['taskId']?.toString() ?? '',
      revisionNumber: (n['revisionNumber'] as num?)?.toInt() ?? 1,
      title: n['title']?.toString() ?? '',
      message: (n['message'] ?? n['body'])?.toString() ?? '',
      createdAt: DateTime.tryParse(n['createdAt']?.toString() ?? '') ?? DateTime.now(),
      isRead: n['isRead'] == true,
      readAt: DateTime.tryParse(n['readAt']?.toString() ?? ''),
    );
  }

  DocumentComment _mapDocumentComment(Map<String, dynamic> c) {
    return DocumentComment(
      id: c['id']?.toString() ?? '',
      documentId: c['documentId']?.toString() ?? '',
      revisionNumber: (c['revisionNumber'] as num?)?.toInt(),
      authorName: c['authorName']?.toString() ?? 'Project Owner',
      authorRole: c['authorRole']?.toString() ?? 'Project Owner',
      comment: c['comment']?.toString() ?? '',
      createdAt: DateTime.tryParse(c['createdAt']?.toString() ?? '') ?? DateTime.now(),
      isOwner: c['isOwner'] != false,
    );
  }

  AppNotificationItem _mapAppNotification(Map<String, dynamic> n) {
    final rawCategory = (n['category']?.toString() ?? 'general').trim().toLowerCase();
    final NotificationCategory category;
    if (rawCategory == 'finance' ||
        rawCategory.contains('payment') ||
        rawCategory.contains('claim') ||
        rawCategory.contains('salary') ||
        rawCategory.contains('remittance')) {
      category = NotificationCategory.finance;
    } else if (rawCategory == 'approvals' ||
        rawCategory.contains('decision') ||
        rawCategory.contains('variation') ||
        rawCategory.contains('approval') ||
        rawCategory.contains('handover') ||
        rawCategory.contains('progress') ||
        rawCategory.contains('task') ||
        rawCategory.contains('quality')) {
      category = NotificationCategory.approvals;
    } else if (rawCategory == 'tender' ||
        rawCategory.contains('tender') ||
        rawCategory.contains('quotation') ||
        rawCategory.contains('quote') ||
        rawCategory.contains('agreement') ||
        rawCategory.contains('invite')) {
      category = NotificationCategory.tender;
    } else if (rawCategory == 'chat' || rawCategory.contains('message')) {
      category = NotificationCategory.chat;
    } else {
      category = NotificationCategory.values.firstWhere(
        (c) => c.name.toLowerCase() == rawCategory,
        orElse: () => NotificationCategory.general,
      );
    }
    final rawTargetType = (n['targetType'] ?? n['sourceEntityType'] ?? 'taskEvidence').toString().toLowerCase();
    final targetType = NotificationTargetType.values.firstWhere(
      (t) => t.name.toLowerCase() == rawTargetType,
      orElse: () => NotificationTargetType.taskEvidence,
    );
    final projectId = n['projectId']?.toString() ?? '';
    return AppNotificationItem(
      id: n['id']?.toString() ?? '',
      recipientId: (n['recipientId'] ?? n['recipientUserId'])?.toString() ?? '',
      projectId: projectId,
      title: n['title']?.toString() ?? '',
      message: (n['message'] ?? n['body'])?.toString() ?? '',
      category: category,
      createdAt: DateTime.tryParse(n['createdAt']?.toString() ?? '') ?? DateTime.now(),
      isRead: n['isRead'] == true,
      readAt: DateTime.tryParse(n['readAt']?.toString() ?? ''),
      targetRoute: (n['targetRoute'] ?? n['deepLinkRoute'])?.toString() ?? '/workspace/$projectId/overview',
      targetType: targetType,
      targetId: (n['targetId'] ?? n['sourceEntityId'])?.toString(),
    );
  }

  DigitalHandoverPackage _mapHandoverPackage(Map<String, dynamic> h, String projectId) {
    final statusRaw = (h['status']?.toString() ?? 'published').toLowerCase();
    final status = switch (statusRaw) {
      'draft' => HandoverStatus.draft,
      'returnedforcompletion' || 'returned' || 'returnedforrectification' => HandoverStatus.returnedForCompletion,
      'acknowledged' || 'accepted' => HandoverStatus.acknowledged,
      'completed' => HandoverStatus.completed,
      _ => HandoverStatus.published,
    };
    return DigitalHandoverPackage(
      id: h['id']?.toString() ?? '',
      projectId: h['projectId']?.toString() ?? projectId,
      version: (h['version'] as num?)?.toInt() ?? 1,
      status: status,
      submissionDate: DateTime.tryParse((h['submissionDate'] ?? h['submittedAt'])?.toString() ?? '') ?? DateTime.now(),
      publishedAt: DateTime.tryParse((h['publishedAt'] ?? h['submittedAt'])?.toString() ?? ''),
      acknowledgedAt: DateTime.tryParse((h['acknowledgedAt'] ?? h['acceptedByOwnerAt'])?.toString() ?? ''),
      title: h['title']?.toString() ?? 'Practical Completion & Handover Package',
      dossierSummary: h['dossierSummary']?.toString() ?? 'As-built drawings, COC & warranty dossier for $projectId.',
      checklistItems: (h['checklistItems'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(HandoverChecklistItem.fromJson)
          .toList(),
      warrantyDocuments: (h['warrantyDocuments'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(HandoverDocument.fromJson)
          .toList(),
      asBuiltDrawings: (h['asBuiltDrawings'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(HandoverDocument.fromJson)
          .toList(),
      operationManuals: (h['operationManuals'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(HandoverDocument.fromJson)
          .toList(),
      outstandingDefects: (h['outstandingDefects'] as List? ?? const []).map((e) => e.toString()).toList(),
      returnReason: h['returnReason']?.toString(),
      returnedAt: DateTime.tryParse(h['returnedAt']?.toString() ?? ''),
      ownerRating: (h['ownerRating'] as num?)?.toDouble(),
      punctualityRating: (h['punctualityRating'] as num?)?.toInt(),
      qualityRating: (h['qualityRating'] as num?)?.toInt(),
      budgetRating: (h['budgetRating'] as num?)?.toInt(),
      ownerReviewComment: h['ownerReviewComment']?.toString(),
      isReviewVerifiedByPlatform: h['isReviewVerifiedByPlatform'] == true,
      isPublishedToOwner: h['isPublishedToOwner'] != false,
    );
  }

  List<String> _decodeStringList(String? jsonStr) {
    if (jsonStr == null || jsonStr.isEmpty) return const [];
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
    return const [];
  }

  BuildZyncException _mapError(DioException e) {
    if (e.error is BuildZyncException) return e.error as BuildZyncException;
    final status = e.response?.statusCode;
    final data = e.response?.data;
    String? detail;
    if (data is Map) {
      detail = (data['detail'] ?? data['title'] ?? data['error'])?.toString();
    }
    final msg = (detail != null && detail.trim().isNotEmpty)
        ? detail.trim()
        : (e.message ?? 'Failed to synchronize active workspace data.');
    if (status == 401) return UnauthorizedException(msg);
    if (status == 403) return ForbiddenException(msg);
    if (status == 404) return NotFoundException(msg);
    if (status == 409) return ConflictException(msg);
    return ApiException(
      ProblemDetails(
        type: 'urn:buildzync:error:workspace',
        title: 'Workspace Error',
        status: status ?? 500,
        detail: msg,
      ),
    );
  }
}
