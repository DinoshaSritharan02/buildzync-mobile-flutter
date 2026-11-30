import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/problem_details.dart';
import '../../../../core/storage/secure_storage_service.dart';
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
import '../dto/owner_workspace_overview_dto.dart';
import '../dto/owner_workspace_progress_dto.dart';

/// Production HTTP Repository implementing the [IWorkspaceRepository] contract
/// for M4 Active Project Workspace HTTP integration (M4-10).
///
/// Features:
/// 1. Connects to Dev2's verified endpoints:
///    - `GET /v1/owner/projects/{projectId}/workspace/overview`
///    - `GET /v1/owner/projects/{projectId}/workspace/progress`
/// 2. Attaches authorized Bearer credentials from [SecureStorageService] or explicit token.
/// 3. Propagates typed domain exceptions (401 Unauthorized, 403 Forbidden, 404 NotFound, NetworkException).
/// 4. STRICT SECURITY INVARIANT: NEVER silently falls back to synthetic mock data on HTTP errors.
/// 5. Uses composition/delegation for sibling milestone operations (M5, M6, M8) to preserve
///    existing workspace tabs without duplicating repository logic.
class HttpWorkspaceRepository implements IWorkspaceRepository {
  final Dio dio;
  final SecureStorageService? storageService;
  final String? customAccessToken;
  final IWorkspaceRepository? fallbackRepository;

  HttpWorkspaceRepository({
    required this.dio,
    this.storageService,
    this.customAccessToken,
    this.fallbackRepository,
  });

  /// Retrieves authorization headers for HTTP requests.
  Future<Map<String, String>> _getAuthHeaders() async {
    final headers = <String, String>{
      'Accept': 'application/json',
    };

    final token = customAccessToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
      return headers;
    }

