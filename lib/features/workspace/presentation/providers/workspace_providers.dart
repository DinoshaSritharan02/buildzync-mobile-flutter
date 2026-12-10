import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/workspace_repository_impl.dart';
import '../../domain/models/active_project_models.dart';
import '../../domain/models/document_comment.dart';
import '../../domain/models/document_revision.dart';
import '../../domain/models/external_payment_record.dart';
import '../../domain/models/owner_finance_summary.dart';
import '../../domain/models/project_claim.dart';
import '../../domain/models/project_document.dart';
import '../../domain/models/project_variation.dart';
import '../../domain/models/published_evidence_revision.dart';
import '../../domain/models/published_revision_notification.dart';
import '../../domain/models/rectification_history_entry.dart';
import '../../domain/models/app_notification_item.dart';
import '../../domain/models/owner_decision_item.dart';
import '../../domain/models/project_chat_message.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/repositories/http_workspace_repository.dart';
import '../../domain/models/project_chat_thread.dart';
import '../../domain/models/digital_handover_package.dart';
import '../../domain/repositories/i_workspace_repository.dart';

/// Data source selector for the workspace repository.
enum WorkspaceDataSource {
  mock,
  http,
}

/// Provider that determines which data source is active for the workspace.
/// Defaults to [WorkspaceDataSource.mock] for test stability and local offline dev.
/// Configurable via `--dart-define=WORKSPACE_DATA_SOURCE=http`.
final workspaceDataSourceProvider = Provider<WorkspaceDataSource>((ref) {
  const envSource = String.fromEnvironment('WORKSPACE_DATA_SOURCE', defaultValue: 'mock');
  if (envSource.toLowerCase() == 'http') {
    return WorkspaceDataSource.http;
  }
  return WorkspaceDataSource.mock;
});

/// Provider for the HTTP-backed workspace repository (Dev2 API integration M4-10).
final httpWorkspaceRepositoryProvider = Provider<HttpWorkspaceRepository>((ref) {
  final dio = ref.watch(dioProvider);
  final storage = ref.watch(secureStorageProvider);
  return HttpWorkspaceRepository(
    dio: dio,
    storageService: storage,
    fallbackRepository: WorkspaceRepositoryImpl(dio),
  );
});

/// Tracks the active authenticated Owner session identity so protected
/// workspace caches automatically invalidate on logout or account switch (M8-10).
final workspaceAuthSessionKeyProvider = Provider<String?>((ref) {
  final authState = ref.watch(authNotifierProvider);
  final session = authState.sessionOrNull;
  if (session == null) return null;
  return '${session.userId}:${session.accessToken.hashCode}';
});

/// Provider for the active workspace repository contract.
/// Connects to BuildZync live backend endpoints via [WorkspaceRepositoryImpl] or [HttpWorkspaceRepository].
/// Automatically scoped to [workspaceAuthSessionKeyProvider] so logout clears protected caches.
/// Overridable in unit and widget tests.
final workspaceRepositoryProvider = Provider<IWorkspaceRepository>((ref) {
  ref.watch(workspaceAuthSessionKeyProvider);
  final dataSource = ref.watch(workspaceDataSourceProvider);
  switch (dataSource) {
    case WorkspaceDataSource.http:
      return ref.watch(httpWorkspaceRepositoryProvider);
    case WorkspaceDataSource.mock:
      return WorkspaceRepositoryImpl(ref.watch(dioProvider));
  }
});

/// FutureProvider that fetches all projects belonging to the authenticated Owner.
final ownerProjectsProvider = FutureProvider<List<ActiveProjectModel>>((ref) async {
  ref.watch(workspaceAuthSessionKeyProvider);
  final repository = WorkspaceRepositoryImpl(ref.watch(dioProvider));
  return repository.listOwnerProjects();
});

/// Pending contractor-originated project invitations for the authenticated Owner.
final ownerProjectInvitesProvider = FutureProvider<List<OwnerProjectInviteModel>>(
  (ref) async {
    ref.watch(workspaceAuthSessionKeyProvider);
    final authState = ref.watch(authNotifierProvider);
    if (authState.isGuest) return const [];
    final repository = ref.watch(workspaceRepositoryProvider);
    try {
      return await repository.getOwnerProjectInvites();
    } catch (_) {
      return const [];
    }
  },
  retry: (_, _) => null,
);

/// FutureProvider that fetches an [ActiveProjectModel] by [projectId].
/// Handles loading, successful fixture resolution, and missing-data/error states.
final workspaceProjectProvider =
    FutureProvider.family<ActiveProjectModel, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getActiveProject(projectId);
});

/// FutureProvider that fetches milestones for a given [projectId].
final workspaceMilestonesProvider =
    FutureProvider.family<List<ActiveMilestoneModel>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getMilestones(projectId);
});

/// FutureProvider that fetches notices for a given [projectId].
final workspaceNoticesProvider =
    FutureProvider.family<List<ActiveProjectNotice>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getProjectNotices(projectId);
});

/// Milestone Filter Enum for WBS Section
enum MilestoneFilterOption {
  all,
  inProgress,
  accepted,
  pending,
}

/// Notifier for filtering milestones in the overview and progress tabs (Riverpod 3.x).
class MilestoneFilterNotifier extends Notifier<MilestoneFilterOption> {
  @override
  MilestoneFilterOption build() => MilestoneFilterOption.all;

  void setFilter(MilestoneFilterOption option) {
    state = option;
  }
}

/// NotifierProvider for milestone filter option.
final workspaceMilestoneFilterProvider =
    NotifierProvider<MilestoneFilterNotifier, MilestoneFilterOption>(
  MilestoneFilterNotifier.new,
);

/// Query key for family provider scoping milestone inspection detail per project & milestone.
class MilestoneQueryKey {
  final String projectId;
  final String milestoneId;

  const MilestoneQueryKey({
    required this.projectId,
    required this.milestoneId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MilestoneQueryKey &&
          runtimeType == other.runtimeType &&
          projectId == other.projectId &&
          milestoneId == other.milestoneId;

  @override
  int get hashCode => Object.hash(projectId, milestoneId);
}

/// FutureProvider that fetches milestone details and published task photos (M5-09).
/// Unpublished supervisor drafts must not be returned by the repository.
final workspaceMilestoneDetailProvider =
    FutureProvider.family<ActiveMilestoneModel, MilestoneQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getMilestoneDetail(key.projectId, key.milestoneId);
});

/// Query key for family provider scoping task-specific history and revisions.
class TaskQueryKey {
  final String projectId;
  final String milestoneId;
  final String taskId;

  const TaskQueryKey({
    required this.projectId,
    required this.milestoneId,
    required this.taskId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskQueryKey &&
          runtimeType == other.runtimeType &&
          projectId == other.projectId &&
          milestoneId == other.milestoneId &&
          taskId == other.taskId;

  @override
  int get hashCode => Object.hash(projectId, milestoneId, taskId);
}

/// M5-10: FutureProvider for task rectification history timeline entries.
final taskRectificationHistoryProvider =
    FutureProvider.family<List<RectificationHistoryEntry>, TaskQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getTaskRectificationHistory(
    projectId: key.projectId,
    milestoneId: key.milestoneId,
    taskId: key.taskId,
  );
});

/// M5-10: FutureProvider for published evidence revision comparison snapshots.
final taskEvidenceRevisionsProvider =
    FutureProvider.family<List<PublishedEvidenceRevision>, TaskQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getTaskEvidenceRevisions(
    projectId: key.projectId,
    milestoneId: key.milestoneId,
    taskId: key.taskId,
  );
});

