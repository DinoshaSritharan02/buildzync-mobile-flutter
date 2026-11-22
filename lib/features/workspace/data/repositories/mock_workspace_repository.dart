import '../../../../core/errors/exceptions.dart';
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../domain/repositories/i_workspace_repository.dart';

/// Mock implementation of [IWorkspaceRepository] for Dev6 development and testing.
/// Uses synthetic fixtures without requiring a live backend or authenticated session.
class MockWorkspaceRepository implements IWorkspaceRepository {
  final Duration simulatedDelay;
  final Map<String, ActiveProjectModel> _projects;

  MockWorkspaceRepository({
    this.simulatedDelay = Duration.zero,
    Map<String, ActiveProjectModel>? initialProjects,
  }) : _projects = initialProjects ?? {
          ActiveProjectFixture.colomboVilla.id: ActiveProjectFixture.colomboVilla,
          'default-project': ActiveProjectFixture.colomboVilla,
        };

  @override
  Future<ActiveProjectModel> getActiveProject(String projectId) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    if (projectId == 'network-error-project') {
      throw const NetworkException('Simulated network failure while fetching project workspace.');
    }

    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('You do not have authorization to view this active project.');
    }

    final project = _projects[projectId];
    if (project == null) {
      throw NotFoundException('Active project "$projectId" was not found.');
    }

    return project;
  }

  @override
  Future<List<ActiveMilestoneModel>> getMilestones(String projectId) async {
    final project = await getActiveProject(projectId);
    return project.milestones;
  }

  @override
  Future<ActiveTaskModel> getTaskDetail(String projectId, String taskId) async {
    final project = await getActiveProject(projectId);
    for (final milestone in project.milestones) {
      for (final task in milestone.tasks) {
        if (task.id == taskId) {
          return task;
        }
      }
    }
    throw NotFoundException('Task "$taskId" was not found in project "$projectId".');
  }

  @override
  Future<List<ActiveProjectNotice>> getProjectNotices(String projectId) async {
    final project = await getActiveProject(projectId);
    return project.notices;
  }
}
