
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  group('Workspace Providers (Dev6 M0-14 & M4-07) Tests', () {
    test('workspaceProjectProvider loads ActiveProjectModel on success', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final project = await container.read(
        workspaceProjectProvider('proj-colombo-residence-01').future,
      );

      expect(project.id, equals('proj-colombo-residence-01'));
      expect(project.status, equals('ACTIVE'));
      expect(project.milestones, isNotEmpty);
      expect(project.notices, isNotEmpty);
    });

    test('workspaceProjectProvider yields AsyncError on missing project', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final sub = container.listen(
        workspaceProjectProvider('missing-project-123'),
        (_, _) {},
      );
      addTearDown(sub.close);

      // Wait for the future to complete.
      await Future<void>.delayed(Duration.zero);

      final state = container.read(
        workspaceProjectProvider('missing-project-123'),
      );

      expect(state.hasError, isTrue);
      expect(state.error, isA<NotFoundException>());
    });

    test('workspaceMilestonesProvider loads milestone list', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final milestones = await container.read(
        workspaceMilestonesProvider('proj-colombo-residence-01').future,
      );

      expect(milestones.length, equals(5));
      expect(milestones[0].title, equals('Foundation & Substructure'));
      // ms-03 contains 3 published tasks and 1 unpublished supervisor draft.
      // Only the 3 published tasks must be visible to the Owner.
      expect(milestones[2].tasks.length, equals(3));
      expect(
        milestones[2].tasks.every((task) => task.publishedToOwner),
        isTrue,
      );
    });

    test('workspaceNoticesProvider loads project notices list', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notices = await container.read(
        workspaceNoticesProvider('proj-colombo-residence-01').future,
      );

      expect(notices.length, equals(3));
      expect(notices[0].category, equals('Quality'));
      expect(notices[1].category, equals('Milestone'));
      expect(notices[2].category, equals('Finance'));
    });

    test('workspaceMilestoneFilterProvider changes state properly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container.read(workspaceMilestoneFilterProvider),
        equals(MilestoneFilterOption.all),
      );

      container
          .read(workspaceMilestoneFilterProvider.notifier)
          .setFilter(MilestoneFilterOption.inProgress);

      expect(
        container.read(workspaceMilestoneFilterProvider),
        equals(MilestoneFilterOption.inProgress),
      );

      container
          .read(workspaceMilestoneFilterProvider.notifier)
          .setFilter(MilestoneFilterOption.accepted);

      expect(
        container.read(workspaceMilestoneFilterProvider),
        equals(MilestoneFilterOption.accepted),
      );
    });

    // ==========================================================
    // DEV6 M5-09: MILESTONE DETAIL AND INSPECTION NOTIFIER TESTS
    // ==========================================================

    group('Dev6 M5-09 Milestone Detail & Inspection Notifier Tests', () {
      test('workspaceMilestoneDetailProvider loads milestone detail correctly', () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        const key = MilestoneQueryKey(
          projectId: 'proj-colombo-residence-01',
          milestoneId: 'ms-03',
        );

        final milestone = await container.read(
          workspaceMilestoneDetailProvider(key).future,
        );

        expect(milestone.id, equals('ms-03'));
        expect(milestone.title, equals('First Floor Superstructure'));

        // Private supervisor drafts must not be visible.
        expect(
          milestone.tasks.every((task) => task.publishedToOwner),
          isTrue,
        );
      });

      test('workspaceInspectionNotifierProvider accepts task and updates state', () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        const key = MilestoneQueryKey(
          projectId: 'proj-colombo-residence-01',
          milestoneId: 'ms-03',
        );

        final initial = await container.read(
          workspaceMilestoneDetailProvider(key).future,
        );

        final task = initial.tasks.firstWhere(
          (task) => task.id == 'task-02',
        );

        final success = await container
            .read(workspaceInspectionNotifierProvider.notifier)
            .acceptTask(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
              taskId: 'task-02',
              version: task.version,
            );

        expect(success, isTrue);

        final updated = await container.read(
          workspaceMilestoneDetailProvider(key).future,
        );

        final updatedTask = updated.tasks.firstWhere(
          (task) => task.id == 'task-02',
        );

        expect(updatedTask.ownerAccepted, isTrue);
      });

      test('workspaceInspectionNotifierProvider flags issue and updates task', () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        const key = MilestoneQueryKey(
          projectId: 'proj-colombo-residence-01',
          milestoneId: 'ms-03',
        );

        final initial = await container.read(
          workspaceMilestoneDetailProvider(key).future,
        );

        final task = initial.tasks.firstWhere(
          (task) => task.id == 'task-02',
        );

        final success = await container
            .read(workspaceInspectionNotifierProvider.notifier)
            .flagIssue(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
              taskId: 'task-02',
              version: task.version,
              issueTitle: 'Cracking along beam soffit',
              issueNote: 'Visible hairline cracks on beam B12 span.',
            );

        expect(success, isTrue);

        final updated = await container.read(
          workspaceMilestoneDetailProvider(key).future,
        );

        final updatedTask = updated.tasks.firstWhere(
          (task) => task.id == 'task-02',
        );

        expect(updatedTask.ownerIssueStatus, equals('Open'));
        expect(
          updatedTask.ownerIssueNote,
          contains('Visible hairline cracks'),
        );
      });

      test('workspaceInspectionNotifierProvider performs milestone quality sign-off', () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        const key = MilestoneQueryKey(
          projectId: 'proj-colombo-residence-01',
          milestoneId: 'ms-01',
        );

        final success = await container
            .read(workspaceInspectionNotifierProvider.notifier)
            .acceptMilestoneQuality(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-01',
            );

        expect(success, isTrue);

        final updated = await container.read(
          workspaceMilestoneDetailProvider(key).future,
        );

        expect(updated.status, equals('Accepted'));
      });
    });

    group('Dev6 M5-09 Milestone Detail & Inspection Notifier Tests', () {
      test('workspaceMilestoneDetailProvider loads milestone detail correctly', () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        const key = MilestoneQueryKey(projectId: 'proj-colombo-residence-01', milestoneId: 'ms-03');
        final milestone = await container.read(workspaceMilestoneDetailProvider(key).future);

        expect(milestone.id, equals('ms-03'));
        expect(milestone.title, equals('First Floor Superstructure'));
        expect(milestone.tasks.every((t) => t.publishedToOwner), isTrue);
      });

      test('workspaceInspectionNotifierProvider accepts task and updates state', () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        const key = MilestoneQueryKey(projectId: 'proj-colombo-residence-01', milestoneId: 'ms-03');
        final initial = await container.read(workspaceMilestoneDetailProvider(key).future);
        final task = initial.tasks.firstWhere((t) => t.id == 'task-02');

        final success = await container.read(workspaceInspectionNotifierProvider.notifier).acceptTask(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
              taskId: 'task-02',
              version: task.version,
            );

        expect(success, isTrue);

        final updated = await container.read(workspaceMilestoneDetailProvider(key).future);
        final updatedTask = updated.tasks.firstWhere((t) => t.id == 'task-02');
        expect(updatedTask.ownerAccepted, isTrue);
      });

      test('workspaceInspectionNotifierProvider flags issue and updates task', () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        const key = MilestoneQueryKey(projectId: 'proj-colombo-residence-01', milestoneId: 'ms-03');
        final initial = await container.read(workspaceMilestoneDetailProvider(key).future);
        final task = initial.tasks.firstWhere((t) => t.id == 'task-02');

        final success = await container.read(workspaceInspectionNotifierProvider.notifier).flagIssue(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
              taskId: 'task-02',
              version: task.version,
              issueTitle: 'Cracking along beam soffit',
              issueNote: 'Visible hairline cracks on beam B12 span.',
            );

        expect(success, isTrue);

        final updated = await container.read(workspaceMilestoneDetailProvider(key).future);
        final updatedTask = updated.tasks.firstWhere((t) => t.id == 'task-02');
        expect(updatedTask.ownerIssueStatus, equals('Open'));
        expect(updatedTask.ownerIssueNote, contains('Visible hairline cracks'));
      });

      test('workspaceInspectionNotifierProvider performs milestone quality sign-off', () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        const key = MilestoneQueryKey(projectId: 'proj-colombo-residence-01', milestoneId: 'ms-01');
        final success = await container.read(workspaceInspectionNotifierProvider.notifier).acceptMilestoneQuality(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-01',
            );

        expect(success, isTrue);

        final updated = await container.read(workspaceMilestoneDetailProvider(key).future);
        expect(updated.status, equals('Accepted'));
      });
    });

    test('workspaceNoticesProvider loads project notices list', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notices =
          await container.read(workspaceNoticesProvider('proj-colombo-residence-01').future);

      expect(notices.length, equals(3));
      expect(notices[0].category, equals('Quality'));
      expect(notices[1].category, equals('Milestone'));
      expect(notices[2].category, equals('Finance'));
    });

    test('workspaceMilestoneFilterProvider changes state properly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(workspaceMilestoneFilterProvider), equals(MilestoneFilterOption.all));

      container.read(workspaceMilestoneFilterProvider.notifier).setFilter(MilestoneFilterOption.inProgress);
      expect(container.read(workspaceMilestoneFilterProvider), equals(MilestoneFilterOption.inProgress));

      container.read(workspaceMilestoneFilterProvider.notifier).setFilter(MilestoneFilterOption.accepted);
      expect(container.read(workspaceMilestoneFilterProvider), equals(MilestoneFilterOption.accepted));
    });
  });
}
