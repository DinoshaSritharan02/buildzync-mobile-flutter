import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/notification_centre_screen.dart';

void main() {
  late MockWorkspaceRepository repository;

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  Widget buildNotificationCentreTestWidget({required AuthState authState}) {
    return ProviderScope(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repository),
        authNotifierProvider.overrideWith(() => _TestAuthNotifier(authState)),
      ],
      child: const MaterialApp(
        home: NotificationCentreScreen(projectId: 'colombo-villa-active'),
      ),
    );
  }

  group('OWN-SCR-032: NotificationCentreScreen Widget Tests', () {
    testWidgets('renders guest gate when unauthenticated', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        buildNotificationCentreTestWidget(authState: const AuthUnauthenticated()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign In to View Notifications'), findsOneWidget);
      expect(find.text('Sign In / Register'), findsOneWidget);
      expect(find.text('Mark All Read'), findsNothing);
    });

    testWidgets('renders categorized notifications, unread badges, and filters when authenticated', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final session = UserSession(
        userId: 'owner-charan-01',
        email: 'charan.owner@buildzync.com',
        fullName: 'Charan Perera',
        district: 'Colombo',
        accessToken: 'mock-jwt-token',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
        userCategory: 'OWNER',
      );

      await tester.pumpWidget(
        buildNotificationCentreTestWidget(authState: AuthAuthenticated(session)),
      );
      await tester.pumpAndSettle();

      // Screen title and action
      expect(find.text('Notification Centre'), findsOneWidget);
      expect(find.text('Mark All Read'), findsOneWidget);

      // Category filter tabs
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Unread'), findsOneWidget);
      expect(find.text('Approvals'), findsOneWidget);
      expect(find.text('Finance'), findsOneWidget);
      expect(find.text('Messages'), findsOneWidget);

      // Notifications in inbox
      expect(find.text('Material Decision Required'), findsOneWidget);
      expect(find.text('Milestone Claim Submitted'), findsOneWidget);
      expect(find.text('New Contractor Message'), findsOneWidget);

      // Mark all as read
      await tester.tap(find.text('Mark All Read'));
      await tester.pumpAndSettle();

      // Mark All Read button disappears when unreadCount == 0
      expect(find.text('Mark All Read'), findsNothing);
    });

    testWidgets('tapping wrong-project notification triggers AccessDeniedScreen (Security Invariant)', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final session = UserSession(
        userId: 'owner-charan-01',
        email: 'charan.owner@buildzync.com',
        fullName: 'Charan Perera',
        district: 'Colombo',
        accessToken: 'mock-jwt-token',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
        userCategory: 'OWNER',
      );

      await tester.pumpWidget(
        buildNotificationCentreTestWidget(authState: AuthAuthenticated(session)),
      );
      await tester.pumpAndSettle();

      // Tap the wrong-project notification item (notif-05)
      await tester.tap(find.text('Restricted Project Notification Test'));
      await tester.pumpAndSettle();

      // AccessDeniedScreen is pushed
      expect(find.text('Cross-Project Access Denied'), findsOneWidget);
      expect(find.text('Return to Active Project'), findsOneWidget);
      expect(find.textContaining('Blocked: /project/project-beta-restricted'), findsOneWidget);
    });
  });
}

class _TestAuthNotifier extends AuthNotifier {
  final AuthState _initialState;
  _TestAuthNotifier(this._initialState);

  @override
  AuthState build() => _initialState;
}
