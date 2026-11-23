import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/rectification_history_entry.dart';

void main() {
  group('M5-10: Issue Reinspection, Rectification History & Concurrency Tests', () {
    late MockWorkspaceRepository repository;
    const testProjectId = 'proj-colombo-residence-01';
    const testMilestoneId = 'ms-03';
    const testTaskId = 'task-03';

    setUp(() {
      repository = MockWorkspaceRepository();
    });

    test('retrieves pre-seeded rectification history for task-03 in chronological order', () async {
      final history = await repository.getTaskRectificationHistory(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
      );

      expect(history, isNotEmpty);
      expect(history.length, greaterThanOrEqualTo(2));
      // First event is original publication
      expect(history.first.eventType, equals(RectificationEventType.originalPublished));
      expect(history.first.actorRole, equals('Contractor PM'));
      // Second event is owner flagging issue
      expect(history[1].eventType, equals(RectificationEventType.issueFlagged));
      expect(history[1].actorRole, equals('Project Owner'));
      expect(history[1].isOwnerAction, isTrue);
    });

    test('reinspectTaskWork formally accepts corrected work, increments version, and appends history', () async {
      final taskBefore = await repository.getTaskDetail(testProjectId, testTaskId);
      final currentVersion = taskBefore.version;

      final updatedTask = await repository.reinspectTaskWork(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
        version: currentVersion,
        accept: true,
      );

      expect(updatedTask.status, equals('Accepted'));
      expect(updatedTask.ownerAccepted, isTrue);
      expect(updatedTask.ownerIssueStatus, equals('Resolved'));
      expect(updatedTask.version, equals(currentVersion + 1));

      final history = await repository.getTaskRectificationHistory(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
      );
      expect(history.last.eventType, equals(RectificationEventType.accepted));
      expect(history.last.actorRole, equals('Project Owner'));
      expect(history.last.isOwnerAction, isTrue);
    });

    test('duplicate accept is idempotent and does not create redundant history entries', () async {
      final taskBefore = await repository.getTaskDetail(testProjectId, testTaskId);

      // First accept
      final accepted1 = await repository.reinspectTaskWork(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
        version: taskBefore.version,
        accept: true,
      );
      final historyCount1 = (await repository.getTaskRectificationHistory(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
      )).length;

      // Duplicate accept with same or updated version
      final accepted2 = await repository.reinspectTaskWork(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
        version: accepted1.version,
        accept: true,
      );
      final historyCount2 = (await repository.getTaskRectificationHistory(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
      )).length;

      expect(accepted2.status, equals('Accepted'));
      expect(historyCount2, equals(historyCount1), reason: 'Duplicate accept must be idempotent without redundant history');
    });

    test('optimistic concurrency guard: throws ConflictException when version is stale', () async {
      final task = await repository.getTaskDetail(testProjectId, testTaskId);
      final staleVersion = task.version - 1; // outdated version

      expect(
        () => repository.reinspectTaskWork(
          projectId: testProjectId,
          milestoneId: testMilestoneId,
          taskId: testTaskId,
          version: staleVersion,
          accept: true,
        ),
        throwsA(isA<ConflictException>()),
      );
    });

    test('reinspectTaskWork flags further issue when defect persists, requiring non-empty note', () async {
      final task = await repository.getTaskDetail(testProjectId, testTaskId);

      // Empty note throws ArgumentError
      expect(
        () => repository.reinspectTaskWork(
          projectId: testProjectId,
          milestoneId: testMilestoneId,
          taskId: testTaskId,
          version: task.version,
          accept: false,
          furtherIssueNote: '   ',
        ),
        throwsArgumentError,
      );

      // Valid note flags further issue
      final updated = await repository.reinspectTaskWork(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
        version: task.version,
        accept: false,
        furtherIssueNote: 'Mortar alignment improved but vertical joints still exceed tolerance.',
      );

      expect(updated.status, equals('FlaggedIssue'));
      expect(updated.ownerIssueStatus, equals('Open'));
      expect(updated.ownerAccepted, isFalse);

      final history = await repository.getTaskRectificationHistory(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
      );
      expect(history.last.eventType, equals(RectificationEventType.furtherIssueFlagged));
      expect(history.last.note, contains('vertical joints'));
    });

    test('simulation of PM republish updates task to ReinspectionRequired and notifies owner', () async {
      await repository.simulatePmRepublishRevision(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
        newPhotoUrls: ['https://images.unsplash.com/photo-1541888946425-d0fbb18086f6?auto=format&fit=crop&w=800&q=80'],
        rectificationSummary: 'Re-aligned brickwork on grid line B-4 and repointed all mortar joints.',
      );

      final task = await repository.getTaskDetail(testProjectId, testTaskId);
      expect(task.status, equals('ReinspectionRequired'));
      expect(task.ownerIssueStatus, equals('Rectified'));
      expect(task.isEligibleForDecision, isTrue);

      final revisions = await repository.getTaskEvidenceRevisions(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
      );
      expect(revisions, isNotEmpty);
      expect(revisions.last.status, equals('CurrentPublished'));

      final notifications = await repository.getRevisionNotifications(testProjectId);
      expect(notifications.first.taskId, equals(testTaskId));
      expect(notifications.first.isRead, isFalse);
    });

    test('simulation of PM returned correction updates task to ReturnedCorrection (Declined UX Scenario B)', () async {
      await repository.simulatePmReturnedCorrection(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
        returnReason: 'Supervisor rework evidence does not clearly display plumb line measurement.',
      );

      final task = await repository.getTaskDetail(testProjectId, testTaskId);
      expect(task.status, equals('ReturnedCorrection'));
      expect(task.ownerIssueStatus, equals('Returned'));
      expect(task.isEligibleForDecision, isFalse);

      final history = await repository.getTaskRectificationHistory(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
      );
      expect(history.last.eventType, equals(RectificationEventType.returnedForCorrection));
      expect(history.last.note, contains('plumb line measurement'));
    });

    test('notification read-state tracking updates isRead and readAt timestamp', () async {
      final notifsBefore = await repository.getRevisionNotifications(testProjectId);
      expect(notifsBefore, isNotEmpty);
      final notifId = notifsBefore.first.id;

      await repository.markNotificationAsRead(
        projectId: testProjectId,
        notificationId: notifId,
      );

      final notifsAfter = await repository.getRevisionNotifications(testProjectId);
      final updatedNotif = notifsAfter.firstWhere((n) => n.id == notifId);
      expect(updatedNotif.isRead, isTrue);
      expect(updatedNotif.readAt, isNotNull);
    });

    test('project boundary security: unauthorized project ID throws ForbiddenException', () async {
      expect(
        () => repository.getTaskRectificationHistory(
          projectId: 'unauthorized-project-403',
          milestoneId: testMilestoneId,
          taskId: testTaskId,
        ),
        throwsA(isA<ForbiddenException>()),
      );
      expect(
        () => repository.getRevisionNotifications('unauthorized-project-403'),
        throwsA(isA<ForbiddenException>()),
      );
    });
  });
}
