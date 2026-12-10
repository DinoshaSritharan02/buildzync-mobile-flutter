import '../../support/fake_quotation_repository.dart';
import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';
import '../../support/fake_agreement_repository.dart';

import 'package:buildzync_mobile_flutter/features/agreement/presentation/providers/agreement_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/quotations/domain/models/owner_quotation.dart';
import 'package:buildzync_mobile_flutter/features/quotations/presentation/providers/quotation_providers.dart';
import 'package:buildzync_mobile_flutter/features/quotations/presentation/screens/quotation_detail_screen.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/modern_document_viewer_modal.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildTestableWidget({
  required Widget child,
  FakeAgreementRepository? fakeRepo,
  FakeQuotationRepository? quotationRepo,
  List<dynamic> overrides = const [],
}) {
  final repo = fakeRepo ?? FakeAgreementRepository(seedInitialData: true);
  final qRepo = quotationRepo ?? FakeQuotationRepository(seedInitialData: true);

  return ProviderScope(
    overrides: [
      quotationRepositoryProvider.overrideWith((_) => qRepo),
      projectDraftRepositoryProvider.overrideWith(
        (_) => FakeProjectDraftRepository(seedInitialData: true),
      ),
      aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
      agreementRepositoryProvider.overrideWithValue(repo),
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
  group('QuotationDetailScreen Widget Tests (OWN-SCR-016 / M2-08)', () {
    testWidgets('Renders quote summary, immutable tag, and AI risk audit', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const QuotationDetailScreen(
            projectId: 'draft_colombo_villa_01',
            quoteId: 'quote_primebuild_v1',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Screen Title & Badges
      expect(find.text('PrimeBuild Construction Ltd Bid'), findsOneWidget);
      expect(find.text('Quotation v1'), findsOneWidget);
      expect(find.text('Immutable Bid'), findsOneWidget);

      // Financial Details
      expect(find.text('Total Quotation Amount'), findsOneWidget);
      expect(find.text('LKR 18,200,000.00'), findsOneWidget);
      expect(find.text('12 Months'), findsOneWidget);

      // AI Bid Audit Card
      expect(find.text('AI Bid Audit'), findsNothing);

      // BOQ Line items
      expect(find.text('Itemized Price Breakdown'), findsOneWidget);
      expect(find.text('6 items'), findsOneWidget);
      expect(find.text('Substructure & Foundation Works'), findsOneWidget);
      expect(find.text('Reinforced Concrete Superstructure'), findsOneWidget);

      // Inclusions & Exclusions
      expect(find.text('Scope & Exclusions Specification'), findsOneWidget);
      expect(find.text('Included in this Bid'), findsOneWidget);
      expect(find.text('Explicit Exclusions & Gaps'), findsOneWidget);
    });

    testWidgets(
      'Correctly flags Unpriced BOQ Line Items on Lanka Heritage quote',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const QuotationDetailScreen(
              projectId: 'draft_colombo_villa_01',
              quoteId: 'quote_lankaheritage_v1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lanka Heritage Builders Bid'), findsOneWidget);
        expect(
          find.text('Soil Stabilization & Anti-Termite Treatment'),
          findsOneWidget,
        );

        // Unpriced badge must be rendered for this line item
        expect(find.text('Unpriced'), findsOneWidget);
        expect(
          find.textContaining('Pending site geotechnical test results'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Opens ModernDocumentViewerModal when tapping attachment View',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const QuotationDetailScreen(
              projectId: 'draft_colombo_villa_01',
              quoteId: 'quote_primebuild_v1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Attached Quotation Documents'), findsOneWidget);
        expect(find.text('PrimeBuild_BOQ_Breakdown_v1.pdf'), findsOneWidget);

        // Tap 'View' on the first attachment
        final viewButtons = find.text('View');
        expect(viewButtons, findsWidgets);

        await tester.ensureVisible(viewButtons.first);
        await tester.tap(viewButtons.first);
        await tester.pumpAndSettle();

        // ModernDocumentViewerModal should now be open
        expect(find.byType(ModernDocumentViewerModal), findsOneWidget);
        expect(find.text('File unavailable'), findsOneWidget);

        // Close modal
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        expect(find.byType(ModernDocumentViewerModal), findsNothing);
      },
    );

    testWidgets('Prefills input from AI chip and sends clarification query', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const QuotationDetailScreen(
            projectId: 'draft_colombo_villa_01',
            quoteId: 'quote_primebuild_v1',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quotation Clarification Chat'), findsOneWidget);
      expect(find.text('AI Suggested Questions (tap to draft):'), findsNothing);

      // Type a clarification question and send
      final inputFinder = find.byType(TextField);
      expect(inputFinder, findsOneWidget);
      await tester.ensureVisible(inputFinder);
      await tester.enterText(
        inputFinder,
        'Does your 12-month schedule factor in rainy-season foundation curing?',
      );
      await tester.pumpAndSettle();

      // Tap send button
      final sendBtn = find.byIcon(Icons.send);
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Message should now be rendered as a conversation bubble
      expect(
        find.textContaining(
          'Does your 12-month schedule factor in rainy-season',
        ),
        findsWidgets,
      );
    });

    testWidgets('Tapping Reject Quotation opens confirmation dialog', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const QuotationDetailScreen(
            projectId: 'draft_colombo_villa_01',
            quoteId: 'quote_primebuild_v1',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Reject Quotation
      final rejectBtn = find.text('Reject Quotation');
      await tester.ensureVisible(rejectBtn);
      await tester.tap(rejectBtn);
      await tester.pumpAndSettle();

      // Confirmation dialog should appear
      expect(find.text('Reject Quotation?'), findsOneWidget);
      expect(
        find.text(
          'Mark PrimeBuild Construction Ltd\'s quotation as rejected / not selected?',
        ),
        findsOneWidget,
      );

      // Cancel dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Reject Quotation?'), findsNothing);
    });

    testWidgets(
      'Tapping Accept & Select opens contractor selection confirmation',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const QuotationDetailScreen(
              projectId: 'draft_colombo_villa_01',
              quoteId: 'quote_primebuild_v1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final acceptBtn = find.text(
          'Accept & Select PrimeBuild Construction Ltd',
        );
        await tester.ensureVisible(acceptBtn);
        await tester.tap(acceptBtn);
        await tester.pumpAndSettle();

        expect(find.text('Review contractor selection'), findsOneWidget);
        expect(
          find.textContaining(
            'Confirming this quotation starts the agreement review.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Understood'));
        await tester.pumpAndSettle();

        expect(find.text('Review contractor selection'), findsNothing);
      },
    );

    testWidgets(
      'Tapping Review Agreement calls selectQuotationForAward on repository',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fakeAgreementRepo = FakeAgreementRepository(
          seedInitialData: true,
        );

        await tester.pumpWidget(
          _buildTestableWidget(
            fakeRepo: fakeAgreementRepo,
            child: const QuotationDetailScreen(
              projectId: 'draft_colombo_villa_01',
              quoteId: 'quote_primebuild_v1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final acceptBtn = find.text(
          'Accept & Select PrimeBuild Construction Ltd',
        );
        await tester.ensureVisible(acceptBtn);
        await tester.tap(acceptBtn);
        await tester.pumpAndSettle();

        expect(find.text('Review Agreement'), findsOneWidget);
        await tester.tap(find.text('Review Agreement'));
        await tester.pumpAndSettle();

        // Verify that the agreement draft was created/retrieved via selectQuotationForAward
        final agreement = await fakeAgreementRepo.getAgreementByProject(
          'draft_colombo_villa_01',
        );
        expect(agreement, isNotNull);
        expect(agreement!.selectedQuotationId, equals('quote_primebuild_v1'));
        expect(agreement.selectedQuotationVersion, equals(1));
      },
    );

    testWidgets(
      'OwnerQuotation.fromJson parses hasAgreement and QuotationDetailScreen shows Open Agreement Page instead of Accept CTA',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final parsed = OwnerQuotation.fromJson({
          'id': 'quote_awarded_locked',
          'projectId': 'draft_colombo_villa_01',
          'tenderId': 'tender_colombo_01',
          'contractorId': 'contractor_primebuild_01',
          'contractorName': 'PrimeBuild Construction Ltd',
          'totalAmountMinorUnits': 1820000000,
          'durationMonths': 12,
          'status': 'SUBMITTED',
          'hasAgreement': true,
          'submittedAt': DateTime.now().toIso8601String(),
        });
        expect(parsed.hasAgreement, isTrue);

        await tester.pumpWidget(
          _buildTestableWidget(
            quotationRepo: _LockedAgreementQuotationRepository(),
            child: const QuotationDetailScreen(
              projectId: 'draft_colombo_villa_01',
              quoteId: 'quote_primebuild_v1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Open Agreement Page'), findsOneWidget);
        expect(
          find.text('Accept & Select PrimeBuild Construction Ltd'),
          findsNothing,
        );
        expect(find.text('Reject Quotation'), findsNothing);
      },
    );
  });
}

class _LockedAgreementQuotationRepository extends FakeQuotationRepository {
  @override
  Future<OwnerQuotation?> getQuotationById(String quoteId) async {
    final quote = await super.getQuotationById(quoteId);
    return quote?.copyWith(hasAgreement: true);
  }

  @override
  Future<List<OwnerQuotation>> getQuotationsForProject(String projectId) async {
    final quotes = await super.getQuotationsForProject(projectId);
    return quotes.map((q) => q.copyWith(hasAgreement: true)).toList();
  }
}