/// M5-10: FutureProvider for published revision notifications for a project.
final revisionNotificationsProvider =
    FutureProvider.family<List<PublishedRevisionNotification>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getRevisionNotifications(projectId);
});

/// M5-10: Provider computing unread revision notifications count for badging.
final unreadRevisionNotificationsCountProvider =
    Provider.family<int, String>((ref, projectId) {
  final notifsAsync = ref.watch(revisionNotificationsProvider(projectId));
  return notifsAsync.maybeWhen(
    data: (notifs) => notifs.where((n) => !n.isRead).length,
    orElse: () => 0,
  );
});

/// Action state for asynchronous inspection decisions.
sealed class InspectionActionState {
  const InspectionActionState();
}

class InspectionActionIdle extends InspectionActionState {
  const InspectionActionIdle();
}

class InspectionActionLoading extends InspectionActionState {
  final String actionType;

  const InspectionActionLoading(this.actionType);
}

class InspectionActionSuccess extends InspectionActionState {
  final String message;

  const InspectionActionSuccess(this.message);
}

class InspectionActionError extends InspectionActionState {
  final String errorMessage;

  const InspectionActionError(this.errorMessage);
}

/// Controller for executing M5-09/M5-10 Owner inspection and reinspection decisions
/// and refreshing dependent Riverpod providers.
class WorkspaceInspectionNotifier extends Notifier<InspectionActionState> {
  @override
  InspectionActionState build() => const InspectionActionIdle();

  Future<bool> acceptTask({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  }) async {
    state = const InspectionActionLoading('Accepting Task...');

    try {
      final repo = ref.read(workspaceRepositoryProvider);

      await repo.acceptTaskWork(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        version: version,
      );

      // Refresh milestone details, milestone list and project overview.
      _invalidateAfterTaskMutation(projectId, milestoneId, taskId);

      state = const InspectionActionSuccess(
        'Task successfully verified and accepted.',
      );

      return true;
    } catch (e) {
      state = InspectionActionError(e.toString());
      return false;
    }
  }

  Future<bool> flagIssue({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required String issueNote,
    required String issueTitle,
  }) async {
    state = const InspectionActionLoading('Flagging Issue...');

    try {
      final repo = ref.read(workspaceRepositoryProvider);

      await repo.flagTaskIssue(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        version: version,
        issueNote: issueNote,
        issueTitle: issueTitle,
      );

      // Refresh milestone details, milestone list and project overview.
      _invalidateAfterTaskMutation(projectId, milestoneId, taskId);

      state = const InspectionActionSuccess(
        'Issue flagged to contractor PM for rectification.',
      );

      return true;
    } catch (e) {
      state = InspectionActionError(e.toString());
      return false;
    }
  }

  /// M5-10: Reinspect a task with new PM-published evidence.
  Future<bool> reinspectTask({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required bool accept,
    String? furtherIssueNote,
  }) async {
    state = InspectionActionLoading(
      accept ? 'Accepting Reinspection...' : 'Flagging Further Defect...',
    );

    try {
      final repo = ref.read(workspaceRepositoryProvider);

      await repo.reinspectTaskWork(
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        version: version,
        accept: accept,
        furtherIssueNote: furtherIssueNote,
      );

      _invalidateAfterTaskMutation(projectId, milestoneId, taskId);

      state = InspectionActionSuccess(
        accept
            ? 'Corrected work successfully accepted.'
            : 'Further issue flagged to contractor.',
      );

      return true;
    } catch (e) {
      state = InspectionActionError(e.toString());
      return false;
    }
  }

  /// M5-10: Mark a revision notification as read.
  Future<bool> markNotificationRead({
    required String projectId,
    required String notificationId,
  }) async {
    try {
      final repo = ref.read(workspaceRepositoryProvider);
      await repo.markNotificationAsRead(
        projectId: projectId,
        notificationId: notificationId,
      );
      ref.invalidate(revisionNotificationsProvider(projectId));
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  }) async {
    state = const InspectionActionLoading(
      'Signing Off Milestone Quality...',
    );

    try {
      final repo = ref.read(workspaceRepositoryProvider);

      await repo.acceptMilestoneQuality(
        projectId: projectId,
        milestoneId: milestoneId,
      );

      // Refresh milestone details, milestone list and project overview.
      ref.invalidate(
        workspaceMilestoneDetailProvider(
          MilestoneQueryKey(
            projectId: projectId,
            milestoneId: milestoneId,
          ),
        ),
      );

      ref.invalidate(workspaceMilestonesProvider(projectId));
      ref.invalidate(workspaceProjectProvider(projectId));

      state = const InspectionActionSuccess(
        'Milestone quality accepted.',
      );

      return true;
    } catch (e) {
      state = InspectionActionError(e.toString());
      return false;
    }
  }

  Future<bool> runVisualPrecheck({
    required String projectId,
    required String milestoneId,
    String? stageHint,
    List<String>? photoAssetIds,
  }) async {
    state = const InspectionActionLoading('Running AI Visual Pre-Check...');
    try {
      final repo = ref.read(workspaceRepositoryProvider);
      await repo.runMilestoneVisualPrecheck(
        projectId: projectId,
        milestoneId: milestoneId,
        stageHint: stageHint,
        photoAssetIds: photoAssetIds,
      );
      ref.invalidate(
        workspaceMilestoneDetailProvider(
          MilestoneQueryKey(projectId: projectId, milestoneId: milestoneId),
        ),
      );
      ref.invalidate(workspaceMilestonesProvider(projectId));
      ref.invalidate(workspaceProjectProvider(projectId));
      state = const InspectionActionSuccess('AI Visual Pre-Check completed.');
      return true;
    } catch (e) {
      state = InspectionActionError(e.toString());
      return false;
    }
  }

  void _invalidateAfterTaskMutation(
    String projectId,
    String milestoneId,
    String taskId,
  ) {
    ref.invalidate(
      workspaceMilestoneDetailProvider(
        MilestoneQueryKey(
          projectId: projectId,
          milestoneId: milestoneId,
        ),
      ),
    );
    ref.invalidate(
      taskRectificationHistoryProvider(
        TaskQueryKey(
          projectId: projectId,
          milestoneId: milestoneId,
          taskId: taskId,
        ),
      ),
    );
    ref.invalidate(
      taskEvidenceRevisionsProvider(
        TaskQueryKey(
          projectId: projectId,
          milestoneId: milestoneId,
          taskId: taskId,
        ),
      ),
    );
    ref.invalidate(workspaceMilestonesProvider(projectId));
    ref.invalidate(workspaceProjectProvider(projectId));
    ref.invalidate(revisionNotificationsProvider(projectId));
  }

  void reset() {
    state = const InspectionActionIdle();
  }
}

final workspaceInspectionNotifierProvider =
    NotifierProvider<WorkspaceInspectionNotifier, InspectionActionState>(
  WorkspaceInspectionNotifier.new,
);

// ==========================================
// M6-07: CONTROLLED DRAWINGS & DOCUMENTS PROVIDERS
// ==========================================

/// Query key for filtering published documents per project and category.
class DocumentFilterQueryKey {
  final String projectId;
  final String? category;

