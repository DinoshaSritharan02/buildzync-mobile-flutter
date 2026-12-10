import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import '../../support/mock_workspace_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/milestone_claim_detail_screen.dart';

void main() {
  group('MilestoneClaimDetailScreen (OWN-SCR-024 / M6-11) Widget Tests', () {
    const testProjectId = 'proj-colombo-residence-01';

    testWidgets('renders submitted claim summary, amount, 3-category breakdown, and decision CTAs', (tester) async {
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
            home: MilestoneClaimDetailScreen(
              projectId: testProjectId,
              claimId: 'claim-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Title & Summary
      expect(find.text('Milestone Claim & Payment'), findsOneWidget);
      expect(find.text('CLM-003'), findsOneWidget);
      expect(find.text('First Floor Columns & Slab Casting'), findsOneWidget);
      expect(find.text('SUBMITTED'), findsOneWidget);
      expect(find.text('LKR 4,800,000.00'), findsOneWidget);

      // 3-Category Breakdown
      expect(find.text('Cost Classification Breakdown'), findsOneWidget);
      expect(find.text('1. Planned Base Scope Cost'), findsOneWidget);
      expect(find.text('LKR 4,000,000.00'), findsOneWidget);
      expect(find.text('2. Scope Variation Extra'), findsOneWidget);
      expect(find.text('+ LKR 500,000.00'), findsOneWidget);
      expect(find.text('3. Unforeseen / Site Contingency'), findsOneWidget);
      expect(find.text('+ LKR 300,000.00'), findsOneWidget);
      expect(find.text('Tracked Justification & Site Event Reason:'), findsOneWidget);

      // CTAs
      expect(find.text('Approve Milestone Claim'), findsOneWidget);
      expect(find.text('Reject Claim / Request Clarification'), findsOneWidget);
    });

    testWidgets('reject button opens dialog and enforces mandatory rejection reason', (tester) async {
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
            home: MilestoneClaimDetailScreen(
              projectId: testProjectId,
              claimId: 'claim-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Reject button
      await tester.tap(find.text('Reject Claim / Request Clarification'));
      await tester.pumpAndSettle();

      expect(find.text('Reject Claim / Clarification'), findsOneWidget);
      expect(find.text('Submit Rejection'), findsOneWidget);

      // Attempt to submit empty reason -> blocks and shows validation error
      await tester.tap(find.text('Submit Rejection'));
      await tester.pumpAndSettle();

      expect(find.text('Rejection reason is mandatory'), findsOneWidget);

      // Fill in valid reason
      await tester.enterText(
        find.widgetWithText(TextField, 'Rejection / Clarification Reason *'),
        'Rebar tie spacing failed structural verification.',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Submit Rejection'));
      await tester.pumpAndSettle();

      // Dialog closed and SnackBar shown
      expect(find.text('Reject Claim / Clarification'), findsNothing);
      expect(find.text('Claim returned with feedback.'), findsOneWidget);
    });

    testWidgets('approve button opens confirmation dialog and confirms approval', (tester) async {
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
            home: MilestoneClaimDetailScreen(
              projectId: testProjectId,
              claimId: 'claim-03',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Approve button
      await tester.tap(find.text('Approve Milestone Claim'));
      await tester.pumpAndSettle();

      expect(find.text('Approve Milestone Claim?'), findsOneWidget);
      expect(find.text('Confirm Approval'), findsOneWidget);

      await tester.tap(find.text('Confirm Approval'));
      await tester.pumpAndSettle();

      expect(find.text('Approve Milestone Claim?'), findsNothing);
      expect(find.text('Milestone claim approved successfully.'), findsOneWidget);
    });

    testWidgets('approved claim displays Record External Payment Sent button and opens F13 modal', (tester) async {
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
            home: MilestoneClaimDetailScreen(
              projectId: testProjectId,
              claimId: 'claim-04', // Seeded as approved
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('APPROVED'), findsOneWidget);
      expect(find.text('Record External Payment Sent'), findsOneWidget);

      // Open payment modal
      await tester.tap(find.text('Record External Payment Sent'));
      await tester.pumpAndSettle();

      // Modal content
      expect(find.text('Record bank transfer or slip reference for funds moved outside BuildZync.'), findsOneWidget);
      expect(find.textContaining('Notice: This action records an external bank transfer'), findsOneWidget);
      expect(find.text('Upload Payment Receipt (Photo or PDF)'), findsOneWidget);
      expect(find.text('Receipt Photo'), findsOneWidget);
      expect(find.text('PDF Document'), findsOneWidget);
      expect(find.text('Confirm Payment Sent Record'), findsOneWidget);
      expect(find.text('Attach Bank Transfer Slip (PDF/Photo)'), findsNothing);

      // Submitting without reference or receipt shows validation message
      await tester.tap(find.text('Confirm Payment Sent Record'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please enter a Bank Reference Number or upload a receipt photo/PDF.'),
        findsOneWidget,
      );

      // Enter realistic bank transfer reference & confirm
      await tester.enterText(
        find.widgetWithText(TextField, 'Bank Reference / Slip # (or attach receipt below)'),
        'CEFT-88412',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm Payment Sent Record'));
      await tester.pumpAndSettle();

      expect(find.textContaining('External payment recorded'), findsOneWidget);
    });

    testWidgets('renders Reconciliation Status Card and Awaiting Verification banner for paidSent claim', (tester) async {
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
            home: MilestoneClaimDetailScreen(
              projectId: testProjectId,
              claimId: 'claim-05', // Seeded as paidSent with pay-03
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('PAYMENT SENT'), findsOneWidget);
      expect(find.text('Reconciliation Status'), findsOneWidget);
      expect(find.text('Awaiting Acknowledgement'), findsOneWidget);
      expect(find.text('Awaiting Contractor Receipt Confirmation'), findsOneWidget);
      expect(find.textContaining('The Contractor Portal will reconcile the ledger automatically'), findsOneWidget);
    });
  });
}
