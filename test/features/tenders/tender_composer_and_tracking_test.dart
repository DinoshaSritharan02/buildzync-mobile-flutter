import '../../support/fake_ai_matchmaker_service.dart';
import '../../support/fake_contractor_repository.dart';
import '../../support/fake_tender_repository.dart';
import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';

import 'package:buildzync_mobile_flutter/features/contractors/presentation/providers/contractor_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/providers/tender_providers.dart';
import 'package:buildzync_mobile_flutter/features/tenders/domain/models/project_tender.dart';
import 'package:buildzync_mobile_flutter/features/tenders/data/repositories/i_tender_repository.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/screens/tender_composer_screen.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/screens/tender_tracking_screen.dart';
import 'package:buildzync_mobile_flutter/l10n/app_localizations.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/buildzync_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildTestableWidget({
  required Widget child,
  Size size = const Size(393, 2400),
  ITenderRepository? tenderRepository,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [
      contractorRepositoryProvider.overrideWith(
        (_) => FakeContractorRepository(),
      ),
      aiMatchmakerServiceProvider.overrideWith(
        (_) => FakeAiMatchmakerService(),
      ),
      tenderRepositoryProvider.overrideWith(
        (_) => tenderRepository ?? FakeTenderRepository(seedInitialData: true),
      ),
      projectDraftRepositoryProvider.overrideWith(
        (_) => FakeProjectDraftRepository(seedInitialData: true),
      ),
      aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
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
            child: const TenderComposerScreen(
              projectId: 'draft_colombo_villa_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify Screen Header & Counter
        expect(find.text('Tender Invitation Composer'), findsOneWidget);
        expect(find.text('0 of 3 Selected'), findsOneWidget);

        await tester.ensureVisible(find.textContaining('All (').first);
        await tester.tap(find.textContaining('All (').first);
        await tester.pumpAndSettle();

        // Send button should initially be disabled
        final sendButton = tester.widget<BuildZyncButton>(
          find.byType(BuildZyncButton),
        );
        expect(sendButton.onPressed, isNull);

        // Select 1st contractor: PrimeBuild
        await tester.tap(find.text('PrimeBuild Construction Ltd'));
        await tester.pumpAndSettle();
        expect(find.text('1 of 3 Selected'), findsOneWidget);
        expect(
          find.text('Select 1 more contractor to reach the 2-firm minimum.'),
          findsOneWidget,
        );

        // Select 2nd contractor: Lanka Heritage
        await tester.tap(find.text('Lanka Heritage Builders'));
        await tester.pumpAndSettle();
        expect(find.text('2 of 3 Selected'), findsOneWidget);

        // Now valid! Send button is enabled
        final sendButtonReady = tester.widget<BuildZyncButton>(
          find.byType(BuildZyncButton),
        );
        expect(sendButtonReady.onPressed, isNotNull);

        // Select 3rd contractor: Southern Coastal Engineering
        await tester.tap(find.text('Southern Coastal Engineering'));
        await tester.pumpAndSettle();
        expect(find.text('3 of 3 Selected'), findsOneWidget);

        // Try selecting a 4th contractor (Apex Urban) -> Must be rejected!
        await tester.ensureVisible(find.text('Apex Urban Contractors'));
        await tester.tap(find.text('Apex Urban Contractors'));
        await tester.pumpAndSettle();

        // Count remains 3 and error alert is shown
        expect(find.text('3 of 3 Selected'), findsOneWidget);
        expect(
          find.text('Maximum 3 contractors allowed for private tender.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('Shows all documents shared with invited contractors', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const TenderComposerScreen(
            projectId: 'draft_colombo_villa_01',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Documents Shared'), findsOneWidget);
    });
  });

  group('TenderTrackingScreen Widget Tests (OWN-SCR-014 / M2-07)', () {
    testWidgets('Shows awarded round as closed and prevents further addenda', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final tender = ProjectTender.fromJson({
        'id': 'tender_awarded',
        'projectId': 'project_awarded',
        'projectTitle': 'Awarded Project',
        'projectDistrict': 'Colombo',
        'status': 'Awarded',
        'roundReference': 'Round 1',
        'createdAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
        'invitations': [
          {
            'id': 'inv_winner',
            'tenderId': 'tender_awarded',
            'projectId': 'project_awarded',
            'contractorName': 'Winning Contractor',
            'status': 'Awarded',
            'quotationId': 'quote_winner',
            'quotedAmountMinorUnits': 1250000,
          },
          {
            'id': 'inv_loser',
            'tenderId': 'tender_awarded',
            'projectId': 'project_awarded',
            'contractorName': 'Other Contractor',
            'status': 'NotSelected',
          },
          {
            'id': 'inv_expired',
            'tenderId': 'tender_awarded',
            'projectId': 'project_awarded',
            'contractorName': 'Expired Contractor',
            'status': 'Expired',
          },
        ],
      });

      await tester.pumpWidget(
        _buildTestableWidget(
          child: const TenderTrackingScreen(projectId: 'project_awarded'),
          tenderRepository: FakeTenderRepository(
            seedInitialData: false,
            initialTenders: [tender],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PROJECT ACTIVE · TENDER AWARDED'), findsOneWidget);
      expect(find.text('AWARDED'), findsOneWidget);
      expect(find.text('NOT SELECTED'), findsOneWidget);
      expect(find.text('EXPIRED'), findsOneWidget);
      expect(
        find.text('Invitation expired · Response deadline passed'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Project activated. This tender is closed'),
        findsOneWidget,
      );
      expect(find.text('Issue Addendum'), findsNothing);
      expect(find.text('Cancel Invitation'), findsNothing);
      expect(find.text('View Quotation'), findsOneWidget);

      final locales = <(Locale, String, String)>[
        (
          const Locale('ta'),
          'திட்டம் செயலில் · டெண்டர் வழங்கப்பட்டது',
          'திட்டம் செயலில் உள்ளது. இந்த டெண்டர் முடிந்தது; தேர்ந்தெடுக்கப்பட்ட ஒப்பந்ததாரர் கீழே காட்டப்பட்டுள்ளார்.',
        ),
        (
          const Locale('si'),
          'ව්‍යාපෘතිය සක්‍රියයි · ටෙන්ඩරය ප්‍රදානය කර ඇත',
          'ව්‍යාපෘතිය සක්‍රිය කර ඇත. මෙම ටෙන්ඩරය අවසන්; තෝරාගත් කොන්ත්‍රාත්කරු පහතින් පෙන්වා ඇත.',
        ),
      ];
      for (final (locale, expectedBadge, expectedNotice) in locales) {
        await tester.pumpWidget(
          _buildTestableWidget(
            locale: locale,
            child: const TenderTrackingScreen(projectId: 'project_awarded'),
            tenderRepository: FakeTenderRepository(
              seedInitialData: false,
              initialTenders: [tender],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(expectedBadge), findsOneWidget);
        expect(find.text(expectedNotice), findsOneWidget);
        expect(find.text('AWARDED'), findsNothing);
      }
    });

    testWidgets(
      'Renders top summary, distinct invitation states and quotes badge',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const TenderTrackingScreen(
              projectId: 'draft_colombo_villa_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify Header Summary
        expect(find.text('Tender Tracking & Responses'), findsOneWidget);
        expect(
          find.text('Modern Two-Storey Residence Colombo 07'),
          findsOneWidget,
        );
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

        // Verify View Quotation button renders on both submitted and accepted cards (#56)
        expect(find.text('Quoted Total'), findsOneWidget);
        expect(find.text('View Quotation'), findsNWidgets(2));

        // Verify Primary Quotes CTA
        expect(
          find.text('View & Compare Submitted Quotations'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Issuing scope addendum increments addendum version across tender',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const TenderTrackingScreen(
              projectId: 'draft_colombo_villa_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Addendum v1'), findsOneWidget);

        // Tap Issue Addendum
        await tester.tap(find.text('Issue Addendum'));
        await tester.pumpAndSettle();

        // Modal bottom sheet appears
        expect(find.text('Issue Scope Addendum (v2)'), findsOneWidget);

        // Enter addendum notes
        await tester.enterText(
          find.byType(TextFormField),
          'Updated foundation depth to 1.5m due to soil test.',
        );
        await tester.pumpAndSettle();

        // Publish Addendum
        await tester.tap(find.text('Publish Addendum'));
        await tester.pumpAndSettle();

        // Verify addendum version updated to v2
        expect(find.text('Addendum v2'), findsOneWidget);
      },
    );

    testWidgets(
      'Cancelling invitation opens confirmation dialog and updates status',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const TenderTrackingScreen(
              projectId: 'draft_colombo_villa_01',
            ),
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
            'Are you sure you want to cancel the quotation invitation to Lanka Heritage Builders?',
          ),
          findsOneWidget,
        );

        // Tap Confirm Cancel
        await tester.tap(
          find.widgetWithText(ElevatedButton, 'Cancel Invitation'),
        );
        await tester.pumpAndSettle();

        // Status should update to CANCELLED
        expect(find.text('CANCELLED'), findsOneWidget);
        expect(find.text('Cancelled'), findsOneWidget);
      },
    );

    testWidgets(
      'ProjectTender.fromJson parses hasAgreement and locks TenderTrackingScreen to Open Agreement Page',
      (tester) async {
        final now = DateTime.now().toIso8601String();
        final tender = ProjectTender.fromJson({
          'id': 'tender_agreement_stage',
          'projectId': 'project_agreement_stage',
          'projectTitle': 'Kandy Hilltop Villa',
          'projectDistrict': 'Kandy',
          'isDirect': false,
          'roundReference': 'Round 1 — Private Tender',
          'status': 'Open',
          'hasAgreement': true,
          'createdAt': now,
          'updatedAt': now,
          'invitations': [
            {
              'id': 'inv_1',
              'tenderId': 'tender_agreement_stage',
              'projectId': 'project_agreement_stage',
              'contractorName': 'Summit Builders',
              'status': 'Awarded',
              'quotationId': 'quote_winner',
              'quotedAmountMinorUnits': 1500000,
            },
            {
              'id': 'inv_2',
              'tenderId': 'tender_agreement_stage',
              'projectId': 'project_agreement_stage',
              'contractorName': 'Backup Builders',
              'status': 'QuoteSubmitted',
              'quotationId': 'quote_loser',
              'quotedAmountMinorUnits': 1600000,
            },
          ],
        });

        expect(tender.hasAgreement, isTrue);

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const TenderTrackingScreen(
              projectId: 'project_agreement_stage',
            ),
            tenderRepository: FakeTenderRepository(
              seedInitialData: false,
              initialTenders: [tender],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Open Agreement Page'), findsOneWidget);
        expect(
          find.text('View & Compare Submitted Quotations'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Expired unquoted or lapsed-award tenders are automatically removed everywhere',
      (tester) async {
        final now = DateTime.now().toUtc();
        final expiredUnquoted = ProjectTender.fromJson({
          'id': 'tender_expired_unquoted',
          'projectId': 'project_expired_unquoted',
          'projectTitle': 'Expired Direct Request',
          'projectDistrict': 'Colombo',
          'isDirect': true,
          'status': 'INVITATIONS_SENT',
          'roundReference': 'Round 1 — Direct Request',
          'submissionDeadlineAt':
              now.subtract(const Duration(hours: 2)).toIso8601String(),
          'awardClosesAt':
              now.add(const Duration(days: 5)).toIso8601String(),
          'createdAt': now.subtract(const Duration(days: 8)).toIso8601String(),
          'updatedAt': now.subtract(const Duration(days: 8)).toIso8601String(),
          'invitations': [
            {
              'id': 'inv_exp_1',
              'tenderId': 'tender_expired_unquoted',
              'projectId': 'project_expired_unquoted',
              'contractorName': 'Apex Builders',
              'status': 'Invited',
            },
          ],
        });

        final lapsedAward = ProjectTender.fromJson({
          'id': 'tender_lapsed_award',
          'projectId': 'project_lapsed_award',
          'projectTitle': 'Lapsed Award Tender',
          'projectDistrict': 'Galle',
          'status': 'INVITATIONS_SENT',
          'roundReference': 'Round 1 — Private Tender',
          'submissionDeadlineAt':
              now.subtract(const Duration(days: 12)).toIso8601String(),
          'awardClosesAt':
              now.subtract(const Duration(minutes: 30)).toIso8601String(),
          'createdAt': now.subtract(const Duration(days: 20)).toIso8601String(),
          'updatedAt': now.subtract(const Duration(days: 12)).toIso8601String(),
          'invitations': [
            {
              'id': 'inv_lapsed_1',
              'tenderId': 'tender_lapsed_award',
              'projectId': 'project_lapsed_award',
              'contractorName': 'Southern Builders',
              'status': 'QuoteSubmitted',
              'quotationId': 'qte_lapsed',
              'quotedAmountMinorUnits': 2500000,
            },
          ],
        });

        final awardedOld = ProjectTender.fromJson({
          'id': 'tender_awarded_keep',
          'projectId': 'project_awarded_keep',
          'projectTitle': 'Awarded Build',
          'projectDistrict': 'Kandy',
          'status': 'Awarded',
          'hasAgreement': true,
          'roundReference': 'Round 1',
          'submissionDeadlineAt':
              now.subtract(const Duration(days: 30)).toIso8601String(),
          'awardClosesAt':
              now.subtract(const Duration(days: 15)).toIso8601String(),
          'createdAt': now.subtract(const Duration(days: 40)).toIso8601String(),
          'updatedAt': now.subtract(const Duration(days: 15)).toIso8601String(),
          'invitations': [
            {
              'id': 'inv_awarded_keep',
              'tenderId': 'tender_awarded_keep',
              'projectId': 'project_awarded_keep',
              'contractorName': 'Peak Builders',
              'status': 'Awarded',
              'quotationId': 'qte_awarded',
              'quotedAmountMinorUnits': 3000000,
            },
          ],
        });

        expect(expiredUnquoted.isExpired, isTrue);
        expect(lapsedAward.isExpired, isTrue);
        expect(awardedOld.isExpired, isFalse);

        final repo = FakeTenderRepository(
          seedInitialData: false,
          initialTenders: [expiredUnquoted, lapsedAward, awardedOld],
        );

        final container = ProviderContainer(
          overrides: [tenderRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(container.dispose);

        final list = await container.read(ownerTendersListProvider.future);
        expect(list.map((t) => t.id), equals(['tender_awarded_keep']));

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const TenderTrackingScreen(
              projectId: 'project_expired_unquoted',
            ),
            tenderRepository: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('No active tender found for this project.'),
          findsOneWidget,
        );
      },
    );
  });
}
