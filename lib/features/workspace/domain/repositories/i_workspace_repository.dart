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
}