  const DocumentFilterQueryKey({
    required this.projectId,
    this.category,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentFilterQueryKey &&
          runtimeType == other.runtimeType &&
          projectId == other.projectId &&
          category == other.category;

  @override
  int get hashCode => Object.hash(projectId, category);
}

/// Query key for document detail, revisions, and comments.
class DocumentQueryKey {
  final String projectId;
  final String documentId;

  const DocumentQueryKey({
    required this.projectId,
    required this.documentId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentQueryKey &&
          runtimeType == other.runtimeType &&
          projectId == other.projectId &&
          documentId == other.documentId;

  @override
  int get hashCode => Object.hash(projectId, documentId);
}

/// FutureProvider that fetches published documents for Owner tab view (OWN-SCR-021).
/// Private PM drafts are excluded by the repository contract.
final projectDocumentsProvider =
    FutureProvider.family<List<ProjectDocument>, DocumentFilterQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getProjectDocuments(key.projectId, category: key.category);
});

/// FutureProvider that fetches document detail and metadata (OWN-SCR-022).
final documentDetailProvider =
    FutureProvider.family<ProjectDocument, DocumentQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getDocumentDetail(key.projectId, key.documentId);
});

/// FutureProvider that fetches published revision history for a document.
/// Prior revisions are labeled; draft revisions are hidden.
final documentRevisionsProvider =
    FutureProvider.family<List<DocumentRevision>, DocumentQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getDocumentRevisions(key.projectId, key.documentId);
});

/// FutureProvider that fetches technical sheet comments for a document.
final documentCommentsProvider =
    FutureProvider.family<List<DocumentComment>, DocumentQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getDocumentComments(key.projectId, key.documentId);
});

/// Notifier for category filtering in DocumentsTabView ('All', 'Architectural', 'Structural', 'MEP', etc.)
class DocumentCategoryNotifier extends Notifier<String> {
  @override
  String build() => 'All';

  void setCategory(String category) {
    state = category;
  }
}

final workspaceDocumentCategoryFilterProvider =
    NotifierProvider<DocumentCategoryNotifier, String>(
  DocumentCategoryNotifier.new,
);

/// Action state for document operations (acknowledgment and sheet comments).
sealed class DocumentActionState {
  const DocumentActionState();
}

class DocumentActionIdle extends DocumentActionState {
  const DocumentActionIdle();
}

class DocumentActionLoading extends DocumentActionState {
  const DocumentActionLoading();
}

class DocumentActionSuccess extends DocumentActionState {
  final String message;
  const DocumentActionSuccess(this.message);
}

class DocumentActionError extends DocumentActionState {
  final String message;
  final bool isConflict;
  final bool isForbidden;
  const DocumentActionError(
    this.message, {
    this.isConflict = false,
    this.isForbidden = false,
  });
}

/// Notifier handling exact-revision acknowledgment and technical comment submission.
class WorkspaceDocumentActionNotifier extends Notifier<DocumentActionState> {
  @override
  DocumentActionState build() => const DocumentActionIdle();

  /// Download a document revision to permitted storage and return its canonical path.
  Future<String?> downloadDocument({
    required String projectId,
    required String documentId,
    required int revisionNumber,
    String? targetDirectoryPath,
  }) async {
    state = const DocumentActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      final path = await repository.downloadDocumentRevision(
        projectId: projectId,
        documentId: documentId,
        revisionNumber: revisionNumber,
        targetDirectoryPath: targetDirectoryPath,
      );
      state = DocumentActionSuccess('Downloaded to $path');
      return path;
    } on ForbiddenException catch (e) {
      state = DocumentActionError(e.message, isForbidden: true);
      return null;
    } on ConflictException catch (e) {
      state = DocumentActionError(e.message, isConflict: true);
      return null;
    } catch (e) {
      final msg = e.toString();
      final isConflict = msg.contains('409') ||
          msg.toLowerCase().contains('withdrawn') ||
          msg.toLowerCase().contains('conflict');
      final isForbidden = msg.contains('403') ||
          msg.toLowerCase().contains('forbidden') ||
          msg.toLowerCase().contains('denied') ||
          msg.toLowerCase().contains('not permitted') ||
          msg.toLowerCase().contains('restricted');
      state = DocumentActionError(msg, isConflict: isConflict, isForbidden: isForbidden);
      return null;
    }
  }

  /// Acknowledge a specific published revision.
  /// Enforces exact-revision matching; catches ConflictException (409) on stale revision.
  Future<bool> acknowledgeRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
  }) async {
    state = const DocumentActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.acknowledgeDocumentRevision(
        projectId: projectId,
        documentId: documentId,
        revisionNumber: revisionNumber,
      );

      _invalidateDocument(projectId, documentId);
      state = DocumentActionSuccess('Revision acknowledged successfully.');
      return true;
    } on ConflictException catch (e) {
      state = DocumentActionError(e.message, isConflict: true);
      return false;
    } catch (e) {
      final isConflict = e.toString().contains('409') ||
          e.toString().toLowerCase().contains('stale') ||
          e.toString().toLowerCase().contains('conflict') ||
          e.toString().toLowerCase().contains('modified by another user');
      state = DocumentActionError(e.toString(), isConflict: isConflict);
      return false;
    }
  }

  /// Submit a technical clarification sheet comment.
  Future<bool> submitComment({
    required String projectId,
    required String documentId,
    required String comment,
    int? revisionNumber,
  }) async {
    state = const DocumentActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.submitDocumentComment(
        projectId: projectId,
        documentId: documentId,
        comment: comment,
        revisionNumber: revisionNumber,
      );

      _invalidateDocument(projectId, documentId);
      state = const DocumentActionSuccess('Comment submitted.');
      return true;
    } catch (e) {
      state = DocumentActionError(e.toString());
      return false;
    }
  }

  void _invalidateDocument(String projectId, String documentId) {
    ref.invalidate(
      documentDetailProvider(
        DocumentQueryKey(projectId: projectId, documentId: documentId),
      ),
    );
    ref.invalidate(
      documentRevisionsProvider(
        DocumentQueryKey(projectId: projectId, documentId: documentId),
      ),
    );
    ref.invalidate(
      documentCommentsProvider(
        DocumentQueryKey(projectId: projectId, documentId: documentId),
      ),
    );
    ref.invalidate(projectDocumentsProvider);
  }

  void reset() {
    state = const DocumentActionIdle();
  }
}

final workspaceDocumentActionNotifierProvider =
    NotifierProvider<WorkspaceDocumentActionNotifier, DocumentActionState>(
  WorkspaceDocumentActionNotifier.new,
);

// ==========================================
// M6-11: OWNER FINANCE & CLAIMS PROVIDERS
// ==========================================

/// FutureProvider that fetches the Executive Financial Summary for [projectId].
final workspaceFinanceSummaryProvider =
    FutureProvider.family<OwnerFinanceSummary, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getFinanceSummary(projectId);
});

/// Filter options for claims queue in FinanceTabView.
enum ClaimFilterOption {
  all,
  paid,
  inTransit,
  pending,
}

/// Notifier for claim filtering (All, Paid, In Transit, Pending).
class ClaimFilterNotifier extends Notifier<ClaimFilterOption> {
  @override
  ClaimFilterOption build() => ClaimFilterOption.all;

  void setFilter(ClaimFilterOption option) {
    state = option;
  }
}

final workspaceClaimFilterProvider =
    NotifierProvider<ClaimFilterNotifier, ClaimFilterOption>(
  ClaimFilterNotifier.new,
);

/// FutureProvider that fetches all eligible submitted claims for [projectId].
final workspaceClaimsProvider =
    FutureProvider.family<List<ProjectClaim>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getProjectClaims(projectId);
});

