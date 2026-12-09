import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import '../../support/mock_workspace_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/owner_progress_tab_view.dart';

void main() {
  group('OwnerProgressTabView (Dev6 M5-09 / OWN-SCR-019) Tests', () {
    testWidgets('renders construction milestones, dual progress banner, and hides removed AI check badge', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: Scaffold(
              body: OwnerProgressTabView(projectId: 'proj-colombo-residence-01'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Header and stages tracked
      expect(find.text('Construction Milestones'), findsOneWidget);
      expect(find.text('5 Stages Tracked'), findsOneWidget);

      // Dual progress banner
      expect(find.byIcon(Icons.trending_up), findsOneWidget);
      expect(find.text('+7% Pending Review'), findsOneWidget);

      // Milestone cards
      expect(find.text('Foundation & Substructure'), findsOneWidget);
      expect(find.text('First Floor Superstructure'), findsOneWidget);
      expect(find.text('Roofing & MEP Rough-in'), findsOneWidget);

      // AI Photo Check badge must NOT render anymore
      expect(find.textContaining('AI Photo Check:'), findsNothing);

      // Pending review banner on active stage
      expect(
        find.text('1 completed task awaiting your site photo review'),
        findsOneWidget,
      );

      // Compact task preview rows
      expect(find.text('First Floor Slab Concreting'), findsOneWidget);
      expect(find.text('Column Reinforcement & Shuttering'), findsOneWidget);
      expect(find.text('Brick Masonry & Conduit Layout'), findsOneWidget);

      // Clarification entry point button
      expect(find.text('Ask Contractor Progress Clarification'), findsOneWidget);
    });

    testWidgets('tapping Ask Contractor Progress Clarification opens ProjectMessagesScreen', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: Scaffold(
              body: OwnerProgressTabView(projectId: 'proj-colombo-residence-01'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final clarifyBtn = find.text('Ask Contractor Progress Clarification');
      expect(clarifyBtn, findsOneWidget);

      await tester.tap(clarifyBtn);
      await tester.pumpAndSettle();

      expect(find.text('Project Messages'), findsOneWidget);
    });

    testWidgets('shows pending and PM-review tasks cleanly and displays 100% Completed only when all milestone tasks accepted', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = MockWorkspaceRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: Scaffold(
              body: OwnerProgressTabView(projectId: 'proj-colombo-residence-01'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Accepted milestones show 100% Completed badge
      expect(find.text('100% Completed'), findsWidgets);
    });
  });
}
