import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/variation_list_screen.dart';

void main() {
  const testProjectId = 'proj-colombo-residence-01';
  late MockWorkspaceRepository repository;

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  Widget buildTestWidget() {
    return ProviderScope(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(
        home: VariationListScreen(projectId: testProjectId),
      ),
    );
  }

  group('OWN-SCR-028: VariationListScreen Widget Tests', () {
    testWidgets('renders screen header, action buttons, and filter chips', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Screen title and header
      expect(find.text('Scope Variations'), findsOneWidget);
      expect(find.text('Change Requests'), findsOneWidget);
      expect(find.text('New Request'), findsOneWidget);

      // Filter chips
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Pending Decision'), findsOneWidget);
      expect(find.text('In Review'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);
      expect(find.text('Rejected'), findsNWidgets(2)); // Filter chip and VAR-006 status badge
    });

    testWidgets('renders variation cards with badges, cost and schedule impacts', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Variations from seed
      expect(find.text('VAR-001'), findsOneWidget);
      expect(find.text('Master Bedroom Italian Porcelain Tile Upgrade'), findsOneWidget);
      expect(find.text('Approved Baseline'), findsOneWidget);

      expect(find.text('VAR-002'), findsOneWidget);
      expect(find.text('Balcony Cantilever Extension & Structural Glass'), findsOneWidget);
      expect(find.text('Assessed (Pending Decision)'), findsNWidgets(2)); // var-02 and var-03
      expect(find.text('Cost Impact: + LKR 450,000.00'), findsOneWidget);
      expect(find.text('+5 calendar days'), findsOneWidget);

      expect(find.text('VAR-003'), findsOneWidget);
      expect(find.text('Drywall Partition Deletion & Brick Wall Substitution'), findsOneWidget);
      expect(find.text('Cost Impact: - LKR 200,000.00'), findsOneWidget);
      expect(find.text('-2 calendar days'), findsOneWidget);
    });

    testWidgets('filter chips filter variation list correctly', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap Pending Decision filter
      await tester.tap(find.text('Pending Decision'));
      await tester.pumpAndSettle();

      // Only var-02 and var-03 should be displayed
      expect(find.text('VAR-002'), findsOneWidget);
      expect(find.text('VAR-003'), findsOneWidget);
      expect(find.text('VAR-001'), findsNothing);
      expect(find.text('VAR-004'), findsNothing);

      // Tap Approved filter
      await tester.tap(find.text('Approved'));
      await tester.pumpAndSettle();

      expect(find.text('VAR-001'), findsOneWidget);
      expect(find.text('VAR-002'), findsNothing);
    });

    testWidgets('opens Form F14 modal bottom sheet and submits new scope change request', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap New Request
      await tester.tap(find.text('New Request'));
      await tester.pumpAndSettle();

      // Form F14 modal elements
      expect(find.text('Submit Change Request'), findsOneWidget);
      expect(find.text('Submit Proposal for Assessment'), findsOneWidget);

      // Attempt submit without filling fields
      await tester.tap(find.text('Submit Proposal for Assessment'));
      await tester.pumpAndSettle();
      expect(find.text('Please fill all mandatory fields marked with (*).'), findsOneWidget);

      // Fill form fields
      await tester.enterText(
        find.widgetWithText(TextField, 'Affected Work Item / Trade *'),
        'Ceiling & Lighting',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Scope Change Title *'),
        'Cove Lighting Channel Addition',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Proposed Change Description *'),
        'Add 12m perimeter plasterboard cove lighting channel.',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Reason for Request *'),
        'Living room indirect mood lighting upgrade.',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Est. Cost (LKR, optional)'),
        '75000',
      );

      // Submit proposal
      await tester.tap(find.text('Submit Proposal for Assessment'));
      await tester.pumpAndSettle();

      // Modal closed and SnackBar shown
      expect(find.text('Submit Change Request'), findsNothing);
      expect(
        find.text('Variation proposed. Awaiting Contractor cost/schedule assessment.'),
        findsOneWidget,
      );

      // New variation visible in list
      expect(find.text('Cove Lighting Channel Addition'), findsOneWidget);
    });
  });
}