/// Query key for family provider scoping a single milestone claim detail.
class ClaimQueryKey {
  final String projectId;
  final String claimId;

  const ClaimQueryKey({
    required this.projectId,
    required this.claimId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClaimQueryKey &&
          runtimeType == other.runtimeType &&
          projectId == other.projectId &&
          claimId == other.claimId;

  @override
  int get hashCode => Object.hash(projectId, claimId);
}

/// FutureProvider that fetches a single milestone claim detail for [ClaimQueryKey].
final workspaceClaimDetailProvider =
    FutureProvider.family<ProjectClaim, ClaimQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getClaimDetail(key.projectId, key.claimId);
});

/// FutureProvider that fetches payment history ledger for [projectId].
final workspacePaymentHistoryProvider =
    FutureProvider.family<List<ExternalPaymentRecord>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getPaymentHistory(projectId);
});

/// FutureProvider that fetches payment records for a specific claim.
final workspaceClaimPaymentsProvider =
    FutureProvider.family<List<ExternalPaymentRecord>, ClaimQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getPaymentHistory(key.projectId, claimId: key.claimId);
});

/// State representation for financial mutations (claim decision, payment sent record).
sealed class FinanceActionState {
  const FinanceActionState();
}

class FinanceActionIdle extends FinanceActionState {
  const FinanceActionIdle();
}

class FinanceActionLoading extends FinanceActionState {
  const FinanceActionLoading();
}

class FinanceActionSuccess extends FinanceActionState {
  final String message;
  const FinanceActionSuccess(this.message);
}

class FinanceActionError extends FinanceActionState {
  final String message;
  const FinanceActionError(this.message);
}

/// Notifier executing financial decisions & external transfer recordings.
class WorkspaceFinanceActionNotifier extends Notifier<FinanceActionState> {
  @override
  FinanceActionState build() => const FinanceActionIdle();

  /// Approve a submitted milestone claim.
  Future<bool> approveClaim({
    required String projectId,
    required String claimId,
    required int version,
  }) async {
    state = const FinanceActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.approveClaim(
        projectId: projectId,
        claimId: claimId,
        version: version,
      );

      _invalidateFinance(projectId, claimId);
      state = const FinanceActionSuccess('Milestone claim approved successfully.');
      return true;
    } catch (e) {
      state = FinanceActionError(e.toString());
      return false;
    }
  }

  /// Reject a claim or request clarification with mandatory reason.
  Future<bool> rejectClaim({
    required String projectId,
    required String claimId,
    required int version,
    required String reason,
  }) async {
    state = const FinanceActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.rejectClaim(
        projectId: projectId,
        claimId: claimId,
        version: version,
        reason: reason,
      );

      _invalidateFinance(projectId, claimId);
      state = const FinanceActionSuccess('Claim returned with feedback.');
      return true;
    } catch (e) {
      state = FinanceActionError(e.toString());
      return false;
    }
  }

  /// Record an external bank transfer proof.
  Future<bool> recordExternalPaymentSent({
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
    state = const FinanceActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.recordExternalPaymentSent(
        projectId: projectId,
        claimId: claimId,
        amountSentCents: amountSentCents,
        paymentMethod: paymentMethod,
        referenceNumber: referenceNumber,
        bankName: bankName,
        paymentDate: paymentDate,
        receiptDocumentName: receiptDocumentName,
        receiptAssetPath: receiptAssetPath,
        slipFileAssetId: slipFileAssetId,
        receiptMimeType: receiptMimeType,
      );

      _invalidateFinance(projectId, claimId);
      state = const FinanceActionSuccess(
        'External payment recorded. Awaiting contractor bank verification.',
      );
      return true;
    } catch (e) {
      state = FinanceActionError(e.toString());
      return false;
    }
  }

  /// Test / Simulation Helper: Simulate PM verifying bank receipt.
  Future<bool> simulatePmVerifyBankPayment({
    required String projectId,
    required String paymentRecordId,
    required int verifiedAmountCents,
    String? receiptNumber,
    String? claimId,
  }) async {
    state = const FinanceActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.simulatePmVerifyBankPayment(
        projectId: projectId,
        paymentRecordId: paymentRecordId,
        verifiedAmountCents: verifiedAmountCents,
        receiptNumber: receiptNumber,
      );

      _invalidateFinance(projectId, claimId ?? '');
      state = const FinanceActionSuccess('Payment verified and reconciled by PM.');
      return true;
    } catch (e) {
      state = FinanceActionError(e.toString());
      return false;
    }
  }

  void _invalidateFinance(String projectId, String claimId) {
    ref.invalidate(workspaceFinanceSummaryProvider(projectId));
    ref.invalidate(workspaceClaimsProvider(projectId));
    if (claimId.isNotEmpty) {
      ref.invalidate(
        workspaceClaimDetailProvider(
          ClaimQueryKey(projectId: projectId, claimId: claimId),
        ),
      );
      ref.invalidate(
        workspaceClaimPaymentsProvider(
          ClaimQueryKey(projectId: projectId, claimId: claimId),
        ),
      );
    }
    ref.invalidate(workspacePaymentHistoryProvider(projectId));
    ref.invalidate(workspaceProjectProvider(projectId));
  }

  void reset() {
    state = const FinanceActionIdle();
  }
}

final workspaceFinanceActionNotifierProvider =
    NotifierProvider<WorkspaceFinanceActionNotifier, FinanceActionState>(
  WorkspaceFinanceActionNotifier.new,
);

// ==========================================
// M6-14: SCOPE VARIATIONS & CONTRACT IMPACT
// ==========================================

/// FutureProvider that fetches all Owner-visible variations for a project.
final workspaceVariationsProvider =
    FutureProvider.family<List<ProjectVariation>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getProjectVariations(projectId);
});

/// Variation Filter Option enum for list filtering tabs.
enum VariationFilterOption {
  all,
  pendingDecision,
  inReview,
  approved,
  rejected,
}

/// Notifier for managing the active variation list filter selection.
class VariationFilterNotifier extends Notifier<VariationFilterOption> {
  @override
  VariationFilterOption build() => VariationFilterOption.all;

  void setFilter(VariationFilterOption filter) {
    state = filter;
  }
}

final workspaceVariationFilterProvider =
    NotifierProvider<VariationFilterNotifier, VariationFilterOption>(
  VariationFilterNotifier.new,
);

/// FutureProvider that provides filtered variations based on active filter.
final workspaceFilteredVariationsProvider =
    FutureProvider.family<List<ProjectVariation>, String>((ref, projectId) async {
  final variations = await ref.watch(workspaceVariationsProvider(projectId).future);
  final filter = ref.watch(workspaceVariationFilterProvider);

  switch (filter) {
    case VariationFilterOption.all:
      return variations;
    case VariationFilterOption.pendingDecision:
      return variations.where((v) => v.status.isPendingDecision).toList();
    case VariationFilterOption.inReview:
      return variations.where((v) => v.status.isInReview).toList();
    case VariationFilterOption.approved:
      return variations.where((v) => v.status.isApproved).toList();
    case VariationFilterOption.rejected:
      return variations.where((v) => v.status.isRejectedOrWithdrawn).toList();
  }
});

/// Scoped query key for single variation operations.
class VariationQueryKey {
  final String projectId;
  final String variationId;

