import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/finish_decision_detail_screen.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/owner_decision_centre_screen.dart';

void main() {
  const testProjectId = 'colombo-villa-active';
  late MockWorkspaceRepository repository;

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  Widget buildDecisionCentreTestWidget() {
    return ProviderScope(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(
        home: OwnerDecisionCentreScreen(projectId: testProjectId),
      ),
    );
  }

  Widget buildDecisionDetailTestWidget({required String decisionId}) {
    return ProviderScope(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        home: FinishDecisionDetailScreen(
          projectId: testProjectId,
          decisionId: decisionId,
        ),
      ),
    );
  }

  group('OWN-SCR-026: OwnerDecisionCentreScreen Widget Tests', () {
    testWidgets('renders header, summary KPI cards, filter chips, and decision cards', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildDecisionCentreTestWidget());
      await tester.pumpAndSettle();

      // Title & KPI summary
      expect(find.text('Decision Centre'), findsOneWidget);
      expect(find.text('Action Needed'), findsOneWidget);
      expect(find.text('3 Pending'), findsOneWidget);
      expect(find.text('2 / 6 Done'), findsOneWidget);

      // Filter chips
      expect(find.widgetWithText(FilterChip, 'All'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Pending'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Approved'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Rejected'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Payment Sent'), findsOneWidget);

      // Decision cards
      expect(find.text('Master Bathroom Floor & Wall Tiles Package'), findsOneWidget);
      expect(find.text('Powder Room Sanitaryware & Tapware Set'), findsOneWidget);
      expect(find.text('Foundation Grade 30 Ready-Mix Concrete Specification'), findsOneWidget);
    });

    testWidgets('switching filter updates displayed decision cards', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildDecisionCentreTestWidget());
      await tester.pumpAndSettle();

      // Tap 'Approved' filter chip
      await tester.tap(find.widgetWithText(FilterChip, 'Approved'));
      await tester.pumpAndSettle();

      // Approved items should be visible
      expect(find.text('High-Yield Tor Steel Rebar Procurement & Advance'), findsOneWidget);
      expect(find.text('Living Room Internal Acrylic Emulsion Paint'), findsOneWidget);
      // Pending item should NOT be in approved list
      expect(find.text('Master Bathroom Floor & Wall Tiles Package'), findsNothing);
    });
  });

  group('OWN-SCR-027: FinishDecisionDetailScreen Widget Tests', () {
    testWidgets('renders curated finish options with photo preview, prices, recommended badge, and confirm dialog', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildDecisionDetailTestWidget(decisionId: 'dec-01'));
      await tester.pumpAndSettle();

      // Header & Context
      expect(find.text('Decision Review'), findsOneWidget);
      expect(find.text('Master Bathroom Floor & Wall Tiles Package'), findsOneWidget);
      expect(find.text('Contractor PM Context'), findsOneWidget);

      // Curated Options
      expect(find.text('Italian Statuario Glazed Porcelain (600x600mm)'), findsOneWidget);
      expect(find.text('Spanish Concrete Light Grey Matte Porcelain (600x1200mm)'), findsOneWidget);
      expect(find.text('Lanka Tile High-Traffic Homogeneous Ceramic (300x600mm)'), findsOneWidget);
      expect(find.text('Rocell Anthracite Textured Slate Porcelain (600x600mm)'), findsOneWidget);

      // Recommended badge
      expect(find.text('Recommended'), findsOneWidget);

      // Action buttons
      expect(find.text('Confirm Selection'), findsOneWidget);
      expect(find.text('Reject Options'), findsOneWidget);

      // Select first option
      await tester.tap(find.text('Italian Statuario Glazed Porcelain (600x600mm)'));
      await tester.pumpAndSettle();

      // Tap Confirm Selection -> triggers confirmation dialog
      await tester.tap(find.text('Confirm Selection'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm Finish Selection'), findsOneWidget);
      expect(find.text('Confirm'), findsOneWidget);

      // Tap Confirm in dialog
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      // Verify status changed
      expect(find.text('Approved'), findsOneWidget);
    });

    testWidgets('renders standard material spec with Approve and Reject actions', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildDecisionDetailTestWidget(decisionId: 'dec-03'));
      await tester.pumpAndSettle();

      expect(find.text('Technical Engineering Specification'), findsOneWidget);
      expect(find.text('Tokyo Supermix C30/37 Marine Grade SRPC'), findsOneWidget);
      expect(find.text('Approve Spec'), findsOneWidget);
      expect(find.text('Reject Spec'), findsOneWidget);

      // Tap Approve Spec
      await tester.tap(find.text('Approve Spec'));
      await tester.pumpAndSettle();

      expect(find.text('Approved'), findsOneWidget);
    });

    testWidgets('renders material advance payment section and records payment sent', (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildDecisionDetailTestWidget(decisionId: 'dec-04'));
      await tester.pumpAndSettle();

      expect(find.text('Material Advance Payment'), findsOneWidget);
      expect(find.text('Record Bank Transfer Reference (Form F13)'), findsOneWidget);

      // Fill in transaction ref
      await tester.enterText(
        find.widgetWithText(TextField, 'Bank Transaction / Ref Number *'),
        'TXN-ADV-AUTO-11',
      );
      await tester.pumpAndSettle();

      // Tap Record Advance Payment Sent
      await tester.tap(find.text('Record Advance Payment Sent'));
      await tester.pumpAndSettle();

      expect(find.text('Payment Sent · Awaiting PM Bank Verification'), findsOneWidget);
    });
  });
}
