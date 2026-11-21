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
  });
}