  const VariationQueryKey({
    required this.projectId,
    required this.variationId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VariationQueryKey &&
          runtimeType == other.runtimeType &&
          projectId == other.projectId &&
          variationId == other.variationId;

  @override
  int get hashCode => Object.hash(projectId, variationId);
}

/// FutureProvider that fetches single variation detail including assessment & scope.
final workspaceVariationDetailProvider =
    FutureProvider.family<ProjectVariation, VariationQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getVariationDetail(key.projectId, key.variationId);
});

/// FutureProvider that computes the resulting contract impact projection for a variation.
final workspaceContractImpactProvider =
    FutureProvider.family<ContractImpactProjection, VariationQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getContractImpactProjection(
    key.projectId,
    variationId: key.variationId,
  );
});

/// Sealed states for Variation actions (submit, approve, reject, clarify, withdraw).
sealed class VariationActionState {
  const VariationActionState();
}

class VariationActionIdle extends VariationActionState {
  const VariationActionIdle();
}

class VariationActionLoading extends VariationActionState {
  const VariationActionLoading();
}

class VariationActionSuccess extends VariationActionState {
  final String message;
  const VariationActionSuccess(this.message);
}

class VariationActionError extends VariationActionState {
  final String error;
  const VariationActionError(this.error);
}

/// Notifier executing M6-14 variation actions and managing optimistic state updates.
class WorkspaceVariationActionNotifier extends Notifier<VariationActionState> {
  @override
  VariationActionState build() => const VariationActionIdle();

  /// Submit a formal scope change request (Form F14).
  Future<bool> submitScopeChangeRequest({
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
    state = const VariationActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.submitScopeChangeRequest(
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

      _invalidateVariations(projectId, '');
      state = const VariationActionSuccess(
        'Scope change request submitted. Awaiting Contractor assessment.',
      );
      return true;
    } catch (e) {
      state = VariationActionError(e.toString());
      return false;
    }
  }

  /// Formally approve an assessed variation and apply to contract baseline.
  Future<bool> approveVariation({
    required String projectId,
    required String variationId,
    required int version,
  }) async {
    state = const VariationActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.approveVariation(
        projectId: projectId,
        variationId: variationId,
        version: version,
      );

      _invalidateVariations(projectId, variationId);
      state = const VariationActionSuccess(
        'Variation approved. Active project contract baseline updated.',
      );
      return true;
    } catch (e) {
      state = VariationActionError(e.toString());
      return false;
    }
  }

  /// Formally reject an assessed variation with mandatory justification.
  Future<bool> rejectVariation({
    required String projectId,
    required String variationId,
    required int version,
    required String reason,
  }) async {
    state = const VariationActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.rejectVariation(
        projectId: projectId,
        variationId: variationId,
        version: version,
        reason: reason,
      );

      _invalidateVariations(projectId, variationId);
      state = const VariationActionSuccess('Variation proposal rejected.');
      return true;
    } catch (e) {
      state = VariationActionError(e.toString());
      return false;
    }
  }

  /// Request clarification or return variation with notes.
  Future<bool> requestVariationClarification({
    required String projectId,
    required String variationId,
    required int version,
    required String clarificationNote,
  }) async {
    state = const VariationActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.requestVariationClarification(
        projectId: projectId,
        variationId: variationId,
        version: version,
        clarificationNote: clarificationNote,
      );

      _invalidateVariations(projectId, variationId);
      state = const VariationActionSuccess('Clarification note sent to Contractor PM.');
      return true;
    } catch (e) {
      state = VariationActionError(e.toString());
      return false;
    }
  }

  /// Withdraw / cancel an open Owner variation request.
  Future<bool> withdrawVariationRequest({
    required String projectId,
    required String variationId,
    required int version,
  }) async {
    state = const VariationActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.withdrawVariationRequest(
        projectId: projectId,
        variationId: variationId,
        version: version,
      );

      _invalidateVariations(projectId, variationId);
      state = const VariationActionSuccess('Variation request withdrawn.');
      return true;
    } catch (e) {
      state = VariationActionError(e.toString());
      return false;
    }
  }

  /// Simulation helper for test harness
  Future<bool> simulatePmAssessVariation({
    required String projectId,
    required String variationId,
    required int costImpactCents,
    required int scheduleDays,
    required String contractorNotes,
    int? newVersion,
  }) async {
    state = const VariationActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.simulatePmAssessVariation(
        projectId: projectId,
        variationId: variationId,
        costImpactCents: costImpactCents,
        scheduleDays: scheduleDays,
        contractorNotes: contractorNotes,
        newVersion: newVersion,
      );

      _invalidateVariations(projectId, variationId);
      state = const VariationActionSuccess('Contractor assessment published.');
      return true;
    } catch (e) {
      state = VariationActionError(e.toString());
      return false;
    }
  }

  void _invalidateVariations(String projectId, String variationId) {
    ref.invalidate(workspaceVariationsProvider(projectId));
    ref.invalidate(workspaceFilteredVariationsProvider(projectId));
    if (variationId.isNotEmpty) {
      ref.invalidate(
        workspaceVariationDetailProvider(
          VariationQueryKey(projectId: projectId, variationId: variationId),
        ),
      );
      ref.invalidate(
        workspaceContractImpactProvider(
          VariationQueryKey(projectId: projectId, variationId: variationId),
        ),
      );
    }
    // Also invalidate project and finance summary so baseline changes reflect immediately
    ref.invalidate(workspaceFinanceSummaryProvider(projectId));
    ref.invalidate(workspaceProjectProvider(projectId));
  }

  void reset() {
    state = const VariationActionIdle();
  }
}

final workspaceVariationActionNotifierProvider =
    NotifierProvider<WorkspaceVariationActionNotifier, VariationActionState>(
  WorkspaceVariationActionNotifier.new,
);

// ==========================================
// M6-18: MATERIAL & FINISH DECISIONS (OWN-SCR-026 & 027)
// ==========================================

/// FutureProvider that fetches all published decisions for a project.
final workspaceDecisionsProvider =
    FutureProvider.family<List<OwnerDecisionItem>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getProjectDecisions(projectId);
});

/// Filter option for Decision Centre list view.
enum DecisionFilterOption {
  all,
  pending,
  approved,
  rejected,
  paymentSent;

  String get label {
    switch (this) {
      case DecisionFilterOption.all:
        return 'All';
      case DecisionFilterOption.pending:
        return 'Pending';
      case DecisionFilterOption.approved:
        return 'Approved';
      case DecisionFilterOption.rejected:
        return 'Rejected';
      case DecisionFilterOption.paymentSent:
        return 'Payment Sent';
    }
  }
}

/// Notifier managing active Decision Centre filter.
class DecisionFilterNotifier extends Notifier<DecisionFilterOption> {
  @override
  DecisionFilterOption build() => DecisionFilterOption.all;

  void setFilter(DecisionFilterOption filter) {
    state = filter;
  }
}

final workspaceDecisionFilterProvider =
    NotifierProvider<DecisionFilterNotifier, DecisionFilterOption>(
  DecisionFilterNotifier.new,
);

/// Filtered decisions based on active filter.
final workspaceFilteredDecisionsProvider =
    FutureProvider.family<List<OwnerDecisionItem>, String>((ref, projectId) async {
  final decisions = await ref.watch(workspaceDecisionsProvider(projectId).future);
  final filter = ref.watch(workspaceDecisionFilterProvider);

  switch (filter) {
    case DecisionFilterOption.all:
      return decisions;
    case DecisionFilterOption.pending:
      return decisions.where((d) => d.status.isPending).toList();
    case DecisionFilterOption.approved:
      return decisions.where((d) => d.status.isApproved).toList();
    case DecisionFilterOption.rejected:
      return decisions.where((d) => d.status.isRejected).toList();
    case DecisionFilterOption.paymentSent:
      return decisions
          .where((d) => d.status.isPaymentSent || d.status.isPaidAcknowledged)
          .toList();
  }
});

