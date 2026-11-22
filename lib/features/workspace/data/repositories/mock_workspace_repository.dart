import '../../../../core/errors/exceptions.dart';
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../domain/repositories/i_workspace_repository.dart';

/// Mock implementation of [IWorkspaceRepository] for Dev6 development and testing.
/// Uses synthetic fixtures with stateful in-memory mutations for M5-09 inspection decisions.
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
          if (!task.publishedToOwner) {
            throw const ForbiddenException('Cannot access unpublished supervisor draft task evidence.');
          }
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

  @override
  Future<ActiveMilestoneModel> getMilestoneDetail(String projectId, String milestoneId) async {
    final project = await getActiveProject(projectId);

    if (milestoneId == ActiveProjectFixture.eligibleMilestoneForSignOff.id) {
      return ActiveProjectFixture.eligibleMilestoneForSignOff;
    }

    for (final milestone in project.milestones) {
      if (milestone.id == milestoneId) {
        // SECURITY FILTER: Owner sees only published tasks. Unpublished supervisor drafts are stripped.
        final publishedTasks = milestone.tasks.where((t) => t.publishedToOwner).toList();
        return milestone.copyWith(tasks: publishedTasks);
      }
    }

    throw NotFoundException('Milestone "$milestoneId" was not found in project "$projectId".');
  }

  @override
  Future<ActiveTaskModel> acceptTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  }) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final project = await getActiveProject(projectId);

    ActiveTaskModel? targetTask;
    ActiveMilestoneModel? targetMilestone;

    for (final ms in project.milestones) {
      if (ms.id == milestoneId) {
        targetMilestone = ms;
        for (final t in ms.tasks) {
          if (t.id == taskId) {
            targetTask = t;
            break;
          }
        }
        break;
      }
    }

    if (targetMilestone == null) {
      throw NotFoundException('Milestone "$milestoneId" was not found.');
    }
    if (targetTask == null) {
      throw NotFoundException('Task "$taskId" was not found.');
    }

    if (!targetTask.publishedToOwner) {
      throw const ForbiddenException('Cannot accept unpublished supervisor draft task.');
    }

    if (targetTask.version != version) {
      throw const ConflictException('Task version conflict. Please refresh and try again.');
    }

    final updatedTask = targetTask.copyWith(
      ownerAccepted: true,
      ownerAcceptedAt: DateTime.now(),
      status: 'Accepted',
      isEligibleForDecision: false,
      version: targetTask.version + 1,
    );

    // Update in-memory state
    final updatedTasks = targetMilestone.tasks.map((t) => t.id == taskId ? updatedTask : t).toList();
    final updatedMilestone = targetMilestone.copyWith(tasks: updatedTasks);
    final updatedMilestones = project.milestones.map((m) => m.id == milestoneId ? updatedMilestone : m).toList();

    _projects[projectId] = project.copyWith(milestones: updatedMilestones);

    return updatedTask;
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
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    if (issueTitle.trim().isEmpty) {
      throw ArgumentError('Issue title cannot be empty.');
    }
    if (issueNote.trim().isEmpty) {
      throw ArgumentError('Defect / issue note cannot be empty.');
    }

    final project = await getActiveProject(projectId);

    ActiveTaskModel? targetTask;
    ActiveMilestoneModel? targetMilestone;

    for (final ms in project.milestones) {
      if (ms.id == milestoneId) {
        targetMilestone = ms;
        for (final t in ms.tasks) {
          if (t.id == taskId) {
            targetTask = t;
            break;
          }
        }
        break;
      }
    }

    if (targetMilestone == null) {
      throw NotFoundException('Milestone "$milestoneId" was not found.');
    }
    if (targetTask == null) {
      throw NotFoundException('Task "$taskId" was not found.');
    }

    if (!targetTask.publishedToOwner) {
      throw const ForbiddenException('Cannot flag issue on unpublished supervisor draft task.');
    }

    if (targetTask.version != version) {
      throw const ConflictException('Task version conflict. Please refresh and try again.');
    }

    final updatedTask = targetTask.copyWith(
      status: 'FlaggedIssue',
      flaggedIssueReason: issueNote.trim(),
      ownerIssueNote: issueNote.trim(),
      ownerIssueStatus: 'Open',
      ownerAccepted: false,
      version: targetTask.version + 1,
    );

    // Update in-memory state
    final updatedTasks = targetMilestone.tasks.map((t) => t.id == taskId ? updatedTask : t).toList();
    final updatedMilestone = targetMilestone.copyWith(tasks: updatedTasks);
    final updatedMilestones = project.milestones.map((m) => m.id == milestoneId ? updatedMilestone : m).toList();

    _projects[projectId] = project.copyWith(milestones: updatedMilestones);

    return updatedTask;
  }

  @override
  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  }) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final project = await getActiveProject(projectId);

    ActiveMilestoneModel? targetMilestone;
    if (milestoneId == ActiveProjectFixture.eligibleMilestoneForSignOff.id) {
      targetMilestone = ActiveProjectFixture.eligibleMilestoneForSignOff;
    } else {
      for (final ms in project.milestones) {
        if (ms.id == milestoneId) {
          targetMilestone = ms;
          break;
        }
      }
    }

    if (targetMilestone == null) {
      throw NotFoundException('Milestone "$milestoneId" was not found.');
    }

    if (!targetMilestone.isEligibleForQualitySignOff) {
      throw StateError(
        'Milestone is not eligible for quality sign-off. All published tasks must be accepted with 0 open issues.',
      );
    }

    final updatedMilestone = targetMilestone.copyWith(
      status: 'Accepted',
      acceptedDate: DateTime.now(),
      acceptedProgress: 1.0,
    );

    if (milestoneId != ActiveProjectFixture.eligibleMilestoneForSignOff.id) {
      final updatedMilestones = project.milestones.map((m) => m.id == milestoneId ? updatedMilestone : m).toList();
      _projects[projectId] = project.copyWith(milestones: updatedMilestones);
    }

    return updatedMilestone;
  }

  @override
  Future<ActiveMilestoneModel> rejectMilestoneQuality({
    required String projectId,
    required String milestoneId,
    required String reason,
  }) async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    if (reason.trim().isEmpty) {
      throw ArgumentError('Rejection reason cannot be empty.');
    }

    final project = await getActiveProject(projectId);

    ActiveMilestoneModel? targetMilestone;
    for (final ms in project.milestones) {
      if (ms.id == milestoneId) {
        targetMilestone = ms;
        break;
      }
    }

    if (targetMilestone == null) {
      throw NotFoundException('Milestone "$milestoneId" was not found.');
    }

    final updatedMilestone = targetMilestone.copyWith(
      status: 'Blocked',
    );

    final updatedMilestones = project.milestones.map((m) => m.id == milestoneId ? updatedMilestone : m).toList();
    _projects[projectId] = project.copyWith(milestones: updatedMilestones);

    return updatedMilestone;
  }
}
