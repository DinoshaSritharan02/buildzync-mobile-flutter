import '../../../../core/errors/exceptions.dart';
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../domain/models/published_evidence_revision.dart';
import '../../domain/models/published_revision_notification.dart';
import '../../domain/models/rectification_history_entry.dart';
import '../../domain/repositories/i_workspace_repository.dart';

/// In-memory test/demo workspace repository for Dev6 Active Project
/// inspection and reinspection. Not production authorization.
class MockWorkspaceRepository implements IWorkspaceRepository {
  final Duration simulatedDelay;
  final Map<String, ActiveProjectModel> _projects;
  final Map<String, List<RectificationHistoryEntry>> _rectificationHistory = {};
  final Map<String, List<PublishedEvidenceRevision>> _evidenceRevisions = {};
  final Map<String, List<PublishedRevisionNotification>> _notifications = {};

  MockWorkspaceRepository({
    this.simulatedDelay = Duration.zero,
    Map<String, ActiveProjectModel>? initialProjects,
  }) : _projects = {
          if (initialProjects == null)
            ActiveProjectFixture.colomboVilla.id: ActiveProjectFixture.colomboVilla,
          ...?initialProjects,
        } {
    _initializeSeedData();
  }

  void _initializeSeedData() {
    // Seed task-03 (Column C3 rebar pitch deviation) initial history & revision
    _rectificationHistory['task-03'] = [
      RectificationHistoryEntry(
        id: 'hist-03-01',
        taskId: 'task-03',
        eventType: RectificationEventType.originalPublished,
        timestamp: DateTime.now().subtract(const Duration(days: 3)),
        version: 1,
        actorRole: 'Contractor PM',
        note: 'Initial slab and column rebar verification photos published by PM.',
        photoUrls: const [
          'https://images.unsplash.com/photo-1541888946425-d0fbb18615f3?w=800',
        ],
        status: 'Reported',
      ),
      RectificationHistoryEntry(
        id: 'hist-03-02',
        taskId: 'task-03',
        eventType: RectificationEventType.issueFlagged,
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        version: 1,
        actorRole: 'Project Owner',
        note: 'Rebar tie spacing is 250mm instead of specified 150mm on column C3.',
        status: 'Open',
        isOwnerAction: true,
      ),
    ];

    _evidenceRevisions['task-03'] = [
      PublishedEvidenceRevision(
        id: 'rev-03-01',
        taskId: 'task-03',
        revisionNumber: 1,
        publishedAt: DateTime.now().subtract(const Duration(days: 3)),
        publishedBy: 'Contractor PM',
        description: 'Original column C3 rebar cage setup prior to concrete pour.',
        photoUrls: const [
          'https://images.unsplash.com/photo-1541888946425-d0fbb18615f3?w=800',
        ],
        status: 'Superseded',
        defectNoteAtRevision: 'Rebar tie spacing is 250mm instead of specified 150mm on column C3.',
      ),
    ];

    // Seed project notifications
    _notifications['proj-colombo-residence-01'] = [
      PublishedRevisionNotification(
        id: 'notif-01',
        projectId: 'proj-colombo-residence-01',
        milestoneId: 'ms-03',
        taskId: 'task-03',
        revisionNumber: 2,
        title: 'New Evidence Published (v2)',
        message: 'Contractor PM published rectified rebar spacing photos for Column C3.',
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
        isRead: false,
        milestoneTitle: 'First Floor Superstructure',
        taskTitle: 'First floor column & beam reinforcement',
      ),
    ];
  }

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
    await _wait();
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);

    if (!task.publishedToOwner) {
      throw const ForbiddenException('Cannot accept unpublished supervisor draft task.');
    }

    // Concurrency / Stale Revision Guard
    if (task.version != version) {
      throw ConflictException(
        'Stale revision conflict. Task evidence has been updated to Revision ${task.version}. Please inspect the latest revision before accepting.',
      );
    }

    // Idempotent duplicate accept protection
    if (task.ownerAccepted) {
      return task;
    }

    if (!task.isCompletedOnSite || task.ownerIssueStatus == 'Open' || !task.isEligibleForDecision) {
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

    // Record acceptance in rectification history
    final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
    historyList.add(
      RectificationHistoryEntry(
        id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
        taskId: taskId,
        eventType: RectificationEventType.accepted,
        timestamp: DateTime.now(),
        version: task.version,
        actorRole: 'Project Owner',
        note: 'Task evidence formally accepted by Owner.',
        status: 'Accepted',
        isOwnerAction: true,
      ),
    );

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
    await _wait();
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
      throw ConflictException(
        'Stale revision conflict. Task evidence has been updated to Revision ${task.version}.',
      );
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

    // Record issue in rectification history
    final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
    historyList.add(
      RectificationHistoryEntry(
        id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
        taskId: taskId,
        eventType: RectificationEventType.issueFlagged,
        timestamp: DateTime.now(),
        version: task.version,
        actorRole: 'Project Owner',
        note: '${issueTitle.trim()}: ${issueNote.trim()}',
        status: 'Open',
        isOwnerAction: true,
      ),
    );

    return updated;
  }

  @override
  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  }) async {
    await _wait();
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
    await _wait();
    if (reason.trim().isEmpty) {
      throw ArgumentError('Rejection reason cannot be empty.');
    }
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final updated = milestone.copyWith(status: 'Blocked');
    _storeUpdatedMilestone(projectId, project, updated);
    return updated;
  }

  @override
  Future<List<RectificationHistoryEntry>> getTaskRectificationHistory({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) async {
    await _wait();
    // Verify access
    await getActiveProject(projectId);

    final entries = _rectificationHistory[taskId] ?? [];
    // Sort deterministically by timestamp ascending
    final sorted = List<RectificationHistoryEntry>.from(entries)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return sorted;
  }

  @override
  Future<List<PublishedEvidenceRevision>> getTaskEvidenceRevisions({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) async {
    await _wait();
    await getActiveProject(projectId);
    final revisions = _evidenceRevisions[taskId] ?? [];
    return List<PublishedEvidenceRevision>.from(revisions);
  }

  @override
  Future<List<PublishedRevisionNotification>> getRevisionNotifications(
    String projectId,
  ) async {
    await _wait();
    await getActiveProject(projectId);
    final notifs = _notifications[projectId] ?? [];

    // Deduplicate by ID
    final seen = <String>{};
    final deduplicated = <PublishedRevisionNotification>[];
    for (final notif in notifs) {
      if (seen.add(notif.id)) {
        deduplicated.add(notif);
      }
    }
    return deduplicated;
  }

  @override
  Future<PublishedRevisionNotification> markNotificationAsRead({
    required String projectId,
    required String notificationId,
  }) async {
    await _wait();
    await getActiveProject(projectId);
    final list = _notifications[projectId] ?? [];
    final index = list.indexWhere((n) => n.id == notificationId);
    if (index == -1) {
      throw NotFoundException('Notification "$notificationId" was not found.');
    }
    final updated = list[index].copyWith(
      isRead: true,
      readAt: DateTime.now(),
    );
    list[index] = updated;
    return updated;
  }

  @override
  Future<ActiveTaskModel> reinspectTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required bool accept,
    String? furtherIssueNote,
  }) async {
    await _wait();
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);

    if (!task.publishedToOwner) {
      throw const ForbiddenException('Cannot reinspect unpublished supervisor draft task.');
    }

    // Stale version protection
    if (task.version != version) {
      throw ConflictException(
        'Stale revision conflict. The task has been updated to Revision ${task.version}. Please refresh to inspect the latest evidence.',
      );
    }

    if (accept) {
      // Idempotent protection
      if (task.ownerAccepted) {
        return task;
      }

      final updated = task.copyWith(
        ownerAccepted: true,
        ownerAcceptedAt: DateTime.now(),
        ownerIssueStatus: 'Resolved',
        status: 'Accepted',
        isEligibleForDecision: false,
        version: task.version + 1,
      );
      _storeUpdatedTask(projectId, project, milestone, updated);

      final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
      historyList.add(
        RectificationHistoryEntry(
          id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
          taskId: taskId,
          eventType: RectificationEventType.accepted,
          timestamp: DateTime.now(),
          version: task.version,
          actorRole: 'Project Owner',
          note: 'Corrected work accepted after owner reinspection.',
          status: 'Accepted',
          isOwnerAction: true,
        ),
      );

      return updated;
    } else {
      if (furtherIssueNote == null || furtherIssueNote.trim().isEmpty) {
        throw ArgumentError('A non-empty defect note is required to flag further issues.');
      }

      final updated = task.copyWith(
        status: 'FlaggedIssue',
        ownerIssueStatus: 'Open',
        ownerIssueNote: furtherIssueNote.trim(),
        ownerAccepted: false,
        isEligibleForDecision: true,
        version: task.version + 1,
      );
      _storeUpdatedTask(projectId, project, milestone, updated);

      final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
      historyList.add(
        RectificationHistoryEntry(
          id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
          taskId: taskId,
          eventType: RectificationEventType.furtherIssueFlagged,
          timestamp: DateTime.now(),
          version: task.version,
          actorRole: 'Project Owner',
          note: furtherIssueNote.trim(),
          status: 'Open',
          isOwnerAction: true,
        ),
      );

      return updated;
    }
  }

  @override
  Future<void> simulatePmRepublishRevision({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required List<String> newPhotoUrls,
    required String rectificationSummary,
  }) async {
    await _wait();
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);

    final newVersion = task.version + 1;
    final updated = task.copyWith(
      version: newVersion,
      verificationPhotos: newPhotoUrls,
      ownerIssueStatus: 'Rectified',
      status: 'ReinspectionRequired',
      isEligibleForDecision: true,
      ownerAccepted: false,
      completionNote: rectificationSummary,
    );
    _storeUpdatedTask(projectId, project, milestone, updated);

    // Append to history
    final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
    historyList.add(
      RectificationHistoryEntry(
        id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
        taskId: taskId,
        eventType: RectificationEventType.republished,
        timestamp: DateTime.now(),
        version: newVersion,
        actorRole: 'Contractor PM',
        note: rectificationSummary,
        photoUrls: newPhotoUrls,
        status: 'Rectified',
      ),
    );

    // Append to evidence revisions
    final revList = _evidenceRevisions.putIfAbsent(taskId, () => []);
    revList.add(
      PublishedEvidenceRevision(
        id: 'rev-$taskId-$newVersion',
        taskId: taskId,
        revisionNumber: newVersion,
        publishedAt: DateTime.now(),
        publishedBy: 'Contractor PM',
        description: rectificationSummary,
        photoUrls: newPhotoUrls,
        status: 'CurrentPublished',
        isCurrent: true,
      ),
    );

    // Deliver published revision notification
    final notifList = _notifications.putIfAbsent(projectId, () => []);
    notifList.insert(
      0,
      PublishedRevisionNotification(
        id: 'notif-$taskId-$newVersion',
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        revisionNumber: newVersion,
        title: 'New Evidence Published (v$newVersion)',
        message: 'Contractor PM published rectified evidence for "${task.title}": $rectificationSummary',
        createdAt: DateTime.now(),
        isRead: false,
        milestoneTitle: milestone.title,
        taskTitle: task.title,
      ),
    );
  }

  @override
  Future<void> simulatePmReturnedCorrection({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required String returnReason,
  }) async {
    await _wait();
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);

    final updated = task.copyWith(
      ownerIssueStatus: 'Returned',
      status: 'ReturnedCorrection',
      isEligibleForDecision: false,
    );
    _storeUpdatedTask(projectId, project, milestone, updated);

    final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
    historyList.add(
      RectificationHistoryEntry(
        id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
        taskId: taskId,
        eventType: RectificationEventType.returnedForCorrection,
        timestamp: DateTime.now(),
        version: task.version,
        actorRole: 'Contractor PM',
        note: returnReason,
        status: 'ReturnedForRework',
      ),
    );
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

