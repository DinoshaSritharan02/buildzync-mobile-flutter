import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../data/repositories/mock_workspace_repository.dart';
import '../../domain/models/document_comment.dart';
import '../../domain/models/document_revision.dart';
import '../../domain/models/external_payment_record.dart';
import '../../domain/models/owner_finance_summary.dart';
import '../../domain/models/project_claim.dart';
import '../../domain/models/project_document.dart';
import '../../domain/models/published_evidence_revision.dart';
import '../../domain/models/published_revision_notification.dart';
import '../../domain/models/rectification_history_entry.dart';
import '../../domain/repositories/i_workspace_repository.dart';

/// Provider for the active workspace repository contract.
/// In M0–M5, defaults to [MockWorkspaceRepository].
/// Overridable in tests and during later milestone API integration.
final workspaceRepositoryProvider = Provider<IWorkspaceRepository>((ref) {
  return MockWorkspaceRepository();
});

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
    String? receiptDocumentName,
    String? receiptAssetPath,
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
        receiptDocumentName: receiptDocumentName,
        receiptAssetPath: receiptAssetPath,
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
