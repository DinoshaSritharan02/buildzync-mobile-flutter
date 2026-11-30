import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import '../../support/mock_workspace_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/milestone_detail_screen.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/modern_photo_viewer_modal.dart';

void main() {
  group('MilestoneDetailScreen (Dev6 M5-09 / OWN-SCR-020) Widget Tests', () {
    testWidgets('renders milestone header, published tasks, and AI pre-check card', (tester) async {
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: MilestoneDetailScreen(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Milestone Title & Phase Header
      expect(find.text('First Floor Superstructure'), findsWidgets);
      expect(find.textContaining('PHASE 03'), findsOneWidget);
      expect(find.text('In Progress'), findsWidgets);

      // Published tasks are present
      expect(find.text('First Floor Slab Concreting'), findsOneWidget);
      expect(find.text('Column Reinforcement & Shuttering'), findsOneWidget);
      expect(find.text('Brick Masonry & Conduit Layout'), findsOneWidget);

      // Verification photos count label
      expect(find.textContaining('Site Verification Photos'), findsWidgets);

      // AI Visual Photo Pre-Check Card & Mandatory Disclaimer
      expect(find.text('AI Visual Photo Pre-Check'), findsOneWidget);
      expect(find.text('88% Readiness'), findsOneWidget);
      expect(find.text('VISUAL CHECK CATEGORIES (ADVISORY)'), findsOneWidget);
      expect(
        find.textContaining('Visual photo aid only — not structural certification'),
        findsOneWidget,
      );
    });

    testWidgets('CRITICAL: Private / unpublished supervisor draft tasks are strictly shielded and absent',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: MilestoneDetailScreen(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Unpublished draft task MUST NOT be found in widget tree
      expect(find.text('Plumbing Waste Line Sleeves'), findsNothing);
      expect(find.textContaining('Internal draft: Sleeves cast in slab'), findsNothing);
    });

    testWidgets('tapping site photo opens ModernPhotoViewerModal with zoom controls', (tester) async {
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: MilestoneDetailScreen(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find photo thumbnail in task
      final photoFinder = find.text('Photo #1 🔍').first;
      expect(photoFinder, findsOneWidget);

      // Tap thumbnail to open photo viewer modal
      await tester.tap(photoFinder);
      await tester.pumpAndSettle();

      // Verify modal is displayed
      expect(find.byType(ModernPhotoViewerModal), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.text('Reset Zoom'), findsOneWidget);

      // Close modal
      final closeBtn = find.byIcon(Icons.close);
      expect(closeBtn, findsOneWidget);
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      expect(find.byType(ModernPhotoViewerModal), findsNothing);
    });

    testWidgets('Accept Task action triggers confirmation dialog and marks task accepted', (tester) async {
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: MilestoneDetailScreen(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find "Accept Task" on task-02
      final acceptBtn = find.widgetWithText(ElevatedButton, 'Accept Task').first;
      expect(acceptBtn, findsOneWidget);

      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();

      // Dialog opens
      expect(find.text('Accept Task Work'), findsOneWidget);
      final confirmBtn = find.text('Confirm Accept');
      expect(confirmBtn, findsOneWidget);

      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Accepted banner is visible
      expect(find.textContaining('verified and accepted'), findsWidgets);
    });

    testWidgets('Flag Issue action opens bottom sheet, validates empty note, and flags defect', (tester) async {
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: MilestoneDetailScreen(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final flagBtn = find.widgetWithText(OutlinedButton, 'Flag Issue').first;
      expect(flagBtn, findsOneWidget);

      await tester.tap(flagBtn);
      await tester.pumpAndSettle();

      // Bottom sheet is visible
      expect(find.text('Flag Task Quality Issue'), findsOneWidget);
      expect(find.text('Send Defect to Contractor PM'), findsOneWidget);

      // Attempt to submit without filling defect note -> triggers validation error
      await tester.tap(find.text('Send Defect to Contractor PM'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a detailed rectification note'), findsOneWidget);

      // Enter defect note
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Defect / Rectification Note *'),
        'Rebar tie spacing is 250mm, needs re-tying to 150mm as per drawing S-04.',
      );
      await tester.pumpAndSettle();

      // Submit
      await tester.tap(find.text('Send Defect to Contractor PM'));
      await tester.pumpAndSettle();

      // SnackBar confirmation
      expect(find.text('Issue flagged to Contractor PM for task rectification.'), findsOneWidget);
    });

    testWidgets('Milestone Quality Sign-Off is disabled when tasks are pending, and enabled when completed',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. Ineligible milestone (ms-03): button disabled with warning
      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: MilestoneDetailScreen(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.textContaining('All published tasks in this milestone must be inspected and accepted'),
        findsOneWidget,
      );
      final disabledButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Accept All Tasks First (1/3)'),
      );
      expect(disabledButton.onPressed, isNull);

      // 2. Fully accepted milestone (ms-01): displays certified sign-off banner
      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: MilestoneDetailScreen(
              projectId: 'proj-colombo-residence-01',
              milestoneId: 'ms-01',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('This milestone is formally accepted and certified by the Project Owner.'),
        findsOneWidget,
      );
    });

    testWidgets('renders error view when unauthorized project ID is requested', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: MilestoneDetailScreen(
              projectId: 'unauthorized-project-403',
              milestoneId: 'ms-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Unable to Load Milestone'), findsOneWidget);
    });
  });
}
