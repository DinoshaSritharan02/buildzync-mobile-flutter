import '../../../../mock/fixtures/active_project_fixture.dart';

/// Contract repository interface for Owner Active Project Workspace (Dev6)
/// Decouples data sources (mock fixtures now, backend API via Dio later) from the UI layer.
abstract interface class IWorkspaceRepository {
  /// Fetches an active project by its [projectId].
  /// Throws [NotFoundException] if the project does not exist.
  Future<ActiveProjectModel> getActiveProject(String projectId);

  /// Fetches the milestones of an active project.
  Future<List<ActiveMilestoneModel>> getMilestones(String projectId);

  /// Fetches a specific task detail by [projectId] and [taskId].
  Future<ActiveTaskModel> getTaskDetail(String projectId, String taskId);

  /// Fetches published notices and activity updates for an active project.
  Future<List<ActiveProjectNotice>> getProjectNotices(String projectId);

  /// Fetches milestone detail including published tasks and site photo evidence (M5-09).
  /// Security requirement: Unpublished supervisor draft tasks/photos must be absent.
  Future<ActiveMilestoneModel> getMilestoneDetail(String projectId, String milestoneId);

  /// Owner Accepts a published task's quality and site verification photos (M5-09).
  /// Requires exact task [version] for optimistic concurrency/stale guards.
  Future<ActiveTaskModel> acceptTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  });

  /// Owner Flags an inspection issue on an eligible published task (M5-09).
  /// Requires non-empty [issueNote] and exact [version].
  Future<ActiveTaskModel> flagTaskIssue({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required String issueNote,
    required String issueTitle,
  });

  /// Owner formally signs off on overall Milestone Quality (M5-09).
  /// Gated: Unlocked ONLY when all applicable published tasks are Owner-accepted with zero open issues.
  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  });

  /// Owner rejects milestone quality with a mandatory [reason] (M5-09).
  Future<ActiveMilestoneModel> rejectMilestoneQuality({
    required String projectId,
    required String milestoneId,
    required String reason,
  });
}
