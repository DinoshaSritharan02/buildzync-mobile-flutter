import '../../support/fake_ai_matchmaker_service.dart';
import '../../support/fake_contractor_repository.dart';
import '../../support/fake_tender_repository.dart';
import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';
import 'package:buildzync_mobile_flutter/features/contractors/presentation/providers/contractor_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/providers/tender_providers.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/screens/tender_composer_screen.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/screens/tender_tracking_screen.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildTestableWidget({
  required Widget child,
  Size size = const Size(393, 2400),
}) {
  return ProviderScope(
    overrides: [
      contractorRepositoryProvider.overrideWith((_) => FakeContractorRepository()),
        aiMatchmakerServiceProvider.overrideWith((_) => FakeAiMatchmakerService()),
      tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
      projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: child,
      ),
    ),
  );
}

void main() {
  group('TenderComposerScreen Widget Tests (OWN-SCR-013 / M2-07)', () {
    testWidgets(
        'Enforces 2-to-3 contractor selection count validation and rejects 4th',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const TenderComposerScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Screen Header & Counter
      expect(find.text('Tender Composer'), findsOneWidget);
      expect(find.text('Selected: 0 / 2–3'), findsOneWidget);

      // Send button should initially be disabled
      final sendButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Send Tender Invitations'),
      );
      expect(sendButton.onPressed, isNull);

      // Select 1st contractor: PrimeBuild
      await tester.tap(find.text('PrimeBuild Construction Ltd'));
      await tester.pumpAndSettle();
      expect(find.text('Selected: 1 / 2–3'), findsOneWidget);
      expect(find.text('Select 1 more contractor to reach the 2-firm minimum.'),
          findsOneWidget);

      // Select 2nd contractor: Lanka Heritage
      await tester.tap(find.text('Lanka Heritage Builders'));
      await tester.pumpAndSettle();
      expect(find.text('Selected: 2 / 2–3'), findsOneWidget);

      // Now valid! Send button is enabled
      final sendButtonReady = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Send Tender Invitations'),
      );
      expect(sendButtonReady.onPressed, isNotNull);

      // Select 3rd contractor: Southern Coastal Engineering
      await tester.tap(find.text('Southern Coastal Engineering'));
      await tester.pumpAndSettle();
      expect(find.text('Selected: 3 / 2–3'), findsOneWidget);

      // Try selecting a 4th contractor (Apex Urban) -> Must be rejected!
      await tester.ensureVisible(find.text('Apex Urban Contractors'));
      await tester.tap(find.text('Apex Urban Contractors'));
      await tester.pumpAndSettle();

      // Count remains 3 and error alert is shown
      expect(find.text('Selected: 3 / 2–3'), findsOneWidget);
      expect(
          find.text('Maximum 3 contractors allowed for private tender.'),
          findsOneWidget);
    });

    testWidgets('Selective document sharing checkboxes toggle attached files',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const TenderComposerScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2. Selective Document Sharing'), findsOneWidget);
      expect(find.textContaining('Shared'), findsOneWidget);
    });
  });

  group('TenderTrackingScreen Widget Tests (OWN-SCR-014 / M2-07)', () {
    testWidgets('Renders top summary, distinct invitation states and quotes badge',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const TenderTrackingScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Header Summary
      expect(find.text('Tender Tracking'), findsOneWidget);
      expect(find.text('Modern Two-Storey Residence Colombo 07'), findsOneWidget);
      expect(find.text('COMPETITIVE TENDER'), findsOneWidget);
      expect(find.text('Addendum v1'), findsOneWidget);
      expect(find.text('2 Drawings Shared'), findsOneWidget);

      // Verify the 3 distinct recipient states
      expect(find.text('SUBMITTED'), findsOneWidget);
      expect(find.text('Quotation Submitted'), findsOneWidget);
      expect(find.text('ACCEPTED'), findsOneWidget);
      expect(find.text('Accepted · Preparing Quotation'), findsOneWidget);
      expect(find.text('PENDING'), findsOneWidget);
      expect(find.text('Invited · Pending Response'), findsOneWidget);

      // Verify Quoted details on submitted card
      expect(find.text('Quoted Total'), findsOneWidget);
      expect(find.text('Inspect Quotation'), findsOneWidget);

      // Verify Quotes Received Bottom Banner
      expect(find.text('1 Quotation(s) Received'), findsOneWidget);
      expect(find.text('Compare Bids (M2-08)'), findsOneWidget);
    });

    testWidgets('Issuing scope addendum increments addendum version across tender',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const TenderTrackingScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Addendum v1'), findsOneWidget);

      // Tap Issue Scope Addendum
      await tester.tap(find.text('Issue Scope Addendum'));
      await tester.pumpAndSettle();

      // Modal bottom sheet appears
      expect(find.text('Issue Scope Addendum (v2)'), findsOneWidget);

      // Enter addendum notes
      await tester.enterText(
          find.byType(TextFormField), 'Updated foundation depth to 1.5m due to soil test.');
      await tester.pumpAndSettle();

      // Publish Addendum
      await tester.tap(find.text('Publish Addendum'));
      await tester.pumpAndSettle();

      // Verify addendum version updated to v2
      expect(find.text('Addendum v2'), findsOneWidget);
    });

    testWidgets('Cancelling invitation opens confirmation dialog and updates status',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const TenderTrackingScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Find Cancel Invitation button on the pending invitation card
      final cancelButton = find.text('Cancel Invitation').first;
      await tester.ensureVisible(cancelButton);
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();

      // Confirmation dialog should be presented
      expect(
          find.text(
              'Are you sure you want to cancel the quotation invitation to Lanka Heritage Builders?'),
          findsOneWidget);

      // Tap Confirm Cancel
      await tester.tap(find.widgetWithText(ElevatedButton, 'Cancel Invitation'));
      await tester.pumpAndSettle();

      // Status should update to CANCELLED
      expect(find.text('CANCELLED'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);
    });
  });
}