    final storage = storageService;
    if (storage != null) {
      try {
        final sessionJson = await storage.read('buildzync_owner_session');
        if (sessionJson != null) {
          final Map<String, dynamic> data = jsonDecode(sessionJson);
          final sessionToken = data['accessToken'] as String?;
          final userId = data['userId'] as String?;
          if (sessionToken != null && sessionToken.isNotEmpty) {
            headers['Authorization'] = 'Bearer $sessionToken';
          }
          // Synthetic identity header is strictly gated to test/non-release environments
          if (!kReleaseMode && userId != null && userId.isNotEmpty) {
            headers['X-BuildZync-Synthetic-UserId'] = userId;
          }
        }
      } catch (_) {
        // Storage read error; proceed with default headers
      }
    }
    return headers;
  }

  /// Maps Dio exceptions to typed domain exceptions.
  Never _handleDioError(DioException err) {
    if (err.error is BuildZyncException) {
      throw err.error as BuildZyncException;
    }
    final status = err.response?.statusCode;
    final message = err.message ?? 'HTTP network error';
    if (status == 401) throw UnauthorizedException(message);
    if (status == 403) throw ForbiddenException(message);
    if (status == 404) throw NotFoundException(message);
    if (status == 409) throw ConflictException(message);
    throw NetworkException(message);
  }

  // ===========================================================================
  // M4 HTTP INTEGRATION OPERATIONS (M4-10)
  // ===========================================================================

  @override
  Future<ActiveProjectModel> getActiveProject(String projectId) async {
    try {
      final headers = await _getAuthHeaders();
      final response = await dio.get(
        ApiEndpoints.workspaceOverview(projectId),
        options: Options(headers: headers),
      );

      if (response.statusCode == 200 && response.data != null) {
        final Map<String, dynamic> jsonMap = response.data is Map<String, dynamic>
            ? response.data as Map<String, dynamic>
            : jsonDecode(response.data.toString()) as Map<String, dynamic>;
        final dto = OwnerWorkspaceOverviewDto.fromJson(jsonMap);
        return dto.toDomain();
      }
      throw ApiException(
        ProblemDetails(
          title: 'Project Overview Error',
          detail: 'Failed to retrieve overview for project $projectId',
          status: response.statusCode ?? 500,
        ),
      );
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  @override
  Future<List<ActiveMilestoneModel>> getMilestones(String projectId) async {
    try {
      final headers = await _getAuthHeaders();
      final response = await dio.get(
        ApiEndpoints.workspaceProgress(projectId),
        options: Options(headers: headers),
      );

      if (response.statusCode == 200 && response.data != null) {
        if (response.data is List) {
          return (response.data as List)
              .map((item) => OwnerWorkspaceMilestoneDto.fromJson(item as Map<String, dynamic>).toDomain())
              .toList();
        } else if (response.data is Map<String, dynamic>) {
          final dto = OwnerWorkspaceProgressDto.fromJson(response.data as Map<String, dynamic>);
          return dto.toDomain();
        }
      }
      throw ApiException(
        ProblemDetails(
          title: 'Project Progress Error',
          detail: 'Failed to retrieve milestones for project $projectId',
          status: response.statusCode ?? 500,
        ),
      );
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  @override
  Future<List<ActiveProjectNotice>> getProjectNotices(String projectId) async {
    final project = await getActiveProject(projectId);
    return project.notices;
  }

  @override
  Future<ActiveTaskModel> getTaskDetail(String projectId, String taskId) async {
    final milestones = await getMilestones(projectId);
    for (final ms in milestones) {
      for (final task in ms.tasks) {
        if (task.id == taskId) {
          return task;
        }
      }
    }
    throw NotFoundException('Task $taskId not found in project $projectId');
  }

  @override
  Future<ActiveMilestoneModel> getMilestoneDetail(String projectId, String milestoneId) async {
    final milestones = await getMilestones(projectId);
    for (final ms in milestones) {
      if (ms.id == milestoneId) {
        return ms;
      }
    }
    throw NotFoundException('Milestone $milestoneId not found in project $projectId');
  }

  // ===========================================================================
  // DELEGATED SIBLING OPERATIONS (M5 Inspection, M6 Docs/Finance, M8 Handover)
  // ===========================================================================

  @override
  Future<ActiveTaskModel> acceptTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.acceptTaskWork(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        version: version,
      );
    }
    throw UnimplementedError('acceptTaskWork not available in standalone HTTP mode');
  }

  @override
  Future<ActiveTaskModel> flagTaskIssue({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required String issueNote,
    required String issueTitle,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.flagTaskIssue(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        version: version,
        issueNote: issueNote,
        issueTitle: issueTitle,
      );
    }
    throw UnimplementedError('flagTaskIssue not available in standalone HTTP mode');
  }

  @override
  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.acceptMilestoneQuality(
        projectId: projectId,
        milestoneId: milestoneId,
      );
    }
    throw UnimplementedError('acceptMilestoneQuality not available in standalone HTTP mode');
  }

  @override
  Future<ActiveMilestoneModel> rejectMilestoneQuality({
    required String projectId,
    required String milestoneId,
    required String reason,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.rejectMilestoneQuality(
        projectId: projectId,
        milestoneId: milestoneId,
        reason: reason,
      );
    }
    throw UnimplementedError('rejectMilestoneQuality not available in standalone HTTP mode');
  }

  @override
  Future<List<RectificationHistoryEntry>> getTaskRectificationHistory({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getTaskRectificationHistory(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
      );
    }
    return Future.value([]);
  }

  @override
  Future<List<PublishedEvidenceRevision>> getTaskEvidenceRevisions({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getTaskEvidenceRevisions(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
      );
    }
    return Future.value([]);
  }

  @override
  Future<List<PublishedRevisionNotification>> getRevisionNotifications(String projectId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getRevisionNotifications(projectId);
    }
    return Future.value([]);
  }

  @override
  Future<PublishedRevisionNotification> markNotificationAsRead({
    required String projectId,
    required String notificationId,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.markNotificationAsRead(
        projectId: projectId,
        notificationId: notificationId,
      );
    }
    throw UnimplementedError('markNotificationAsRead not available in standalone HTTP mode');
  }

  @override
  Future<ActiveTaskModel> reinspectTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required bool accept,
    String? furtherIssueNote,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.reinspectTaskWork(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        version: version,
        accept: accept,
        furtherIssueNote: furtherIssueNote,
      );
    }
    throw UnimplementedError('reinspectTaskWork not available in standalone HTTP mode');
  }

  @override
  Future<void> simulatePmRepublishRevision({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required List<String> newPhotoUrls,
    required String rectificationSummary,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulatePmRepublishRevision(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        newPhotoUrls: newPhotoUrls,
        rectificationSummary: rectificationSummary,
      );
    }
    return Future.value();
  }

  @override
  Future<void> simulatePmReturnedCorrection({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required String returnReason,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulatePmReturnedCorrection(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        returnReason: returnReason,
      );
    }
    return Future.value();
  }

  @override
  Future<List<ProjectDocument>> getProjectDocuments(
    String projectId, {
    String? category,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getProjectDocuments(projectId, category: category);
    }
    return Future.value([]);
  }

  @override
  Future<ProjectDocument> getDocumentDetail(String projectId, String documentId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getDocumentDetail(projectId, documentId);
    }
    throw UnimplementedError('getDocumentDetail not available in standalone HTTP mode');
  }

  @override
  Future<List<DocumentRevision>> getDocumentRevisions(String projectId, String documentId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getDocumentRevisions(projectId, documentId);
    }
    return Future.value([]);
  }

  @override
  Future<List<DocumentComment>> getDocumentComments(String projectId, String documentId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getDocumentComments(projectId, documentId);
    }
    return Future.value([]);
  }

  @override
  Future<DocumentComment> submitDocumentComment({
    required String projectId,
    required String documentId,
    required String comment,
    int? revisionNumber,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.submitDocumentComment(
        projectId: projectId,
        documentId: documentId,
        comment: comment,
        revisionNumber: revisionNumber,
      );
    }
    throw UnimplementedError('submitDocumentComment not available in standalone HTTP mode');
  }

  @override
  Future<ProjectDocument> acknowledgeDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.acknowledgeDocumentRevision(
        projectId: projectId,
        documentId: documentId,
        revisionNumber: revisionNumber,
      );
    }
    throw UnimplementedError('acknowledgeDocumentRevision not available in standalone HTTP mode');
  }

  @override
  Future<String> downloadDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
    String? targetDirectoryPath,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.downloadDocumentRevision(
        projectId: projectId,
        documentId: documentId,
        revisionNumber: revisionNumber,
        targetDirectoryPath: targetDirectoryPath,
      );
    }
    throw UnimplementedError('downloadDocumentRevision not available in standalone HTTP mode');
  }

  @override
  Future<void> simulatePmPublishNewRevision({
    required String projectId,
    required String documentId,
    required int newRevisionNumber,
    required String newVersionLabel,
    required String revisionNotes,
    bool requiresAcknowledgment = true,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulatePmPublishNewRevision(
        projectId: projectId,
        documentId: documentId,
        newRevisionNumber: newRevisionNumber,
        newVersionLabel: newVersionLabel,
        revisionNotes: revisionNotes,
        requiresAcknowledgment: requiresAcknowledgment,
      );
    }
    return Future.value();
  }

  @override
  Future<void> simulatePmWithdrawRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
    required String reason,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulatePmWithdrawRevision(
        projectId: projectId,
        documentId: documentId,
        revisionNumber: revisionNumber,
        reason: reason,
      );
    }
    return Future.value();
  }

  @override
  Future<OwnerFinanceSummary> getFinanceSummary(String projectId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getFinanceSummary(projectId);
    }
    throw UnimplementedError('getFinanceSummary not available in standalone HTTP mode');
  }

  @override
  Future<List<ProjectClaim>> getProjectClaims(
    String projectId, {
    ClaimStatus? statusFilter,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getProjectClaims(projectId, statusFilter: statusFilter);
    }
    return Future.value([]);
  }

  @override
  Future<ProjectClaim> getClaimDetail(String projectId, String claimId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getClaimDetail(projectId, claimId);
    }
    throw UnimplementedError('getClaimDetail not available in standalone HTTP mode');
  }

  @override
  Future<ProjectClaim> approveClaim({
    required String projectId,
    required String claimId,
    required int version,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.approveClaim(
        projectId: projectId,
        claimId: claimId,
        version: version,
      );
    }
    throw UnimplementedError('approveClaim not available in standalone HTTP mode');
  }

  @override
  Future<ProjectClaim> rejectClaim({
    required String projectId,
    required String claimId,
    required int version,
    required String reason,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.rejectClaim(
        projectId: projectId,
        claimId: claimId,
        version: version,
        reason: reason,
      );
    }
    throw UnimplementedError('rejectClaim not available in standalone HTTP mode');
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
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.recordExternalPaymentSent(
        projectId: projectId,
        claimId: claimId,
        amountSentCents: amountSentCents,
        paymentMethod: paymentMethod,
        referenceNumber: referenceNumber,
        receiptDocumentName: receiptDocumentName,
        receiptAssetPath: receiptAssetPath,
      );
    }
    throw UnimplementedError('recordExternalPaymentSent not available in standalone HTTP mode');
  }

  @override
  Future<List<ExternalPaymentRecord>> getPaymentHistory(
    String projectId, {
    String? claimId,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getPaymentHistory(projectId, claimId: claimId);
    }
    return Future.value([]);
  }

  @override
  Future<void> simulatePmVerifyBankPayment({
    required String projectId,
    required String paymentRecordId,
    required int verifiedAmountCents,
    String? receiptNumber,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulatePmVerifyBankPayment(
        projectId: projectId,
        paymentRecordId: paymentRecordId,
        verifiedAmountCents: verifiedAmountCents,
        receiptNumber: receiptNumber,
      );
    }
    return Future.value();
  }

  @override
  Future<List<ProjectVariation>> getProjectVariations(
    String projectId, {
    VariationStatus? statusFilter,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getProjectVariations(projectId, statusFilter: statusFilter);
    }
    return Future.value([]);
  }

  @override
  Future<ProjectVariation> getVariationDetail(String projectId, String variationId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getVariationDetail(projectId, variationId);
    }
    throw UnimplementedError('getVariationDetail not available in standalone HTTP mode');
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
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.submitScopeChangeRequest(
        projectId: projectId,
        title: title,
        workItem: workItem,
        description: description,
        reason: reason,
        estimatedCostCents: estimatedCostCents,
        estimatedDays: estimatedDays,
        originalScope: originalScope,
        proposedScope: proposedScope,
        supportingAttachmentName: supportingAttachmentName,
        supportingAttachmentPath: supportingAttachmentPath,
      );
    }
    throw UnimplementedError('submitScopeChangeRequest not available in standalone HTTP mode');
  }

  @override
  Future<ProjectVariation> approveVariation({
    required String projectId,
    required String variationId,
    required int version,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.approveVariation(
        projectId: projectId,
        variationId: variationId,
        version: version,
      );
    }
    throw UnimplementedError('approveVariation not available in standalone HTTP mode');
  }

  @override
  Future<ProjectVariation> rejectVariation({
    required String projectId,
    required String variationId,
    required int version,
    required String reason,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.rejectVariation(
        projectId: projectId,
        variationId: variationId,
        version: version,
        reason: reason,
      );
    }
    throw UnimplementedError('rejectVariation not available in standalone HTTP mode');
  }

  @override
  Future<ProjectVariation> requestVariationClarification({
    required String projectId,
    required String variationId,
    required int version,
    required String clarificationNote,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.requestVariationClarification(
        projectId: projectId,
        variationId: variationId,
        version: version,
        clarificationNote: clarificationNote,
      );
    }
    throw UnimplementedError('requestVariationClarification not available in standalone HTTP mode');
  }

  @override
  Future<ProjectVariation> withdrawVariationRequest({
    required String projectId,
    required String variationId,
    required int version,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.withdrawVariationRequest(
        projectId: projectId,
        variationId: variationId,
        version: version,
      );
    }
    throw UnimplementedError('withdrawVariationRequest not available in standalone HTTP mode');
  }

  @override
  Future<ContractImpactProjection> getContractImpactProjection(
    String projectId, {
    String? variationId,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getContractImpactProjection(projectId, variationId: variationId);
    }
    throw UnimplementedError('getContractImpactProjection not available in standalone HTTP mode');
  }

  @override
  Future<void> simulatePmAssessVariation({
    required String projectId,
    required String variationId,
    required int costImpactCents,
    required int scheduleDays,
    required String contractorNotes,
    int? newVersion,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulatePmAssessVariation(
        projectId: projectId,
        variationId: variationId,
        costImpactCents: costImpactCents,
        scheduleDays: scheduleDays,
        contractorNotes: contractorNotes,
        newVersion: newVersion,
      );
    }
    return Future.value();
  }

  @override
  Future<List<OwnerDecisionItem>> getProjectDecisions(
    String projectId, {
    DecisionStatus? statusFilter,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getProjectDecisions(projectId, statusFilter: statusFilter);
    }
    return Future.value([]);
  }

  @override
  Future<OwnerDecisionItem> getDecisionDetail(String projectId, String decisionId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getDecisionDetail(projectId, decisionId);
    }
    throw UnimplementedError('getDecisionDetail not available in standalone HTTP mode');
  }

  @override
  Future<OwnerDecisionItem> selectDecisionOption({
    required String projectId,
    required String decisionId,
    required int version,
    required String optionId,
    String? notes,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.selectDecisionOption(
        projectId: projectId,
        decisionId: decisionId,
        version: version,
        optionId: optionId,
        notes: notes,
      );
    }
    throw UnimplementedError('selectDecisionOption not available in standalone HTTP mode');
  }

  @override
  Future<OwnerDecisionItem> rejectDecisionOptions({
    required String projectId,
    required String decisionId,
    required int version,
    required String reason,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.rejectDecisionOptions(
        projectId: projectId,
        decisionId: decisionId,
        version: version,
        reason: reason,
      );
    }
    throw UnimplementedError('rejectDecisionOptions not available in standalone HTTP mode');
  }

  @override
  Future<OwnerDecisionItem> decideStandardMaterial({
    required String projectId,
    required String decisionId,
    required int version,
    required bool approve,
    String? notes,
    String? rejectionReason,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.decideStandardMaterial(
        projectId: projectId,
        decisionId: decisionId,
        version: version,
        approve: approve,
        notes: notes,
        rejectionReason: rejectionReason,
      );
    }
    throw UnimplementedError('decideStandardMaterial not available in standalone HTTP mode');
  }

  @override
  Future<OwnerDecisionItem> recordMaterialAdvancePaymentSent({
    required String projectId,
    required String decisionId,
    required int version,
    required int amountCents,
    required String referenceNumber,
    required DateTime dateSent,
    String? receiptName,
    String? note,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.recordMaterialAdvancePaymentSent(
        projectId: projectId,
        decisionId: decisionId,
        version: version,
        amountCents: amountCents,
        referenceNumber: referenceNumber,
        dateSent: dateSent,
        receiptName: receiptName,
        note: note,
      );
    }
    throw UnimplementedError('recordMaterialAdvancePaymentSent not available in standalone HTTP mode');
  }

  @override
  Future<void> simulatePmVerifyMaterialAdvancePayment({
    required String projectId,
    required String decisionId,
    required int verifiedAmountCents,
    String? receiptNumber,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulatePmVerifyMaterialAdvancePayment(
        projectId: projectId,
        decisionId: decisionId,
        verifiedAmountCents: verifiedAmountCents,
        receiptNumber: receiptNumber,
      );
    }
    return Future.value();
  }

  @override
  Future<void> simulatePmPublishRevisedDecision({
    required String projectId,
    required String decisionId,
    required List<DecisionOption> newOptions,
    required int newVersion,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulatePmPublishRevisedDecision(
        projectId: projectId,
        decisionId: decisionId,
        newOptions: newOptions,
        newVersion: newVersion,
      );
    }
    return Future.value();
  }

  @override
  Future<ProjectChatThread> getProjectChatThread(String projectId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getProjectChatThread(projectId);
    }
    throw UnimplementedError('getProjectChatThread not available in standalone HTTP mode');
  }

  @override
  Future<List<ProjectChatMessage>> getChatMessages(
    String projectId,
    String threadId, {
    int limit = 50,
    String? beforeMessageId,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getChatMessages(
        projectId,
        threadId,
        limit: limit,
        beforeMessageId: beforeMessageId,
      );
    }
    return Future.value([]);
  }

  @override
  Future<ProjectChatMessage> sendChatMessage({
    required String projectId,
    required String threadId,
    required String text,
    String? idempotencyKey,
    List<MessageAttachment>? attachments,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.sendChatMessage(
        projectId: projectId,
        threadId: threadId,
        text: text,
        idempotencyKey: idempotencyKey,
        attachments: attachments,
      );
    }
    throw UnimplementedError('sendChatMessage not available in standalone HTTP mode');
  }

  @override
  Future<String> translateChatMessage({
    required String projectId,
    required String threadId,
    required String messageId,
    required String targetLanguage,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.translateChatMessage(
        projectId: projectId,
        threadId: threadId,
        messageId: messageId,
        targetLanguage: targetLanguage,
      );
    }
    throw UnimplementedError('translateChatMessage not available in standalone HTTP mode');
  }

  @override
  Future<String> polishDraftForContractor({
    required String projectId,
    required String draftText,
    required String sourceLanguage,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.polishDraftForContractor(
        projectId: projectId,
        draftText: draftText,
        sourceLanguage: sourceLanguage,
      );
    }
    throw UnimplementedError('polishDraftForContractor not available in standalone HTTP mode');
  }

  @override
  Future<List<AppNotificationItem>> getNotifications({
    String? projectId,
    bool unreadOnly = false,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getNotifications(projectId: projectId, unreadOnly: unreadOnly);
    }
    return Future.value([]);
  }

  @override
  Future<void> markNotificationRead(String notificationId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.markNotificationRead(notificationId);
    }
    return Future.value();
  }

  @override
  Future<void> markAllNotificationsRead({String? projectId}) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.markAllNotificationsRead(projectId: projectId);
    }
    return Future.value();
  }

  @override
  Future<DeepLinkResolutionResult> validateAndResolveDeepLink({
    required String currentProjectId,
    required AppNotificationItem notification,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.validateAndResolveDeepLink(
        currentProjectId: currentProjectId,
        notification: notification,
      );
    }
    throw UnimplementedError('validateAndResolveDeepLink not available in standalone HTTP mode');
  }

  @override
  Future<DigitalHandoverPackage> getDigitalHandoverPackage(String projectId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getDigitalHandoverPackage(projectId);
    }
    throw UnimplementedError('getDigitalHandoverPackage not available in standalone HTTP mode');
  }

  @override
  Future<List<HandoverHistoryEvent>> getHandoverHistory(String projectId) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.getHandoverHistory(projectId);
    }
    return Future.value([]);
  }

  @override
  Future<DigitalHandoverPackage> acknowledgeHandoverPackage({
    required String projectId,
    required String packageId,
    required int expectedVersion,
    String? idempotencyKey,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.acknowledgeHandoverPackage(
        projectId: projectId,
        packageId: packageId,
        expectedVersion: expectedVersion,
        idempotencyKey: idempotencyKey,
      );
    }
    throw UnimplementedError('acknowledgeHandoverPackage not available in standalone HTTP mode');
  }

  @override
  Future<DigitalHandoverPackage> returnHandoverForRectification({
    required String projectId,
    required String packageId,
    required int expectedVersion,
    required String reason,
    String? idempotencyKey,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.returnHandoverForRectification(
        projectId: projectId,
        packageId: packageId,
        expectedVersion: expectedVersion,
        reason: reason,
        idempotencyKey: idempotencyKey,
      );
    }
    throw UnimplementedError('returnHandoverForRectification not available in standalone HTTP mode');
  }

  @override
  Future<DigitalHandoverPackage> submitContractorReview({
    required String projectId,
    required String packageId,
    required int overallRating,
    int? punctualityRating,
    int? qualityRating,
    int? budgetRating,
    required String reviewComment,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.submitContractorReview(
        projectId: projectId,
        packageId: packageId,
        overallRating: overallRating,
        punctualityRating: punctualityRating,
        qualityRating: qualityRating,
        budgetRating: budgetRating,
        reviewComment: reviewComment,
      );
    }
    throw UnimplementedError('submitContractorReview not available in standalone HTTP mode');
  }

  @override
  Future<void> simulatePmPublishRevisedHandover({
    required String projectId,
    required String packageId,
    required int newVersion,
    required List<HandoverChecklistItem> revisedChecklist,
    String? publicationNote,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulatePmPublishRevisedHandover(
        projectId: projectId,
        packageId: packageId,
        newVersion: newVersion,
        revisedChecklist: revisedChecklist,
        publicationNote: publicationNote,
      );
    }
    return Future.value();
  }

  @override
  Future<void> simulateBackendCompleteProject({
    required String projectId,
    required String packageId,
  }) {
    final fallback = fallbackRepository;
    if (fallback != null) {
      return fallback.simulateBackendCompleteProject(
        projectId: projectId,
        packageId: packageId,
      );
    }
    return Future.value();
  }
}
