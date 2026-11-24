import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/variation_detail_screen.dart';

void main() {
  const testProjectId = 'proj-colombo-residence-01';
  late MockWorkspaceRepository repository;

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  Widget buildTestWidget({required String variationId}) {
    return ProviderScope(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        home: VariationDetailScreen(
          projectId: testProjectId,
          variationId: variationId,
        ),
      ),
    );
  }

  group('OWN-SCR-029: VariationDetailScreen Widget Tests', () {
    setUp(() {
      repository = MockWorkspaceRepository();
    });

    testWidgets('renders proposal summary, scope comparison, assessment, and contract impact projection', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestWidget(variationId: 'var-02'));
      await tester.pumpAndSettle();

      // Screen title and Header card
      expect(find.text('Variation Assessment'), findsOneWidget);
      expect(find.text('VAR-002'), findsOneWidget);
      expect(find.text('Balcony Cantilever Extension & Structural Glass'), findsOneWidget);
      expect(find.text('Contractor Proposal'), findsOneWidget);
      expect(find.text('Ver. 1'), findsOneWidget);

      // Scope comparison
      expect(find.text('Scope Comparison'), findsOneWidget);
      expect(find.text('Original Agreed Scope'), findsOneWidget);
      expect(find.text('Proposed Revised Scope'), findsOneWidget);

      // Contractor impact assessment
      expect(find.text('Contractor Impact Assessment'), findsOneWidget);
      expect(find.text('+ LKR 450,000.00'), findsNWidgets(2)); // in assessment card and in impact card
      expect(find.text('+5 calendar days'), findsOneWidget);

      // Resulting contract impact projection
      expect(find.text('Resulting Contract Impact'), findsOneWidget);
      expect(find.text('Original Contract Baseline'), findsOneWidget);
      expect(find.text('LKR 34,500,000.00'), findsOneWidget);
      expect(find.text('Current Approved Contract'), findsOneWidget);
      expect(find.text('Projected Total if Approved'), findsOneWidget);
      expect(find.text('LKR 35,450,000.00'), findsOneWidget);

      // Invariant banner
      expect(
        find.text(
          'Strict contract invariant: Only formal Owner approval mutates approved contract total. Proposing a variation never alters active baseline.',
        ),
        findsOneWidget,
      );

      // Action buttons for assessed variation
      expect(find.text('Approve Variation & Update Baseline'), findsOneWidget);
      expect(find.text('Reject Variation Proposal'), findsOneWidget);
      expect(find.text('Request Clarification / Return Note'), findsOneWidget);
    });

    testWidgets('approval flow opens dialog, displays exact version, and confirms approval', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestWidget(variationId: 'var-02'));
      await tester.pumpAndSettle();

      // Tap Approve button
      await tester.tap(find.text('Approve Variation & Update Baseline'));
      await tester.pumpAndSettle();

      // Confirmation dialog
      expect(find.text('Approve Scope Variation'), findsOneWidget);
      expect(find.textContaining('Version 1'), findsOneWidget);
      expect(find.text('Confirm Approval'), findsOneWidget);

      // Tap Cancel first to test decline/cancel UI
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Approve Scope Variation'), findsNothing);

      // Re-open and Confirm
      await tester.tap(find.text('Approve Variation & Update Baseline'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm Approval'));
      await tester.pumpAndSettle();

      // SnackBar displayed and status updated to Approved Baseline
      expect(
        find.text('Variation approved. Active project contract baseline updated.'),
        findsOneWidget,
      );
      expect(find.text('Approved Baseline · Applied to Contract'), findsOneWidget);
    });

    testWidgets('rejection flow validates mandatory reason and confirms rejection', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestWidget(variationId: 'var-03'));
      await tester.pumpAndSettle();

      // Tap Reject button
      await tester.tap(find.text('Reject Variation Proposal'));
      await tester.pumpAndSettle();

      // Rejection dialog
      expect(find.text('Confirm Rejection'), findsOneWidget);

      // Attempt submit with empty reason
      await tester.tap(find.text('Confirm Rejection'));
      await tester.pumpAndSettle();
      expect(find.text('Mandatory: Please provide a reason for rejection.'), findsOneWidget);

      // Enter rejection reason
      await tester.enterText(
        find.widgetWithText(TextField, 'Rejection Reason *'),
        'Prefer gypsum acoustic board insulation rather than brick masonry.',
      );
      await tester.tap(find.text('Confirm Rejection'));
      await tester.pumpAndSettle();

      // Rejection confirmed
      expect(find.text('Variation proposal rejected.'), findsOneWidget);
      expect(find.text('Variation Proposal Rejected'), findsOneWidget);
      expect(
        find.textContaining('Prefer gypsum acoustic board insulation'),
        findsOneWidget,
      );
    });

    testWidgets('clarification flow sends note to Contractor PM', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestWidget(variationId: 'var-02'));
      await tester.pumpAndSettle();

      // Tap Clarification button
      await tester.tap(find.text('Request Clarification / Return Note'));
      await tester.pumpAndSettle();

      expect(find.text('Request Clarification'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Clarification Note *'),
        'Can we use frameless glass shoes instead of external spigots?',
      );
      await tester.tap(find.text('Send Note'));
      await tester.pumpAndSettle();

      expect(find.text('Clarification note sent to Contractor PM.'), findsOneWidget);
    });

    testWidgets('withdrawing open Owner proposal cancels request and updates UI', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // var-04 is open Owner request (status: proposed)
      await tester.pumpWidget(buildTestWidget(variationId: 'var-04'));
      await tester.pumpAndSettle();

      expect(find.text('Awaiting Contractor Cost & Schedule Assessment'), findsOneWidget);
      expect(find.text('Withdraw Proposal'), findsOneWidget);

      // Tap Withdraw Proposal
      await tester.tap(find.text('Withdraw Proposal'));
      await tester.pumpAndSettle();

      // Confirmation dialog
      expect(find.text('Withdraw Scope Change Request'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Withdraw Proposal'));
      await tester.pumpAndSettle();

      // SnackBar shown
      expect(find.text('Variation proposal withdrawn.'), findsOneWidget);
    });
  });
}
