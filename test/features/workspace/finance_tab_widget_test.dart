import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import '../../support/mock_workspace_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/finance_tab_view.dart';

void main() {
  group('FinanceTabView (OWN-SCR-023 / M6-11) Widget Tests', () {
    const testProjectId = 'proj-colombo-residence-01';

    testWidgets('renders Financial Health header, claim count, and executive hero card', (tester) async {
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
              body: FinanceTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Header
      expect(find.text('Financial Health & Claims'), findsOneWidget);
      expect(find.textContaining('Milestone Claims'), findsOneWidget);

      // Executive Control Hero Card
      expect(find.text('TOTAL AUTHORIZED BUDGET'), findsOneWidget);
      expect(find.text('LKR 36,000,000.00'), findsOneWidget);
      expect(find.text('Baseline: LKR 34,500,000.00'), findsOneWidget);
      expect(find.text('Paid to Contractor'), findsOneWidget);
      expect(find.text('LKR 12,000,000.00'), findsOneWidget);
      expect(find.text('Remaining Balance'), findsOneWidget);
      expect(find.text('LKR 24,000,000.00'), findsOneWidget);
      expect(find.textContaining('Disbursed across Milestones'), findsOneWidget);
    });

    testWidgets('renders 3-Category Cost Classification Architecture with base and extra pills', (tester) async {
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
              body: FinanceTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 3-Category Architecture
      expect(find.text('Cost Classification Architecture'), findsOneWidget);
      expect(find.text('3-Category Audit'), findsOneWidget);
      expect(find.text('Planned Base Scope Cost'), findsOneWidget);
      expect(find.text('Approved Scope Variations'), findsOneWidget);
      expect(find.text('Unforeseen / Site Extra Costs'), findsOneWidget);
      expect(find.text('Total Cumulative Extra Costs Tracked:'), findsOneWidget);

      // Milestone-level breakdown (Base Plan vs Separate Extra Costs)
      expect(find.text('Milestone Budget & Extra Cost Tracking'), findsOneWidget);
      expect(find.text('Included Inside Milestone Base Plan'), findsWidgets);
      expect(find.text('Separate Extra Costs (Owner-Accepted)'), findsWidgets);
    });

    testWidgets('renders Claims Queue, filter chips, and filters on chip tap', (tester) async {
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
              body: FinanceTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Filter chips
      expect(find.widgetWithText(ChoiceChip, 'All'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Paid'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'In Transit'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Pending'), findsOneWidget);

      // Initially shows all 5 eligible claims (and excludes drafts)
      expect(find.text('CLM-001'), findsOneWidget);
      expect(find.text('CLM-002'), findsOneWidget);
      expect(find.text('CLM-003'), findsOneWidget);
      expect(find.text('CLM-004'), findsOneWidget);
      expect(find.text('CLM-005'), findsOneWidget);
      expect(find.text('CLM-DRAFT-006'), findsNothing);

      // Tap 'Pending' filter
      await tester.tap(find.widgetWithText(ChoiceChip, 'Pending'));
      await tester.pumpAndSettle();

      // In pending: only CLM-003 should be visible
      expect(find.text('CLM-003'), findsOneWidget);
      expect(find.text('CLM-001'), findsNothing);
      expect(find.text('CLM-002'), findsNothing);

      // Tap 'In Transit' filter
      await tester.tap(find.widgetWithText(ChoiceChip, 'In Transit'));
      await tester.pumpAndSettle();

      // In transit: only CLM-005 should be visible
      expect(find.text('CLM-005'), findsOneWidget);
      expect(find.text('CLM-003'), findsNothing);

      // Tap 'Paid' filter
      await tester.tap(find.widgetWithText(ChoiceChip, 'Paid'));
      await tester.pumpAndSettle();

      // Paid: CLM-001 and CLM-002 should be visible
      expect(find.text('CLM-001'), findsOneWidget);
      expect(find.text('CLM-002'), findsOneWidget);
      expect(find.text('CLM-003'), findsNothing);
    });

    testWidgets('renders Recent External Remittances payment ledger', (tester) async {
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
              body: FinanceTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Recent External Remittances'), findsOneWidget);
      expect(find.text('TXN-9018241'), findsOneWidget);
      expect(find.text('TXN-9430192'), findsOneWidget);
      expect(find.text('TXN-8842101'), findsOneWidget);
      expect(find.text('Awaiting PM Verification'), findsOneWidget);
    });
  });
}
