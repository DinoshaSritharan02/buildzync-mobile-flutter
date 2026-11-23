import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../data/repositories/mock_workspace_repository.dart';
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
