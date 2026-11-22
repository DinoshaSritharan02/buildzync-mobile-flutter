import '../../../../core/errors/exceptions.dart';
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../domain/repositories/i_workspace_repository.dart';

/// In-memory test/demo workspace repository. Not production authorization.
class MockWorkspaceRepository implements IWorkspaceRepository {
  final Duration simulatedDelay;
  final Map<String, ActiveProjectModel> _projects;

  MockWorkspaceRepository({
    this.simulatedDelay = Duration.zero,
    Map<String, ActiveProjectModel>? initialProjects,
  }) : _projects = {
          if (initialProjects == null)
            ActiveProjectFixture.colomboVilla.id: ActiveProjectFixture.colomboVilla,
          ...?initialProjects,
        };

  Future<void> _wait() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<ActiveProjectModel> getActiveProject(String projectId) async {
    await _wait();
    if (projectId == 'network-error-project') {
      throw const NetworkException('Simulated network failure.');
    }
    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('Project access denied.');
    }
    final project = _projects[projectId] ??
        (projectId == 'default-project'
            ? _projects[ActiveProjectFixture.colomboVilla.id]
            : null);
    if (project == null) {
      throw NotFoundException('Project "$projectId" was not found.');
    }
    return project;
  }

  @override
  Future<List<ActiveMilestoneModel>> getMilestones(String projectId) async {
    final project = await getActiveProject(projectId);
    return project.milestones
        .map((m) => m.copyWith(
              tasks: m.tasks.where((t) => t.publishedToOwner).toList(),
            ))
        .toList();
  }

  @override
  Future<ActiveTaskModel> getTaskDetail(String projectId, String taskId) async {
    final project = await getActiveProject(projectId);
    for (final milestone in project.milestones) {
      for (final task in milestone.tasks) {
        if (task.id == taskId && task.publishedToOwner) return task;
      }
    }
    throw NotFoundException('Task "$taskId" was not found in project "$projectId".');
  }

  @override
  Future<List<ActiveProjectNotice>> getProjectNotices(String projectId) async {
    final project = await getActiveProject(projectId);
    return project.notices;
  }

  @override
  Future<ActiveMilestoneModel> getMilestoneDetail(
    String projectId,
    String milestoneId,
  ) async {
    final project = await getActiveProject(projectId);
    // The eligible sign-off fixture is an isolated test seam only.
    if (milestoneId == ActiveProjectFixture.eligibleMilestoneForSignOff.id) {
      return ActiveProjectFixture.eligibleMilestoneForSignOff;
    }
    for (final milestone in project.milestones) {
      if (milestone.id == milestoneId) {
        return milestone.copyWith(
          tasks: milestone.tasks.where((t) => t.publishedToOwner).toList(),
        );
      }
    }
    throw NotFoundException(
      'Milestone "$milestoneId" was not found in project "$projectId".',
    );
  }

  @override
  Future<ActiveTaskModel> acceptTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  }) async {
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);
    if (!task.publishedToOwner) {
      throw const ForbiddenException('Cannot accept unpublished supervisor draft task.');
    }
    if (task.version != version) {
      throw const ConflictException('Task version conflict. Please refresh and try again.');
    }
    if (task.ownerAccepted || !task.isCompletedOnSite ||
        task.ownerIssueStatus == 'Open' || !task.isEligibleForDecision) {
      throw StateError('Task is not eligible for acceptance.');
    }
    final updated = task.copyWith(
      ownerAccepted: true,
      ownerAcceptedAt: DateTime.now(),
      status: 'Accepted',
      isEligibleForDecision: false,
      version: task.version + 1,
    );
    _storeUpdatedTask(projectId, project, milestone, updated);
    return updated;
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
    if (issueTitle.trim().isEmpty) {
      throw ArgumentError('Issue title cannot be empty.');
    }
    if (issueNote.trim().isEmpty) {
      throw ArgumentError('Defect / issue note cannot be empty.');
    }
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);
    if (!task.publishedToOwner) {
      throw const ForbiddenException('Cannot flag issue on unpublished supervisor draft task.');
    }
    if (task.version != version) {
      throw const ConflictException('Task version conflict. Please refresh and try again.');
    }
    if (task.ownerAccepted || !task.isCompletedOnSite ||
        task.ownerIssueStatus == 'Open' || !task.isEligibleForDecision) {
      throw StateError('Task is not eligible for issue flagging.');
    }
    final updated = task.copyWith(
      status: 'FlaggedIssue',
      flaggedIssueReason: issueNote.trim(),
      ownerIssueNote: issueNote.trim(),
      ownerIssueStatus: 'Open',
      ownerAccepted: false,
      version: task.version + 1,
    );
    _storeUpdatedTask(projectId, project, milestone, updated);
    return updated;
  }

  @override
  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  }) async {
    final project = await getActiveProject(projectId);
    final isFixture = milestoneId == ActiveProjectFixture.eligibleMilestoneForSignOff.id;
    final milestone = isFixture
        ? ActiveProjectFixture.eligibleMilestoneForSignOff
        : _findMilestone(project, milestoneId);
    if (!milestone.isEligibleForQualitySignOff) {
      throw StateError(
        'Milestone is not eligible for quality sign-off. All published tasks must be accepted with 0 open issues.',
      );
    }
    final updated = milestone.copyWith(
      status: 'Accepted',
      acceptedDate: DateTime.now(),
      acceptedProgress: 1.0,
    );
    if (!isFixture) _storeUpdatedMilestone(projectId, project, updated);
    return updated;
  }

  @override
  Future<ActiveMilestoneModel> rejectMilestoneQuality({
    required String projectId,
    required String milestoneId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('Rejection reason cannot be empty.');
    }
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final updated = milestone.copyWith(status: 'Blocked');
    _storeUpdatedMilestone(projectId, project, updated);
    return updated;
  }

  ActiveMilestoneModel _findMilestone(ActiveProjectModel project, String id) {
    for (final milestone in project.milestones) {
      if (milestone.id == id) return milestone;
    }
    throw NotFoundException('Milestone "$id" was not found.');
  }

  ActiveTaskModel _findTask(ActiveMilestoneModel milestone, String id) {
    for (final task in milestone.tasks) {
      if (task.id == id) return task;
    }
    throw NotFoundException('Task "$id" was not found.');
  }

  void _storeUpdatedTask(
    String projectId,
    ActiveProjectModel project,
    ActiveMilestoneModel milestone,
    ActiveTaskModel task,
  ) {
    final updated = milestone.copyWith(
      tasks: milestone.tasks.map((t) => t.id == task.id ? task : t).toList(),
    );
    _storeUpdatedMilestone(projectId, project, updated);
  }

  void _storeUpdatedMilestone(
    String projectId,
    ActiveProjectModel project,
    ActiveMilestoneModel milestone,
  ) {
    _projects[projectId] = project.copyWith(
      milestones: project.milestones
          .map((m) => m.id == milestone.id ? milestone : m)
          .toList(),
    );
  }
}
