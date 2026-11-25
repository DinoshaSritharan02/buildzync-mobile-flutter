import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/app_notification_item.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  late MockWorkspaceRepository repository;
  const testProjectId = 'colombo-villa-active';

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  group('M6-18 Notification Centre & Deep Link Security', () {
    test('getNotifications returns categorized notification items', () async {
      final list = await repository.getNotifications(projectId: testProjectId);
      expect(list.isNotEmpty, isTrue);

      // Filter unread
      final unread = await repository.getNotifications(
        projectId: testProjectId,
        unreadOnly: true,
      );
      for (final n in unread) {
        expect(n.isRead, isFalse);
      }
    });

    test('markNotificationRead updates read state and sets timestamp', () async {
      await repository.markNotificationRead('notif-01');

      final list = await repository.getNotifications(projectId: testProjectId);
      final notif01 = list.firstWhere((n) => n.id == 'notif-01');
      expect(notif01.isRead, isTrue);
      expect(notif01.readAt, isNotNull);
    });

    test('markAllNotificationsRead marks all project notifications as read', () async {
      await repository.markAllNotificationsRead(projectId: testProjectId);

      final list = await repository.getNotifications(projectId: testProjectId);
      for (final n in list) {
        expect(n.isRead, isTrue);
      }
    });

    test('validateAndResolveDeepLink authorizes valid deep link and marks notification read', () async {
      final list = await repository.getNotifications();
      final validNotif = list.firstWhere((n) => n.id == 'notif-01');

      final result = await repository.validateAndResolveDeepLink(
        currentProjectId: testProjectId,
        notification: validNotif,
      );

      expect(result.status, DeepLinkAccessStatus.authorized);
      expect(result.targetRoute, '/project/$testProjectId/actions/decisions/dec-01');

      // Verify read state was automatically marked read upon authorized navigation
      final updatedList = await repository.getNotifications();
      expect(updatedList.firstWhere((n) => n.id == 'notif-01').isRead, isTrue);
    });

    test('validateAndResolveDeepLink strictly denies wrong-project target (M6-18 Invariant)', () async {
      final list = await repository.getNotifications();
      // notif-05 points to project-beta-restricted where Owner has NO membership
      final foreignNotif = list.firstWhere((n) => n.id == 'notif-05');

      final result = await repository.validateAndResolveDeepLink(
        currentProjectId: testProjectId,
        notification: foreignNotif,
      );

      expect(result.status, DeepLinkAccessStatus.deniedWrongProject);
      expect(result.isAuthorized, isFalse);
      expect(result.denialReason, contains('Cross-project access denied'));
    });

    test('validateAndResolveDeepLink strictly rejects external URL injection & phishing', () async {
      final list = await repository.getNotifications();
      // notif-06 has an external phishing URL
      final phishingNotif = list.firstWhere((n) => n.id == 'notif-06');

      final result = await repository.validateAndResolveDeepLink(
        currentProjectId: testProjectId,
        notification: phishingNotif,
      );

      expect(result.status, DeepLinkAccessStatus.invalidDestination);
      expect(result.isAuthorized, isFalse);
      expect(result.denialReason, contains('External or unverified URL'));
    });
  });

  group('M6-18 Notification Riverpod Providers', () {
    test('appNotificationFilterProvider filters notifications by category and unread state', () async {
      final container = ProviderContainer(
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Filter: Unread
      container.read(appNotificationFilterProvider.notifier).setFilter(NotificationFilterOption.unread);
      var filtered = await container.read(filteredAppNotificationsProvider(testProjectId).future);
      for (final n in filtered) {
        expect(n.isRead, isFalse);
      }

      // Filter: Approvals
      container.read(appNotificationFilterProvider.notifier).setFilter(NotificationFilterOption.approvals);
      filtered = await container.read(filteredAppNotificationsProvider(testProjectId).future);
      for (final n in filtered) {
        expect(n.category, NotificationCategory.approvals);
      }
    });

    test('WorkspaceNotificationActionNotifier resolves deep link and invalidates counters', () async {
      final container = ProviderContainer(
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final list = await repository.getNotifications();
      final notif = list.firstWhere((n) => n.id == 'notif-02');

      final result = await container
          .read(workspaceNotificationActionNotifierProvider.notifier)
          .resolveDeepLink(
            currentProjectId: testProjectId,
            notification: notif,
          );

      expect(result.status, DeepLinkAccessStatus.authorized);
      expect(result.targetRoute, contains('/finance/claim/clm-02'));
    });
  });
}