/// Provider for badge count of pending decisions on Actions Hub.
final workspacePendingDecisionsCountProvider =
    FutureProvider.family<int, String>((ref, projectId) async {
  final decisions = await ref.watch(workspaceDecisionsProvider(projectId).future);
  return decisions.where((d) => d.status.isPending).length;
});

/// Scoped query key for single decision detail lookup.
class DecisionQueryKey {
  final String projectId;
  final String decisionId;

  const DecisionQueryKey({
    required this.projectId,
    required this.decisionId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DecisionQueryKey &&
          runtimeType == other.runtimeType &&
          projectId == other.projectId &&
          decisionId == other.decisionId;

  @override
  int get hashCode => Object.hash(projectId, decisionId);
}

/// FutureProvider that fetches single decision detail item.
final workspaceDecisionDetailProvider =
    FutureProvider.family<OwnerDecisionItem, DecisionQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getDecisionDetail(key.projectId, key.decisionId);
});

/// Sealed states for decision actions.
sealed class DecisionActionState {
  const DecisionActionState();
}

class DecisionActionIdle extends DecisionActionState {
  const DecisionActionIdle();
}

class DecisionActionLoading extends DecisionActionState {
  const DecisionActionLoading();
}

class DecisionActionSuccess extends DecisionActionState {
  final String message;
  const DecisionActionSuccess(this.message);
}

class DecisionActionError extends DecisionActionState {
  final String error;
  const DecisionActionError(this.error);
}

/// Notifier executing M6-18 decision actions (confirm, reject, standard spec, advance proof).
class WorkspaceDecisionActionNotifier extends Notifier<DecisionActionState> {
  @override
  DecisionActionState build() => const DecisionActionIdle();

  /// Owner selects a curated finish option.
  Future<bool> selectOption({
    required String projectId,
    required String decisionId,
    required int version,
    required String optionId,
    String? notes,
  }) async {
    state = const DecisionActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.selectDecisionOption(
        projectId: projectId,
        decisionId: decisionId,
        version: version,
        optionId: optionId,
        notes: notes,
      );

      _invalidate(projectId, decisionId);
      state = const DecisionActionSuccess('Finish selection confirmed.');
      return true;
    } catch (e) {
      state = DecisionActionError(e.toString());
      return false;
    }
  }

  /// Owner rejects curated finish options with mandatory reason.
  Future<bool> rejectOptions({
    required String projectId,
    required String decisionId,
    required int version,
    required String reason,
  }) async {
    state = const DecisionActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.rejectDecisionOptions(
        projectId: projectId,
        decisionId: decisionId,
        version: version,
        reason: reason,
      );

      _invalidate(projectId, decisionId);
      state = const DecisionActionSuccess('Decision options rejected.');
      return true;
    } catch (e) {
      state = DecisionActionError(e.toString());
      return false;
    }
  }

  /// Owner decides on a standard material specification.
  Future<bool> decideStandardMaterial({
    required String projectId,
    required String decisionId,
    required int version,
    required bool approve,
    String? notes,
    String? rejectionReason,
  }) async {
    state = const DecisionActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.decideStandardMaterial(
        projectId: projectId,
        decisionId: decisionId,
        version: version,
        approve: approve,
        notes: notes,
        rejectionReason: rejectionReason,
      );

      _invalidate(projectId, decisionId);
      state = DecisionActionSuccess(
        approve ? 'Standard specification approved.' : 'Standard specification rejected.',
      );
      return true;
    } catch (e) {
      state = DecisionActionError(e.toString());
      return false;
    }
  }

  /// Owner records external bank payment sent for material advance.
  Future<bool> recordMaterialAdvancePaymentSent({
    required String projectId,
    required String decisionId,
    required int version,
    required int amountCents,
    required String referenceNumber,
    required DateTime dateSent,
    String? receiptName,
    String? note,
  }) async {
    state = const DecisionActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.recordMaterialAdvancePaymentSent(
        projectId: projectId,
        decisionId: decisionId,
        version: version,
        amountCents: amountCents,
        referenceNumber: referenceNumber,
        dateSent: dateSent,
        receiptName: receiptName,
        note: note,
      );

      _invalidate(projectId, decisionId);
      state = const DecisionActionSuccess(
        'Advance payment recorded. Awaiting Contractor bank verification.',
      );
      return true;
    } catch (e) {
      state = DecisionActionError(e.toString());
      return false;
    }
  }

  /// Simulation helper for tests
  Future<bool> simulatePmVerifyMaterialAdvancePayment({
    required String projectId,
    required String decisionId,
    required int verifiedAmountCents,
    String? receiptNumber,
  }) async {
    state = const DecisionActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.simulatePmVerifyMaterialAdvancePayment(
        projectId: projectId,
        decisionId: decisionId,
        verifiedAmountCents: verifiedAmountCents,
        receiptNumber: receiptNumber,
      );

      _invalidate(projectId, decisionId);
      state = const DecisionActionSuccess('Material advance payment verified by Contractor PM.');
      return true;
    } catch (e) {
      state = DecisionActionError(e.toString());
      return false;
    }
  }

  void _invalidate(String projectId, String decisionId) {
    ref.invalidate(workspaceDecisionsProvider(projectId));
    ref.invalidate(workspaceFilteredDecisionsProvider(projectId));
    ref.invalidate(workspacePendingDecisionsCountProvider(projectId));
    ref.invalidate(
      workspaceDecisionDetailProvider(
        DecisionQueryKey(projectId: projectId, decisionId: decisionId),
      ),
    );
  }

  void reset() {
    state = const DecisionActionIdle();
  }
}

final workspaceDecisionActionNotifierProvider =
    NotifierProvider<WorkspaceDecisionActionNotifier, DecisionActionState>(
  WorkspaceDecisionActionNotifier.new,
);

// ==========================================
// M6-18: PROJECT CHAT & MESSAGING (OWN-SCR-030)
// ==========================================

/// FutureProvider that fetches the Owner–PM conversation thread.
final workspaceChatThreadProvider =
    FutureProvider.family<ProjectChatThread, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getProjectChatThread(projectId);
});

/// Query key for project chat messages.
class ChatQueryKey {
  final String projectId;
  final String threadId;

  const ChatQueryKey({
    required this.projectId,
    required this.threadId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatQueryKey &&
          runtimeType == other.runtimeType &&
          projectId == other.projectId &&
          threadId == other.threadId;

  @override
  int get hashCode => Object.hash(projectId, threadId);
}

/// FutureProvider that fetches messages for a project thread.
final workspaceChatMessagesProvider =
    FutureProvider.family<List<ProjectChatMessage>, ChatQueryKey>((ref, key) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getChatMessages(key.projectId, key.threadId);
});

/// Active read-language filter notifier for AiChatLanguageFilterBar.
class ChatReadLanguageNotifier extends Notifier<String> {
  @override
  String build() => 'original'; // 'original', 'en', 'ta', 'si'

