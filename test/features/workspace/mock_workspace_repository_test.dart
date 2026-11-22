import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';

void main() {
  group('MockWorkspaceRepository (Dev6 M0-14 & M4-07) Tests', () {
    late MockWorkspaceRepository repository;

    setUp(() {
      repository = MockWorkspaceRepository();
    });

    test('returns colomboVilla fixture for canonical projectId', () async {
      final project = await repository.getActiveProject('proj-colombo-residence-01');

      expect(project.id, equals('proj-colombo-residence-01'));
      expect(project.title, equals('Modern 3-Story Luxury Residence'));
      expect(project.status, equals('ACTIVE'));
      expect(project.contractAmountMinorUnits, equals(3450000000));
      expect(project.milestones.length, equals(5));
      expect(project.notices.length, equals(3));
    });

    test('returns colomboVilla fixture for default-project fallback ID', () async {
      final project = await repository.getActiveProject('default-project');

      expect(project.id, equals('proj-colombo-residence-01'));
      expect(project.contractorName, equals('PrimeBuild Construction Ltd'));
    });

    test('throws NotFoundException when projectId is unknown', () async {
      expect(
        () => repository.getActiveProject('non-existent-project-999'),
        throwsA(isA<NotFoundException>().having(
          (e) => e.message,
          'message',
          contains('non-existent-project-999'),
        )),
      );
    });

    test('throws NetworkException when simulated network failure requested', () async {
      expect(
        () => repository.getActiveProject('network-error-project'),
        throwsA(isA<NetworkException>()),
      );
    });

    test('throws ForbiddenException when unauthorized project access is simulated', () async {
      expect(
        () => repository.getActiveProject('unauthorized-project-403'),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('fetches milestones for valid project', () async {
      final milestones = await repository.getMilestones('proj-colombo-residence-01');

      expect(milestones, isNotEmpty);
      expect(milestones.first.title, equals('Foundation & Substructure'));
      expect(milestones.first.order, equals(1));
      expect(milestones.first.targetDate, isNotNull);
    });

    test('fetches specific task detail by ID', () async {
      final task = await repository.getTaskDetail('proj-colombo-residence-01', 'task-03');

      expect(task.id, equals('task-03'));
      expect(task.title, equals('Brick Masonry & Conduit Layout'));
      expect(task.status, equals('FlaggedIssue'));
      expect(task.flaggedIssueReason, isNotNull);
    });

    test('throws NotFoundException when task is not in project', () async {
      expect(
        () => repository.getTaskDetail('proj-colombo-residence-01', 'task-999'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('fetches project notices for valid project', () async {
      final notices = await repository.getProjectNotices('proj-colombo-residence-01');

      expect(notices, isNotEmpty);
      expect(notices.length, equals(3));
      expect(notices.any((n) => n.category == 'Quality'), isTrue);
      expect(notices.any((n) => n.category == 'Finance'), isTrue);
    });

    test('verifies project financial remaining balance calculation', () async {
      final project = await repository.getActiveProject('proj-colombo-residence-01');

      expect(project.remainingBalanceMinorUnits, equals(2250000000));
      expect(project.currentActiveMilestone, isNotNull);
      expect(project.currentActiveMilestone!.title, equals('First Floor Superstructure'));
      expect(project.currentActiveMilestone!.flaggedTasksCount, equals(1));
    });

    group('Dev6 M5-09 Milestone Inspection & Site Photos Tests', () {
      test('getMilestoneDetail returns milestone and strictly shields unpublished supervisor drafts', () async {
        final milestone = await repository.getMilestoneDetail('proj-colombo-residence-01', 'ms-03');

        expect(milestone.id, equals('ms-03'));
        expect(milestone.title, equals('First Floor Superstructure'));

        // All returned tasks must have publishedToOwner == true
        expect(milestone.tasks.every((t) => t.publishedToOwner), isTrue);

        // Verify that unpublished draft task (task-04-unpublished-draft) is shielded/absent
        expect(milestone.tasks.any((t) => t.id == 'task-04-unpublished-draft'), isFalse);

        // Verify site verification photos are present on published tasks
        final taskWithPhotos = milestone.tasks.firstWhere((t) => t.id == 'task-02');
        expect(taskWithPhotos.verificationPhotos, isNotEmpty);
      });

      test('getMilestoneDetail throws NotFoundException for non-existent milestone', () async {
        expect(
          () => repository.getMilestoneDetail('proj-colombo-residence-01', 'ms-non-existent'),
          throwsA(isA<NotFoundException>()),
        );
      });

      test('getMilestoneDetail throws ForbiddenException for unauthorized project', () async {
        expect(
          () => repository.getMilestoneDetail('unauthorized-project-403', 'ms-03'),
          throwsA(isA<ForbiddenException>()),
        );
      });

      test('acceptTaskWork successfully marks published task as accepted', () async {
        final initial = await repository.getMilestoneDetail('proj-colombo-residence-01', 'ms-03');
        final targetTask = initial.tasks.firstWhere((t) => t.id == 'task-02');
        expect(targetTask.ownerAccepted, isFalse);

        final updated = await repository.acceptTaskWork(
          projectId: 'proj-colombo-residence-01',
          milestoneId: 'ms-03',
          taskId: 'task-02',
          version: targetTask.version,
        );

        expect(updated.ownerAccepted, isTrue);
        expect(updated.ownerAcceptedAt, isNotNull);
        expect(updated.version, equals(targetTask.version + 1));
        expect(updated.ownerIssueStatus, isNull);
      });

      test('acceptTaskWork throws ConflictException on optimistic lock version mismatch', () async {
        expect(
          () => repository.acceptTaskWork(
            projectId: 'proj-colombo-residence-01',
            milestoneId: 'ms-03',
            taskId: 'task-02',
            version: 999, // stale version
          ),
          throwsA(isA<ConflictException>()),
        );
      });

      test('acceptTaskWork throws ForbiddenException when attempting to accept unpublished draft task', () async {
        expect(
          () => repository.acceptTaskWork(
            projectId: 'proj-colombo-residence-01',
            milestoneId: 'ms-03',
            taskId: 'task-04-unpublished-draft',
            version: 1,
          ),
          throwsA(isA<ForbiddenException>()),
        );
      });

      test('flagTaskIssue successfully records defect note and marks issue open', () async {
        final initial = await repository.getMilestoneDetail('proj-colombo-residence-01', 'ms-03');
        final targetTask = initial.tasks.firstWhere((t) => t.id == 'task-02');

        final updated = await repository.flagTaskIssue(
          projectId: 'proj-colombo-residence-01',
          milestoneId: 'ms-03',
          taskId: 'task-02',
          version: targetTask.version,
          issueTitle: 'Rebar pitch deviation',
          issueNote: 'Rebar tie spacing is 250mm instead of specified 150mm on column C3.',
        );

        expect(updated.ownerIssueStatus, equals('Open'));
        expect(updated.ownerIssueNote, contains('Rebar tie spacing is 250mm'));
        expect(updated.ownerAccepted, isFalse);
        expect(updated.version, equals(targetTask.version + 1));
      });

      test('flagTaskIssue rejects empty issue title or empty defect note', () async {
        expect(
          () => repository.flagTaskIssue(
            projectId: 'proj-colombo-residence-01',
            milestoneId: 'ms-03',
            taskId: 'task-02',
            version: 1,
            issueTitle: '',
            issueNote: 'Some note',
          ),
          throwsA(isA<ArgumentError>()),
        );

        expect(
          () => repository.flagTaskIssue(
            projectId: 'proj-colombo-residence-01',
            milestoneId: 'ms-03',
            taskId: 'task-02',
            version: 1,
            issueTitle: 'Some title',
            issueNote: '   ',
          ),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('acceptMilestoneQuality rejects milestone quality sign-off when tasks are pending or flagged', () async {
        // ms-03 has pending review and flagged tasks, so it is ineligible
        expect(
          () => repository.acceptMilestoneQuality(
            projectId: 'proj-colombo-residence-01',
            milestoneId: 'ms-03',
          ),
          throwsA(isA<StateError>()),
        );
      });

      test('acceptMilestoneQuality accepts sign-off when milestone is fully accepted and eligible', () async {
        final signedOff = await repository.acceptMilestoneQuality(
          projectId: 'proj-colombo-residence-01',
          milestoneId: 'ms-01', // ms-01 Foundation is 100% complete and accepted
        );

        expect(signedOff.status, equals('Accepted'));
        expect(signedOff.acceptedDate, isNotNull);
      });
    });
  });
}
