import '../../support/mock_workspace_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  group('M5-10: Reinspection, Rectification History & Notification Providers Tests', () {
    const testProjectId = 'proj-colombo-residence-01';
    const testMilestoneId = 'ms-03';
    const testTaskId = 'task-03';
    const queryKey = TaskQueryKey(
      projectId: testProjectId,
      milestoneId: testMilestoneId,
      taskId: testTaskId,
    );

    test('taskRectificationHistoryProvider loads history entries for task', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final history = await container.read(taskRectificationHistoryProvider(queryKey).future);
      expect(history, isNotEmpty);
      expect(history.any((h) => h.actorRole == 'Project Owner'), isTrue);
      expect(history.any((h) => h.actorRole == 'Contractor PM'), isTrue);
    });

    test('taskEvidenceRevisionsProvider loads evidence revisions for task', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final revisions = await container.read(taskEvidenceRevisionsProvider(queryKey).future);
      expect(revisions, isNotEmpty);
      expect(revisions.first.taskId, equals(testTaskId));
      expect(revisions.first.revisionNumber, equals(1));
    });

    test('revisionNotificationsProvider loads project notifications', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final notifs = await container.read(revisionNotificationsProvider(testProjectId).future);
      expect(notifs, isNotEmpty);
      expect(notifs.first.projectId, equals(testProjectId));
    });

    test('unreadRevisionNotificationsCountProvider accurately counts unread notifications', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      // Pre-load notifications first
      await container.read(revisionNotificationsProvider(testProjectId).future);
      final unreadCount = container.read(unreadRevisionNotificationsCountProvider(testProjectId));
      expect(unreadCount, greaterThanOrEqualTo(1));
    });

    test('WorkspaceInspectionNotifier reinspectTask mutates state and updates providers', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final notifier = container.read(workspaceInspectionNotifierProvider.notifier);

      // Reinspect and Accept with current version = 1
      final success = await notifier.reinspectTask(
        projectId: testProjectId,
        milestoneId: testMilestoneId,
        taskId: testTaskId,
        version: 1, // task-03 is currently version 1
        accept: true,
      );

      expect(success, isTrue);

      // State of inspection provider should be Success after action
      final inspectionState = container.read(workspaceInspectionNotifierProvider);
      expect(inspectionState, isA<InspectionActionSuccess>());

      // Provider invalidation check: read updated history
      final history = await container.read(taskRectificationHistoryProvider(queryKey).future);
      expect(history.last.status, equals('Accepted'));
    });

    test('WorkspaceInspectionNotifier markNotificationRead updates unread count', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final initialNotifs = await container.read(revisionNotificationsProvider(testProjectId).future);
      final unreadNotif = initialNotifs.firstWhere((n) => !n.isRead);

      final notifier = container.read(workspaceInspectionNotifierProvider.notifier);
      await notifier.markNotificationRead(
        projectId: testProjectId,
        notificationId: unreadNotif.id,
      );

      final updatedNotifs = await container.read(revisionNotificationsProvider(testProjectId).future);
      final target = updatedNotifs.firstWhere((n) => n.id == unreadNotif.id);
      expect(target.isRead, isTrue);
    });
  });
}