  void setLanguage(String lang) {
    state = lang;
  }
}

final workspaceChatReadLanguageProvider =
    NotifierProvider<ChatReadLanguageNotifier, String>(
  ChatReadLanguageNotifier.new,
);

/// Sealed states for chat messaging actions.
sealed class ChatActionState {
  const ChatActionState();
}

class ChatActionIdle extends ChatActionState {
  const ChatActionIdle();
}

class ChatActionSending extends ChatActionState {
  const ChatActionSending();
}

class ChatActionSuccess extends ChatActionState {
  final ProjectChatMessage message;
  const ChatActionSuccess(this.message);
}

class ChatActionError extends ChatActionState {
  final String error;
  const ChatActionError(this.error);
}

/// Notifier executing chat message sending, offline retry, and AI translation/formalization.
class WorkspaceChatActionNotifier extends Notifier<ChatActionState> {
  @override
  ChatActionState build() => const ChatActionIdle();

  /// Send message with idempotency key and offline retry support.
  Future<ProjectChatMessage?> sendMessage({
    required String projectId,
    required String threadId,
    required String text,
    String? idempotencyKey,
    List<MessageAttachment>? attachments,
  }) async {
    state = const ChatActionSending();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      final sent = await repository.sendChatMessage(
        projectId: projectId,
        threadId: threadId,
        text: text,
        idempotencyKey: idempotencyKey,
        attachments: attachments,
      );

      ref.invalidate(
        workspaceChatMessagesProvider(
          ChatQueryKey(projectId: projectId, threadId: threadId),
        ),
      );
      ref.invalidate(workspaceChatThreadProvider(projectId));
      state = ChatActionSuccess(sent);
      return sent;
    } catch (e) {
      state = ChatActionError(e.toString());
      return null;
    }
  }

  /// Phase-2 Trilingual AI: Translate existing message.
  Future<String?> translateMessage({
    required String projectId,
    required String threadId,
    required String messageId,
    required String targetLanguage,
  }) async {
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      return await repository.translateChatMessage(
        projectId: projectId,
        threadId: threadId,
        messageId: messageId,
        targetLanguage: targetLanguage,
      );
    } catch (e) {
      state = ChatActionError(e.toString());
      return null;
    }
  }

  /// Phase-2 Trilingual AI: Polish/translate draft to formal English.
  Future<String?> polishDraftForContractor({
    required String projectId,
    required String draftText,
    required String sourceLanguage,
  }) async {
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      return await repository.polishDraftForContractor(
        projectId: projectId,
        draftText: draftText,
        sourceLanguage: sourceLanguage,
      );
    } catch (e) {
      state = ChatActionError(e.toString());
      return null;
    }
  }

  void reset() {
    state = const ChatActionIdle();
  }
}

final workspaceChatActionNotifierProvider =
    NotifierProvider<WorkspaceChatActionNotifier, ChatActionState>(
  WorkspaceChatActionNotifier.new,
);

// ==========================================
// M6-18: NOTIFICATION CENTRE & DEEP LINKS (OWN-SCR-032)
// ==========================================

/// Category filter for notification inbox.
enum NotificationFilterOption {
  all,
  unread,
  approvals,
  finance,
  chat,
  tender;

  String get label {
    switch (this) {
      case NotificationFilterOption.all:
        return 'All';
      case NotificationFilterOption.unread:
        return 'Unread';
      case NotificationFilterOption.approvals:
        return 'Approvals';
      case NotificationFilterOption.finance:
        return 'Finance';
      case NotificationFilterOption.chat:
        return 'Messages';
      case NotificationFilterOption.tender:
        return 'Tenders';
    }
  }
}

class NotificationFilterNotifier extends Notifier<NotificationFilterOption> {
  @override
  NotificationFilterOption build() => NotificationFilterOption.all;

  void setFilter(NotificationFilterOption filter) {
    state = filter;
  }
}

final appNotificationFilterProvider =
    NotifierProvider<NotificationFilterNotifier, NotificationFilterOption>(
  NotificationFilterNotifier.new,
);

/// FutureProvider that fetches all notifications with optional project scoping.
final appNotificationsProvider =
    FutureProvider.family<List<AppNotificationItem>, String?>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getNotifications(projectId: projectId);
});

/// Filtered notifications list.
final filteredAppNotificationsProvider =
    FutureProvider.family<List<AppNotificationItem>, String?>((ref, projectId) async {
  final notifications = await ref.watch(appNotificationsProvider(projectId).future);
  final filter = ref.watch(appNotificationFilterProvider);

  switch (filter) {
    case NotificationFilterOption.all:
      return notifications;
    case NotificationFilterOption.unread:
      return notifications.where((n) => !n.isRead).toList();
    case NotificationFilterOption.approvals:
      return notifications.where((n) => n.category == NotificationCategory.approvals).toList();
    case NotificationFilterOption.finance:
      return notifications.where((n) => n.category == NotificationCategory.finance).toList();
    case NotificationFilterOption.chat:
      return notifications.where((n) => n.category == NotificationCategory.chat).toList();
    case NotificationFilterOption.tender:
      return notifications.where((n) => n.category == NotificationCategory.tender).toList();
  }
});

/// Badge count for unread notifications.
final unreadAppNotificationsCountProvider =
    FutureProvider.family<int, String?>((ref, projectId) async {
  final notifications = await ref.watch(appNotificationsProvider(projectId).future);
  return notifications.where((n) => !n.isRead).length;
});

/// Sealed states for notification actions.
sealed class NotificationActionState {
  const NotificationActionState();
}

class NotificationActionIdle extends NotificationActionState {
  const NotificationActionIdle();
}

class NotificationActionLoading extends NotificationActionState {
  const NotificationActionLoading();
}

class NotificationActionSuccess extends NotificationActionState {
  final String message;
  const NotificationActionSuccess(this.message);
}

class NotificationActionError extends NotificationActionState {
  final String error;
  const NotificationActionError(this.error);
}

/// Notifier executing mark-read, mark-all-read, and secure deep-link evaluation.
class WorkspaceNotificationActionNotifier extends Notifier<NotificationActionState> {
  @override
  NotificationActionState build() => const NotificationActionIdle();

  Future<void> markRead(String notificationId, {String? projectId}) async {
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.markNotificationRead(notificationId);
      ref.invalidate(appNotificationsProvider(projectId));
      ref.invalidate(filteredAppNotificationsProvider(projectId));
      ref.invalidate(unreadAppNotificationsCountProvider(projectId));
    } catch (e) {
      state = NotificationActionError(e.toString());
    }
  }

  Future<void> markAllRead({String? projectId}) async {
    state = const NotificationActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.markAllNotificationsRead(projectId: projectId);
      ref.invalidate(appNotificationsProvider(projectId));
      ref.invalidate(filteredAppNotificationsProvider(projectId));
      ref.invalidate(unreadAppNotificationsCountProvider(projectId));
      state = const NotificationActionSuccess('All notifications marked as read.');
    } catch (e) {
      state = NotificationActionError(e.toString());
    }
  }

  /// Secure Deep-Link Resolution: Re-verifies project authorization and target resource.
  Future<DeepLinkResolutionResult> resolveDeepLink({
    required String currentProjectId,
    required AppNotificationItem notification,
  }) async {
    final repository = ref.read(workspaceRepositoryProvider);
    final result = await repository.validateAndResolveDeepLink(
      currentProjectId: currentProjectId,
      notification: notification,
    );

    // Invalidate notification caches so read state updates
    ref.invalidate(appNotificationsProvider(currentProjectId));
    ref.invalidate(filteredAppNotificationsProvider(currentProjectId));
    ref.invalidate(unreadAppNotificationsCountProvider(currentProjectId));

    return result;
  }

  void reset() {
    state = const NotificationActionIdle();
  }
}

