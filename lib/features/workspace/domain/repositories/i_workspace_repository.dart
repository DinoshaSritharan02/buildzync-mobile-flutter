import '../../../../mock/fixtures/active_project_fixture.dart';

/// Contract for Owner Active Project workspace data and inspection operations.
abstract class IWorkspaceRepository {
  Future<ActiveProjectModel> getActiveProject(String projectId);

  Future<List<ActiveMilestoneModel>> getMilestones(String projectId);

  Future<ActiveTaskModel> getTaskDetail(String projectId, String taskId);

  Future<List<ActiveProjectNotice>> getProjectNotices(String projectId);

  /// Owner can inspect published milestone tasks only.
  Future<ActiveMilestoneModel> getMilestoneDetail(
    String projectId,
    String milestoneId,
  );

  /// Version guarded Owner acceptance of a published task.
  Future<ActiveTaskModel> acceptTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  });

  /// Version guarded task-linked issue flagging.
  Future<ActiveTaskModel> flagTaskIssue({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required String issueNote,
    required String issueTitle,
  });

  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  });

  Future<ActiveMilestoneModel> rejectMilestoneQuality({
    required String projectId,
    required String milestoneId,
    required String reason,
  });
}
