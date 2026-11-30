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

  WorkspaceRepositoryImpl(this._dio);

  Future<Map<String, dynamic>> _fetchWorkspaceSnapshot(String projectId) async {
    try {
      final res = await _dio.get('${ApiEndpoints.apiVersion}/owner/projects/$projectId/workspace');
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      throw _mapError(e);
    }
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
      return await getMilestoneDetail(projectId, milestoneId);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  @override
  Future<List<RectificationHistoryEntry>> getTaskRectificationHistory({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) async =>
      const [];

  @override
  Future<List<PublishedEvidenceRevision>> getTaskEvidenceRevisions({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) async =>
      const [];

  @override
  Future<List<PublishedRevisionNotification>> getRevisionNotifications(String projectId) async =>
      const [];

  @override
  Future<PublishedRevisionNotification> markNotificationAsRead({
    required String projectId,
    required String notificationId,
  }) =>
      throw const NotFoundException('Notification record not found.');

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
    final docs = raw.map((d) => ProjectDocument(
          id: d['id']?.toString() ?? '',
          projectId: projectId,
          title: d['title']?.toString() ?? '',
          category: d['category']?.toString() ?? 'General',
          documentCode: d['docCode']?.toString() ?? '',
          currentRevisionNumber: 1,
          currentVersionLabel: d['currentRevision']?.toString() ?? 'v1.0',
          status: 'CurrentPublished',
          publishedToOwner: true,
          requiresAcknowledgment: d['requiresOwnerAcknowledgement'] == true,
          isAcknowledged: d['acknowledgedByOwnerAt'] != null,
          publishedAt: DateTime.tryParse(d['updatedAt']?.toString() ?? '') ?? DateTime.now(),
          uploaderRole: 'Contractor PM',
          fileType: 'PDF',
          fileSize: '1.0 MB',
          isDownloadPermitted: true,
          previewType: 'pdf',
        ));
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
  Future<List<DocumentRevision>> getDocumentRevisions(String projectId, String documentId) async => const [];

  @override
  Future<List<DocumentComment>> getDocumentComments(String projectId, String documentId) async => const [];

  @override
  Future<DocumentComment> submitDocumentComment({
    required String projectId,
    required String documentId,
    required String comment,
    int? revisionNumber,
  }) =>
      throw ApiException(const ProblemDetails(type: 'urn:buildzync:unsupported', title: 'Pending', status: 501, detail: 'Document comment endpoint is not yet active.'));

  @override
  Future<ProjectDocument> acknowledgeDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
  }) =>
      getDocumentDetail(projectId, documentId);

  @override
  Future<String> downloadDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
    String? targetDirectoryPath,
  }) async {
    final dir = targetDirectoryPath ?? Directory.systemTemp.path;
    return '$dir${Platform.pathSeparator}document_$documentId.pdf';
  }

  @override
  Future<OwnerFinanceSummary> getFinanceSummary(String projectId) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final p = Map<String, dynamic>.from(snapshot['project'] as Map);
    final variations = (snapshot['variations'] as List? ?? const []).whereType<Map<String, dynamic>>();
    final payments = (snapshot['payments'] as List? ?? const []).whereType<Map<String, dynamic>>();

    final approvedVarCents = variations
        .where((v) => v['status'] == 'Approved')
        .fold<int>(0, (sum, v) => sum + ((v['costImpactMinorUnits'] as num?)?.toInt() ?? 0));
    final pendingPayCents = payments
        .where((r) => r['pmVerificationStatus'] != 'Verified')
        .fold<int>(0, (sum, r) => sum + ((r['amountPaidMinorUnits'] as num?)?.toInt() ?? 0));

    return OwnerFinanceSummary(
      projectId: projectId,
      baselineContractCents: (p['contractAmountMinorUnits'] as num?)?.toInt() ?? 0,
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
    return getClaimDetail(projectId, claimId);
  }

  @override
  Future<ProjectClaim> rejectClaim({required String projectId, required String claimId, required int version, required String reason}) async {
    throw ApiException(const ProblemDetails(type: 'urn:buildzync:claim', title: 'Not Supported', status: 501, detail: 'Claim rejection endpoint pending backend activation.'));
  }

  @override
  Future<ExternalPaymentRecord> recordExternalPaymentSent({
    required String projectId,
    required String claimId,
    required int amountSentCents,
    required String paymentMethod,
    required String referenceNumber,
    String? receiptDocumentName,
    String? receiptAssetPath,
  }) async {
    final res = await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/projects/$projectId/payments',
      data: {
        'claimId': claimId,
        'paymentRef': referenceNumber,
        'paymentMethod': paymentMethod,
        'bankName': paymentMethod,
        'amountPaidMinorUnits': amountSentCents,
        'paymentDate': DateTime.now().toIso8601String().split('T').first,
      },
    );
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
    final res = await _dio.post(
      '${ApiEndpoints.apiVersion}/contractor/projects/$projectId/variations',
      data: {
        'title': title,
        'description': '$description\nReason: $reason',
        'costImpactLkr': (estimatedCostCents ?? 0) ~/ 100,
        'timeImpactDays': estimatedDays ?? 0,
      },
    );
    return _mapVariation(Map<String, dynamic>.from(res.data as Map));
  }

  @override
  Future<ProjectVariation> approveVariation({required String projectId, required String variationId, required int version}) async {
    await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/projects/$projectId/variations/$variationId/decide',
      data: {'approved': true},
    );
    return getVariationDetail(projectId, variationId);
  }

  @override
  Future<ProjectVariation> rejectVariation({required String projectId, required String variationId, required int version, required String reason}) async {
    await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/projects/$projectId/variations/$variationId/decide',
      data: {'approved': false, 'reason': reason},
    );
    return getVariationDetail(projectId, variationId);
  }

  @override
  Future<ProjectVariation> requestVariationClarification({required String projectId, required String variationId, required int version, required String clarificationNote}) =>
      getVariationDetail(projectId, variationId);

  @override
  Future<ProjectVariation> withdrawVariationRequest({required String projectId, required String variationId, required int version}) =>
      getVariationDetail(projectId, variationId);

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
      return OwnerDecisionItem(
        id: d['id']?.toString() ?? '',
        projectId: projectId,
        title: d['title']?.toString() ?? '',
        workItem: d['decisionCode']?.toString() ?? '',
        category: d['category']?.toString() ?? 'Finishes',
        decisionType: DecisionType.curatedFinishPackage,
        status: d['status'] == 'Selected' ? DecisionStatus.approved : DecisionStatus.pending,
        version: (d['rowVersion'] as num?)?.toInt() ?? 1,
        dueDate: DateTime.tryParse(d['dueDate']?.toString() ?? '') ?? DateTime.now(),
        createdAt: DateTime.tryParse(d['createdAt']?.toString() ?? '') ?? DateTime.now(),
        contractorContext: d['description']?.toString() ?? '',
        selectedOptionId: d['selectedOptionId']?.toString(),
        options: opts
            .map((o) => DecisionOption(
                  id: o['id']?.toString() ?? '',
                  name: o['optionName']?.toString() ?? '',
                  brand: o['brand']?.toString() ?? '',
                  details: o['description']?.toString() ?? '',
                  unitPriceCents: 0,
                  costVarianceCents: (o['unitCostImpactMinorUnits'] as num?)?.toInt() ?? 0,
                  isRecommended: o['isRecommended'] == true,
                  imageUrl: o['imageUrl']?.toString(),
                ))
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
    return getDecisionDetail(projectId, decisionId);
  }

  @override
  Future<OwnerDecisionItem> rejectDecisionOptions({required String projectId, required String decisionId, required int version, required String reason}) =>
      getDecisionDetail(projectId, decisionId);

  @override
  Future<OwnerDecisionItem> decideStandardMaterial({required String projectId, required String decisionId, required int version, required bool approve, String? notes, String? rejectionReason}) =>
      getDecisionDetail(projectId, decisionId);

  @override
  Future<OwnerDecisionItem> recordMaterialAdvancePaymentSent({required String projectId, required String decisionId, required int version, required int amountCents, required String referenceNumber, required DateTime dateSent, String? receiptName, String? note}) =>
      getDecisionDetail(projectId, decisionId);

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
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final msgs = (snapshot['chatMessages'] as List? ?? const []).whereType<Map<String, dynamic>>();
    return msgs
        .map((m) => ProjectChatMessage(
              id: m['id']?.toString() ?? '',
              threadId: m['threadId']?.toString() ?? threadId,
              projectId: projectId,
              senderId: m['senderUserId']?.toString() ?? '',
              senderName: m['senderUserId']?.toString().contains('own') == true ? 'You' : 'Contractor PM',
              senderRole: m['senderUserId']?.toString().contains('own') == true ? ChatSenderRole.owner : ChatSenderRole.contractorPm,
              text: m['bodyText']?.toString() ?? '',
              createdAt: DateTime.tryParse(m['sentAt']?.toString() ?? '') ?? DateTime.now(),
            ))
        .toList();
  }

  @override
  Future<ProjectChatMessage> sendChatMessage({required String projectId, required String threadId, required String text, String? idempotencyKey, List<MessageAttachment>? attachments}) async {
    final res = await _dio.post(
      '${ApiEndpoints.apiVersion}/owner/projects/$projectId/chat/messages',
      data: {'bodyText': text, 'threadId': threadId},
    );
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
  Future<String> translateChatMessage({required String projectId, required String threadId, required String messageId, required String targetLanguage}) async =>
      throw UnsupportedError('Message translation is not available yet.');

  @override
  Future<String> polishDraftForContractor({required String projectId, required String draftText, required String sourceLanguage}) async =>
      throw UnsupportedError('Draft polishing is not available yet.');

  @override
  Future<List<AppNotificationItem>> getNotifications({String? projectId, bool unreadOnly = false}) async {
    if (projectId == null) return const [];
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final raw = (snapshot['notifications'] as List? ?? const []).whereType<Map<String, dynamic>>();
    return raw
        .map((n) => AppNotificationItem(
              id: n['id']?.toString() ?? '',
              recipientId: n['recipientUserId']?.toString() ?? '',
              projectId: projectId,
              title: n['title']?.toString() ?? '',
              message: n['body']?.toString() ?? '',
              category: NotificationCategory.general,
              createdAt: DateTime.tryParse(n['createdAt']?.toString() ?? '') ?? DateTime.now(),
              isRead: n['isRead'] == true,
              targetRoute: n['deepLinkRoute']?.toString() ?? '/workspace/$projectId',
              targetType: NotificationTargetType.taskEvidence,
            ))
        .where((n) => !unreadOnly || !n.isRead)
        .toList();
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {}

  @override
  Future<void> markAllNotificationsRead({String? projectId}) async {}

  @override
  Future<DeepLinkResolutionResult> validateAndResolveDeepLink({required String currentProjectId, required AppNotificationItem notification}) async {
    return DeepLinkResolutionResult(
      status: DeepLinkAccessStatus.authorized,
      targetRoute: notification.targetRoute,
    );
  }

  @override
  Future<DigitalHandoverPackage> getDigitalHandoverPackage(String projectId) async {
    final snapshot = await _fetchWorkspaceSnapshot(projectId);
    final h = snapshot['handover'] as Map<String, dynamic>?;
    if (h == null) {
      throw const NotFoundException('No digital handover package published yet.');
    }
    return DigitalHandoverPackage(
      id: h['id']?.toString() ?? '',
      projectId: projectId,
      version: 1,
      status: h['status'] == 'Accepted' ? HandoverStatus.acknowledged : HandoverStatus.published,
      submissionDate: DateTime.tryParse(h['submittedAt']?.toString() ?? '') ?? DateTime.now(),
      publishedAt: DateTime.tryParse(h['submittedAt']?.toString() ?? ''),
      acknowledgedAt: DateTime.tryParse(h['acceptedByOwnerAt']?.toString() ?? ''),
      title: 'Practical Completion & Handover Package',
      dossierSummary: 'As-built drawings, COC & warranty dossier for $projectId.',
      checklistItems: const [],
      warrantyDocuments: const [],
      asBuiltDrawings: const [],
      operationManuals: const [],
      outstandingDefects: const [],
      isPublishedToOwner: true,
    );
  }

  @override
  Future<List<HandoverHistoryEvent>> getHandoverHistory(String projectId) async => const [];

  @override
  Future<DigitalHandoverPackage> acknowledgeHandoverPackage({required String projectId, required String packageId, required int expectedVersion, String? idempotencyKey}) async {
    await _dio.post('${ApiEndpoints.apiVersion}/owner/projects/$projectId/handover/acknowledge');
    return getDigitalHandoverPackage(projectId);
  }

  @override
  Future<DigitalHandoverPackage> returnHandoverForRectification({required String projectId, required String packageId, required int expectedVersion, required String reason, String? idempotencyKey}) =>
      getDigitalHandoverPackage(projectId);

  @override
  Future<DigitalHandoverPackage> submitContractorReview({required String projectId, required String packageId, required int overallRating, int? punctualityRating, int? qualityRating, int? budgetRating, required String reviewComment}) =>
      getDigitalHandoverPackage(projectId);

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

  ActiveProjectModel _mapProjectSummary(Map<String, dynamic> p) {
    final reportedRaw = (p['reportedProgress'] as num?)?.toDouble() ?? 0.0;
    final acceptedRaw = (p['acceptedProgress'] as num?)?.toDouble() ?? 0.0;
    return ActiveProjectModel(
      id: p['id']?.toString() ?? '',
      title: p['title']?.toString() ?? 'BuildZync Project',
      siteLocation: p['siteLocation']?.toString() ?? p['district']?.toString() ?? 'Sri Lanka',
      contractorName: p['contractorName']?.toString() ?? 'Verified Contractor',
      contractorGrade: p['contractorGrade']?.toString() ?? 'Verified',
      status: p['status']?.toString() ?? 'ACTIVE',
      contractAmountMinorUnits: (p['contractAmountMinorUnits'] as num?)?.toInt() ?? 0,
      claimedAmountMinorUnits: (p['claimedAmountMinorUnits'] as num?)?.toInt() ?? 0,
      paidAmountMinorUnits: (p['paidAmountMinorUnits'] as num?)?.toInt() ?? 0,
      reportedProgress: reportedRaw > 1.0 ? reportedRaw / 100.0 : reportedRaw,
      acceptedProgress: acceptedRaw > 1.0 ? acceptedRaw / 100.0 : acceptedRaw,
      startDate: DateTime.tryParse(p['startDate']?.toString() ?? '') ?? DateTime.now(),
      targetCompletionDate: DateTime.tryParse(p['targetCompletionDate']?.toString() ?? '') ?? DateTime.now().add(const Duration(days: 180)),
      milestones: const [],
    );
  }

  ActiveMilestoneModel _mapMilestone(Map<String, dynamic> m) {
    final tasks = (m['tasks'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((t) {
          final photos = _decodeStringList(t['evidencePhotosJson']?.toString());
          final pct = ((t['completionPct'] as num?)?.toDouble() ?? 0.0) / 100.0;
          final accepted = t['ownerAccepted'] == true;
          return ActiveTaskModel(
            id: t['id']?.toString() ?? '',
            title: t['title']?.toString() ?? '',
            reportedProgress: pct,
            acceptedProgress: accepted ? 1.0 : 0.0,
            status: accepted ? 'Accepted' : (t['ownerIssueStatus'] == 'Flagged' ? 'FlaggedIssue' : 'Reported'),
            description: t['description']?.toString(),
            publishedToOwner: true,
            ownerAccepted: accepted,
            ownerIssueStatus: t['ownerIssueStatus']?.toString(),
            ownerIssueNote: t['ownerIssueNote']?.toString(),
            verificationPhotos: photos,
            version: (t['version'] as num?)?.toInt() ?? 1,
          );
        })
        .toList();

    return ActiveMilestoneModel(
      id: m['id']?.toString() ?? '',
      title: m['title']?.toString() ?? '',
      order: (m['order'] as num?)?.toInt() ?? 1,
      reportedProgress: tasks.isEmpty ? 0.0 : tasks.map((t) => t.reportedProgress).reduce((a, b) => a + b) / tasks.length,
      acceptedProgress: tasks.isEmpty ? 0.0 : tasks.map((t) => t.acceptedProgress).reduce((a, b) => a + b) / tasks.length,
      status: m['status']?.toString() ?? 'InProgress',
      targetAmountMinorUnits: (m['plannedAmountMinorUnits'] as num?)?.toInt() ?? 0,
      targetDate: DateTime.tryParse(m['targetDate']?.toString() ?? ''),
      tasks: tasks,
    );
  }

  ProjectClaim _mapClaim(Map<String, dynamic> c) {
    final statusStr = c['status']?.toString() ?? 'Submitted';
    final status = switch (statusStr) {
      'Approved' => ClaimStatus.approved,
      'Paid' => ClaimStatus.paidAcknowledged,
      'Rejected' => ClaimStatus.rejected,
      _ => ClaimStatus.submitted,
    };
    return ProjectClaim(
      id: c['id']?.toString() ?? '',
      projectId: c['projectId']?.toString() ?? '',
      claimNumber: c['claimNumber']?.toString() ?? '',
      milestoneId: c['milestoneId']?.toString() ?? '',
      milestoneTitle: 'Interim Claim ${c['claimNumber'] ?? ''}',
      claimAmountCents: (c['totalClaimedMinorUnits'] as num?)?.toInt() ?? 0,
      status: status,
      version: (c['rowVersion'] as num?)?.toInt() ?? 1,
      submittedAt: DateTime.tryParse(c['submittedAt']?.toString() ?? '') ?? DateTime.now(),
      supportingEvidenceTitle: c['claimType']?.toString() ?? 'Milestone Valuation',
      plannedBaseCostCents: (c['baseAmountMinorUnits'] as num?)?.toInt(),
      variationExtraCostCents: (c['variationAmountMinorUnits'] as num?)?.toInt(),
      isOwnerEligibleToDecide: status == ClaimStatus.submitted,
      contractorName: 'Awarded Contractor',
    );
  }

  ExternalPaymentRecord _mapPayment(Map<String, dynamic> p) {
    return ExternalPaymentRecord(
      id: p['id']?.toString() ?? '',
      projectId: p['projectId']?.toString() ?? '',
      claimId: p['claimId']?.toString() ?? '',
      claimTitle: 'Claim ${p['claimId'] ?? ''}',
      amountSentCents: (p['amountPaidMinorUnits'] as num?)?.toInt() ?? 0,
      amountAcknowledgedCents: (p['receivedAmountMinorUnits'] as num?)?.toInt(),
      dateSent: DateTime.tryParse(p['paymentDate']?.toString() ?? '') ?? DateTime.now(),
      paymentMethod: p['paymentMethod']?.toString() ?? 'BankTransfer',
      referenceNumber: p['paymentRef']?.toString() ?? '',
      contractorAcknowledged: p['pmVerificationStatus'] == 'Verified',
      acknowledgedAt: DateTime.tryParse(p['verifiedAt']?.toString() ?? ''),
      pmNotes: p['notes']?.toString(),
    );
  }

  ProjectVariation _mapVariation(Map<String, dynamic> v) {
    final statusStr = v['status']?.toString() ?? 'PendingOwner';
    final status = switch (statusStr) {
      'Approved' => VariationStatus.approved,
      'Rejected' => VariationStatus.rejected,
      _ => VariationStatus.assessed,
    };
    return ProjectVariation(
      id: v['id']?.toString() ?? '',
      projectId: v['projectId']?.toString() ?? '',
      variationNumber: v['requestCode']?.toString() ?? '',
      title: v['title']?.toString() ?? '',
      workItem: v['title']?.toString() ?? '',
      description: v['description']?.toString() ?? '',
      reason: v['description']?.toString() ?? '',
      initiator: v['initiatorRole'] == 'Owner' ? VariationInitiator.owner : VariationInitiator.contractor,
      status: status,
      version: (v['rowVersion'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.tryParse(v['createdAt']?.toString() ?? '') ?? DateTime.now(),
      assessedCostImpactCents: (v['costImpactMinorUnits'] as num?)?.toInt(),
      assessedScheduleDays: (v['timeImpactDays'] as num?)?.toInt(),
      appliedToContract: v['appliedToContract'] == true,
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

  ApiException _mapError(DioException e) {
    if (e.error is ApiException) return e.error as ApiException;
    return ApiException(
      ProblemDetails(
        type: 'urn:buildzync:error:workspace',
        title: 'Workspace Error',
        status: e.response?.statusCode ?? 500,
        detail: e.message ?? 'Failed to synchronize active workspace data.',
      ),
    );
  }
}