final workspaceNotificationActionNotifierProvider =
    NotifierProvider<WorkspaceNotificationActionNotifier, NotificationActionState>(
  WorkspaceNotificationActionNotifier.new,
);

// ==========================================
// M8-03: DIGITAL HANDOVER & CONTRACTOR REVIEW (OWN-SCR-031)
// ==========================================

/// Provider for retrieving the published digital handover package for a project.
final workspaceHandoverProvider =
    FutureProvider.family<DigitalHandoverPackage, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getDigitalHandoverPackage(projectId);
});

/// Provider for retrieving immutable handover event history for a project.
final workspaceHandoverHistoryProvider =
    FutureProvider.family<List<HandoverHistoryEvent>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getHandoverHistory(projectId);
});

/// Computes an accurate state-dependent badge label for the Actions Hub Handover Card
final workspaceHandoverStatusBadgeProvider =
    Provider.family<String, String>((ref, projectId) {
  final handoverAsync = ref.watch(workspaceHandoverProvider(projectId));
  return handoverAsync.when(
    data: (handover) {
      switch (handover.status) {
        case HandoverStatus.draft:
          return 'Draft in Prep';
        case HandoverStatus.published:
          return 'Ready for Review';
        case HandoverStatus.returnedForCompletion:
          return 'Returned for Correction';
        case HandoverStatus.acknowledged:
          return 'Acknowledged';
        case HandoverStatus.completed:
          return 'Completed';
      }
    },
    loading: () => 'Loading...',
    error: (err, stack) => 'Awaiting Dossier',
  );
});

/// Action state for Handover operations (Acknowledgement, Return, Review).
sealed class HandoverActionState {
  const HandoverActionState();
}

class HandoverActionIdle extends HandoverActionState {
  const HandoverActionIdle();
}

class HandoverActionLoading extends HandoverActionState {
  const HandoverActionLoading();
}

class HandoverActionSuccess extends HandoverActionState {
  final String message;
  const HandoverActionSuccess(this.message);
}

class HandoverActionError extends HandoverActionState {
  final String message;
  final bool isConflict;
  final bool isForbidden;
  const HandoverActionError(
    this.message, {
    this.isConflict = false,
    this.isForbidden = false,
  });
}

/// Notifier handling Handover Acknowledgement, Return, Review, and Simulation operations.
class WorkspaceHandoverActionNotifier extends Notifier<HandoverActionState> {
  @override
  HandoverActionState build() => const HandoverActionIdle();

  void _invalidateHandover(String projectId) {
    ref.invalidate(workspaceHandoverProvider(projectId));
    ref.invalidate(workspaceHandoverHistoryProvider(projectId));
    ref.invalidate(workspaceProjectProvider(projectId));
    ref.invalidate(workspaceHandoverStatusBadgeProvider(projectId));
  }

  /// Exact-version Handover Acknowledgement
  Future<bool> acknowledgeHandover({
    required String projectId,
    required String packageId,
    required int expectedVersion,
    String? idempotencyKey,
  }) async {
    state = const HandoverActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.acknowledgeHandoverPackage(
        projectId: projectId,
        packageId: packageId,
        expectedVersion: expectedVersion,
        idempotencyKey: idempotencyKey,
      );

      _invalidateHandover(projectId);
      state = const HandoverActionSuccess('Handover package acknowledged successfully.');
      return true;
    } on ConflictException catch (e) {
      state = HandoverActionError(e.message, isConflict: true);
      return false;
    } on ForbiddenException catch (e) {
      state = HandoverActionError(e.message, isForbidden: true);
      return false;
    } catch (e) {
      final msg = e.toString();
      final isConflict = msg.contains('409') || msg.toLowerCase().contains('mismatch') || msg.toLowerCase().contains('conflict');
      final isForbidden = msg.contains('403') || msg.toLowerCase().contains('denied') || msg.toLowerCase().contains('forbidden');
      state = HandoverActionError(msg, isConflict: isConflict, isForbidden: isForbidden);
      return false;
    }
  }

  /// Return Handover Package for Rectification (Form F11)
  Future<bool> returnHandoverForRectification({
    required String projectId,
    required String packageId,
    required int expectedVersion,
    required String reason,
    String? idempotencyKey,
  }) async {
    state = const HandoverActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.returnHandoverForRectification(
        projectId: projectId,
        packageId: packageId,
        expectedVersion: expectedVersion,
        reason: reason,
        idempotencyKey: idempotencyKey,
      );

      _invalidateHandover(projectId);
      state = const HandoverActionSuccess('Handover package returned to contractor.');
      return true;
    } on ConflictException catch (e) {
      state = HandoverActionError(e.message, isConflict: true);
      return false;
    } on ForbiddenException catch (e) {
      state = HandoverActionError(e.message, isForbidden: true);
      return false;
    } catch (e) {
      final msg = e.toString();
      final isConflict = msg.contains('409') || msg.toLowerCase().contains('mismatch') || msg.toLowerCase().contains('conflict');
      final isForbidden = msg.contains('403') || msg.toLowerCase().contains('denied') || msg.toLowerCase().contains('forbidden');
      state = HandoverActionError(msg, isConflict: isConflict, isForbidden: isForbidden);
      return false;
    }
  }

  /// Submit Contractor Review (Form F15)
  Future<bool> submitContractorReview({
    required String projectId,
    required String packageId,
    required int overallRating,
    int? punctualityRating,
    int? qualityRating,
    int? budgetRating,
    required String reviewComment,
  }) async {
    state = const HandoverActionLoading();
    try {
      final repository = ref.read(workspaceRepositoryProvider);
      await repository.submitContractorReview(
        projectId: projectId,
        packageId: packageId,
        overallRating: overallRating,
        punctualityRating: punctualityRating,
        qualityRating: qualityRating,
        budgetRating: budgetRating,
        reviewComment: reviewComment,
      );

      _invalidateHandover(projectId);
      state = const HandoverActionSuccess('Contractor review submitted successfully.');
      return true;
    } catch (e) {
      state = HandoverActionError(e.toString());
      return false;
    }
  }

  /// Simulation helper for PM publishing a revised package
  Future<void> simulatePmPublishRevisedHandover({
    required String projectId,
    required String packageId,
    required int newVersion,
    required List<HandoverChecklistItem> revisedChecklist,
    String? publicationNote,
  }) async {
    final repository = ref.read(workspaceRepositoryProvider);
    await repository.simulatePmPublishRevisedHandover(
      projectId: projectId,
      packageId: packageId,
      newVersion: newVersion,
      revisedChecklist: revisedChecklist,
      publicationNote: publicationNote,
    );
    _invalidateHandover(projectId);
  }

  /// Simulation helper for backend completing project
  Future<void> simulateBackendCompleteProject({
    required String projectId,
    required String packageId,
  }) async {
    final repository = ref.read(workspaceRepositoryProvider);
    await repository.simulateBackendCompleteProject(
      projectId: projectId,
      packageId: packageId,
    );
    _invalidateHandover(projectId);
  }

  void reset() {
    state = const HandoverActionIdle();
  }
}

final workspaceHandoverActionNotifierProvider =
    NotifierProvider<WorkspaceHandoverActionNotifier, HandoverActionState>(
  WorkspaceHandoverActionNotifier.new,
);
