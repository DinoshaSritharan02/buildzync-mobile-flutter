import '../../support/fake_quotation_repository.dart';
import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';
import '../../support/fake_agreement_repository.dart';
import 'package:buildzync_mobile_flutter/features/agreement/presentation/providers/agreement_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/quotations/domain/models/owner_quotation.dart';
import 'package:buildzync_mobile_flutter/features/quotations/presentation/providers/quotation_providers.dart';
import 'package:buildzync_mobile_flutter/features/quotations/presentation/screens/quotation_inbox_screen.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildTestableWidget({
  required Widget child,
  FakeAgreementRepository? fakeRepo,
  List<dynamic> overrides = const [],
}) {
  final repo = fakeRepo ?? FakeAgreementRepository(seedInitialData: true);

  return ProviderScope(
    overrides: [
      quotationRepositoryProvider.overrideWith((_) => FakeQuotationRepository(seedInitialData: true)),
      projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),      agreementRepositoryProvider.overrideWithValue(repo),
      ...overrides.cast(),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: MediaQuery(
        data: const MediaQueryData(size: Size(393, 2400)),
        child: child,
      ),
    ),
  );
}

void main() {
  group('QuotationInboxScreen Widget Tests (OWN-SCR-015 / M2-08)', () {
    testWidgets(
        'Renders header, received bids count, and unpriced BOQ warning banner',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const QuotationInboxScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Screen Header & received bids counter
      expect(find.text('Quotation Inbox & Comparison'), findsOneWidget);
      expect(find.text('Submitted Quotations'), findsOneWidget);
      expect(find.text('3 Contractor Bids Received'), findsOneWidget);

      // Unpriced BOQ warning banner
      expect(find.byIcon(Icons.warning_amber_rounded), findsWidgets);
      expect(
        find.textContaining('Notice: Unpriced scope detected for Lanka Heritage Builders'),
        findsOneWidget,
      );
      expect(
        find.textContaining('An unpriced item is not LKR 0'),
        findsOneWidget,
      );

      // Card View contains all 3 contractors
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('Lanka Heritage Builders'), findsOneWidget);
      expect(find.text('Apex Urban Contractors'), findsOneWidget);

      // Version tags
      expect(find.text('Quote v1'), findsWidgets);

      // Unpriced pill on Lanka Heritage card
      expect(find.text('1 Unpriced Scope'), findsOneWidget);
    });

    testWidgets('Toggles between Card View and Side-by-Side Comparison Matrix',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const QuotationInboxScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Initially in Card View
      expect(find.text('Compare 3 Bids'), findsOneWidget);
      expect(find.text('Side-by-Side Comparison Matrix'), findsNothing);

      // Tap toggle to enter comparison mode
      await tester.tap(find.text('Compare 3 Bids'));
      await tester.pumpAndSettle();

      // Should now show Comparison Matrix and toggle to 'Card View'
      expect(find.text('Card View'), findsOneWidget);
      expect(find.text('Side-by-Side Comparison Matrix'), findsOneWidget);
      expect(find.text('Evaluation Metric'), findsOneWidget);
      expect(find.text('Total Bid (LKR)'), findsOneWidget);
      expect(find.text('Execution Duration'), findsOneWidget);
      expect(find.text('BOQ Completeness'), findsOneWidget);
      expect(find.text('Lowest'), findsOneWidget); // Apex lowest badge

      // Tap toggle to return to Card View
      await tester.tap(find.text('Card View'));
      await tester.pumpAndSettle();

      expect(find.text('Compare 3 Bids'), findsOneWidget);
      expect(find.text('Side-by-Side Comparison Matrix'), findsNothing);
    });

    testWidgets('Displays Empty Bids state when no contractor has submitted quotes',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const QuotationInboxScreen(projectId: 'draft_empty_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 Contractor Bids Received'), findsOneWidget);
      expect(
        find.text('No Contractor Quotations Received Yet'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Contractors invited to your tender are preparing their itemized BOQ breakdowns'),
        findsOneWidget,
      );
    });

    testWidgets('Displays Compare Error UI and supports retry action',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          overrides: [
            quotationInboxProvider('draft_error_01').overrideWith(
              () => _ErrorQuotationInboxNotifier('draft_error_01'),
            ),
          ],
          child: const QuotationInboxScreen(projectId: 'draft_error_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Failed to Load Quotations'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('Tapping Select Bid opens contractor selection confirmation',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const QuotationInboxScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Tap "Select Bid" on the first card
      final selectBidButtons = find.widgetWithText(ElevatedButton, 'Select Bid');
      expect(selectBidButtons, findsWidgets);

      await tester.ensureVisible(selectBidButtons.first);
      await tester.tap(selectBidButtons.first);
      await tester.pumpAndSettle();

      // Verify contractor selection confirmation appears
      expect(find.text('Review contractor selection'), findsOneWidget);
      expect(
        find.textContaining('Selecting a quotation starts the agreement review.'),
        findsOneWidget,
      );

      // Dismiss dialog
      await tester.tap(find.text('Understood'));
      await tester.pumpAndSettle();

      expect(find.text('Review contractor selection'), findsNothing);
    });

    testWidgets('Tapping Review Agreement in M3 Boundary dialog executes selectQuotationForAward',
        (tester) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeAgreementRepo = FakeAgreementRepository(seedInitialData: true);

      await tester.pumpWidget(
        _buildTestableWidget(
          fakeRepo: fakeAgreementRepo,
          child: const QuotationInboxScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      final selectBidButtons = find.widgetWithText(ElevatedButton, 'Select Bid');
      await tester.ensureVisible(selectBidButtons.first);
      await tester.tap(selectBidButtons.first);
      await tester.pumpAndSettle();

      expect(find.text('Review Agreement'), findsOneWidget);
      await tester.tap(find.text('Review Agreement'));
      await tester.pumpAndSettle();

      // Verify quotation award was acknowledged in repository
      final agreement = await fakeAgreementRepo.getAgreementByProject('draft_colombo_villa_01');
      expect(agreement, isNotNull);
      expect(agreement!.selectedQuotationId, equals('quote_primebuild_v1'));
      expect(agreement.selectedQuotationVersion, equals(1));
    });
  });
}

class _ErrorQuotationInboxNotifier extends QuotationInboxNotifier {
  _ErrorQuotationInboxNotifier(super.projectId);

  @override
  AsyncValue<List<OwnerQuotation>> build() {
    return AsyncValue.error(
      Exception('Connection timed out to quotation service'),
      StackTrace.empty,
    );
  }
}
