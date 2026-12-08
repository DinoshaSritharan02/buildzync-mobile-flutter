import '../../support/fake_agreement_repository.dart';

import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_draft.dart';
import 'package:buildzync_mobile_flutter/features/agreement/domain/models/agreement_party_confirmation.dart';
import 'package:buildzync_mobile_flutter/features/agreement/presentation/providers/agreement_providers.dart';
import 'package:buildzync_mobile_flutter/features/agreement/presentation/screens/agreement_review_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestOwnerAuthNotifier extends AuthNotifier {
  final AuthState? _initialState;
  _TestOwnerAuthNotifier([this._initialState]);

  @override
  AuthState build() =>
      _initialState ??
      AuthAuthenticated(
        UserSession(
          userId: 'usr_owner_001',
          email: 'kamal@buildzync.com',
          fullName: 'Kamal Perera',
          accessToken: 'mock_token',
          expiresAt: DateTime(2030, 1, 1),
          userCategory: 'OWNER',
        ),
      );
}

class _TestUnauthenticatedNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthUnauthenticated();
}

Widget _buildTestableWidget({
  required Widget child,
  FakeAgreementRepository? fakeRepo,
  AuthNotifier Function()? authNotifier,
  List<dynamic> overrides = const [],
}) {
  final repo = fakeRepo ?? FakeAgreementRepository(seedInitialData: true);

  return ProviderScope(
    overrides: [
      agreementRepositoryProvider.overrideWithValue(repo),
      authNotifierProvider.overrideWith(
        authNotifier ?? _TestOwnerAuthNotifier.new,
      ),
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
  group('AgreementReviewScreen (OWN-SCR-017 / M3-05) Widget Tests', () {
    testWidgets(
      'Step 1: Renders contractor scope, agreed value, and advances to Step 2',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const AgreementReviewScreen(
              projectId: 'draft_colombo_villa_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Screen Title & Stepper Header
        expect(find.text('Selection & Agreement'), findsOneWidget);
        expect(find.text('Select'), findsOneWidget);
        expect(find.text('Docs'), findsOneWidget);
        expect(find.text('Contract'), findsOneWidget);
        expect(find.text('Activate'), findsOneWidget);

        // Contractor & Scope Details
        expect(find.text('Preferred Contractor Bid'), findsOneWidget);
        expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
        expect(find.textContaining('CIDA C1'), findsOneWidget);
        expect(find.text('LKR 18,200,000.00'), findsOneWidget);
        expect(find.text('12 Months'), findsOneWidget);

        // Agreement and payment evidence note
        expect(
          find.textContaining(
            'BuildZync keeps the agreement and milestone confirmation history together.',
          ),
          findsOneWidget,
        );

        // Advance to Step 2
        final proceedBtn = find.text('Proceed to Contractor Documents Check');
        expect(proceedBtn, findsOneWidget);
        await tester.tap(proceedBtn);
        await tester.pumpAndSettle();

        // Step 2 Verification
        expect(find.text('Contractor Compliance Records'), findsOneWidget);
        expect(find.text('Step 2 of 4'), findsOneWidget);
        expect(
          find.text('Contractor All-Risk Insurance & CIDA M3'),
          findsOneWidget,
        );
        expect(
          find.text('Business Registration & Tax Clearance'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Step 3: Renders formal agreement document and hides deferred AI Explainer card',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestableWidget(
            child: const AgreementReviewScreen(
              projectId: 'draft_colombo_villa_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Jump directly to Step 3 via stepper tap
        await tester.tap(find.text('Contract'));
        await tester.pumpAndSettle();

        expect(find.text('Attach Formal Agreement'), findsOneWidget);
        expect(find.text('Step 3 of 4'), findsOneWidget);
        expect(
          find.text('Modern-Luxury-Villa-Building-Agreement-v1.pdf'),
          findsOneWidget,
        );
        expect(find.text('Preview Agreement'), findsOneWidget);
        expect(find.text('Download PDF'), findsOneWidget);

        // AI 06 Explainer Card moved to future implementation (hidden from screen UI)
        expect(find.text('Agreement explanation'), findsNothing);
        expect(find.text('Send for Mutual Confirmation'), findsOneWidget);
      },
    );

    testWidgets(
      'Step 4: Dual confirmation flow, explicit confirmation dialog, and awaiting contractor banner',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeAgreementRepository(seedInitialData: true);

        await tester.pumpWidget(
          _buildTestableWidget(
            fakeRepo: repo,
            child: const AgreementReviewScreen(
              projectId: 'draft_colombo_villa_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Jump to Step 4
        await tester.tap(find.text('Activate'));
        await tester.pumpAndSettle();

        // Agreement header & status (human-readable title, never raw agr_ ID)
        expect(find.text('Modern Luxury Villa Colombo 07'), findsOneWidget);
        expect(find.textContaining('agr_'), findsNothing);
        expect(find.text('Active Revision: v1'), findsOneWidget);
        expect(find.text('Awaiting Confirmation'), findsOneWidget);

        // Status Tiles
        expect(find.text('You (Owner)'), findsOneWidget);
        expect(find.text('Pending'), findsWidgets);

        // Confirm button
        final confirmBtn = find.text('Confirm Agreement as Owner');
        expect(confirmBtn, findsOneWidget);

        // Tap confirm -> Explicit dialog pops up
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        expect(find.text('Confirm Construction Agreement'), findsOneWidget);
        expect(
          find.textContaining(
            'You are confirming the Modern Luxury Villa Colombo 07 Agreement (Revision v1)',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('Payments are made outside BuildZync.'),
          findsOneWidget,
        );

        // Confirm inside dialog
        final dialogConfirmBtn = find.widgetWithText(
          ElevatedButton,
          'Confirm Agreement',
        );
        expect(dialogConfirmBtn, findsOneWidget);
        await tester.tap(dialogConfirmBtn);
        await tester.pumpAndSettle();

        // Verify Owner status updated to Confirmed
        expect(find.text('Confirmed'), findsOneWidget);

        // Verify Awaiting Contractor Counter-Signature banner appears
        expect(
          find.text('Awaiting Contractor Counter-Signature'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Your digital acceptance is locked for this revision',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'M3-05 RE-CONFIRM REQUIRED: Revision increment invalidates Owner confirmation and requires re-confirm',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeAgreementRepository(seedInitialData: true);

        // Step 1: Owner confirms revision 1
        await repo.confirmAgreementAsOwner(
          agreementId: 'agr_colombo_villa_01',
          expectedRevision: 1,
        );

        // Step 2: Agreement gets amended/revised to revision 2
        await repo.simulateAgreementRevision(
          agreementId: 'agr_colombo_villa_01',
          amendmentReason:
              'Foundation modification requested by structural engineer',
        );

        await tester.pumpWidget(
          _buildTestableWidget(
            fakeRepo: repo,
            child: const AgreementReviewScreen(
              projectId: 'draft_colombo_villa_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Navigate to Step 4
        await tester.tap(find.text('Activate'));
        await tester.pumpAndSettle();

        // Verify revision is now v2
        expect(find.text('Active Revision: v2'), findsOneWidget);

        // CRITICAL M3-05 TEST: Stale warning badge on Owner tile
        expect(find.text('Stale v1'), findsOneWidget);

        // CRITICAL M3-05 TEST: Re-confirmation warning banner is displayed
        expect(
          find.text('Re-Confirmation Required on Revised Agreement'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'The agreement was amended to Revision v2. Your previous confirmation was locked for v1',
          ),
          findsOneWidget,
        );

        // CRITICAL M3-05 TEST: Re-confirm button is present
        final reConfirmBtn = find.text('Re-Confirm Revised Agreement as Owner');
        expect(reConfirmBtn, findsOneWidget);

        // Tap re-confirm
        await tester.tap(reConfirmBtn);
        await tester.pumpAndSettle();

        // Dialog now targets Revision v2
        expect(find.text('Confirm Construction Agreement'), findsOneWidget);
        expect(find.text('v2'), findsWidgets);

        final dialogConfirmBtn = find.widgetWithText(
          ElevatedButton,
          'Confirm Agreement',
        );
        await tester.tap(dialogConfirmBtn);
        await tester.pumpAndSettle();

        // Stale warning is gone, Owner is now confirmed for v2
        expect(find.text('Stale v1'), findsNothing);
        expect(find.text('Confirmed'), findsOneWidget);
        expect(
          find.text('Awaiting Contractor Counter-Signature'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Dual confirmation requires authoritative activation and Owner authorization before workspace opens',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeAgreementRepository(seedInitialData: true);

        // Both parties confirm revision 1
        await repo.confirmAgreementAsOwner(
          agreementId: 'agr_colombo_villa_01',
          expectedRevision: 1,
        );
        await repo.simulateContractorConfirmation(
          agreementId: 'agr_colombo_villa_01',
          revision: 1,
        );

        await tester.pumpWidget(
          _buildTestableWidget(
            fakeRepo: repo,
            child: const AgreementReviewScreen(
              projectId: 'draft_colombo_villa_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Navigate to Step 4
        await tester.tap(find.text('Activate'));
        await tester.pumpAndSettle();

        // State is dual-confirmed but NOT yet authoritatively active
        expect(find.text('Dual Confirmed'), findsOneWidget);
        expect(
          find.text('Confirmed'),
          findsNWidgets(2),
        ); // Both Owner & Contractor

        // Banner indicates both parties confirmed the same revision; workspace activation is still authoritative.
        expect(
          find.textContaining('Both parties confirmed Revision v1.'),
          findsOneWidget,
        );

        // CRITICAL M3-05 SECURITY INVARIANT:
        // Dev6 workspace button is NOT unlocked merely because confirmation booleans are true
        expect(find.text('Open Active Project Workspace'), findsNothing);

        // Authorize & Activate Project Workspace button is available
        final activateBtn = find.text('Authorize & Activate Project Workspace');
        expect(activateBtn, findsOneWidget);

        // Tap activation button to authoritatively activate the project
        await tester.tap(activateBtn);
        await tester.pumpAndSettle();

        // Now authoritative status transitions to Active
        expect(find.text('Active'), findsOneWidget);
        expect(
          find.textContaining(
            'Both parties confirmed identical agreement version. The active project workspace is open.',
          ),
          findsOneWidget,
        );

        // Open Active Project Workspace button appears for authorized Owner
        expect(find.text('Open Active Project Workspace'), findsOneWidget);
      },
    );

    testWidgets(
      'Authoritative ACTIVE status without Owner authorization locks workspace access',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeAgreementRepository(seedInitialData: true);

        // Establish dual confirmation and authoritative active status
        await repo.confirmAgreementAsOwner(
          agreementId: 'agr_colombo_villa_01',
          expectedRevision: 1,
        );
        await repo.simulateContractorConfirmation(
          agreementId: 'agr_colombo_villa_01',
          revision: 1,
        );
        await repo.activateAgreementAuthoritatively(
          agreementId: 'agr_colombo_villa_01',
        );

        // Mount screen with unauthenticated user (not authorized Owner)
        await tester.pumpWidget(
          _buildTestableWidget(
            fakeRepo: repo,
            authNotifier: _TestUnauthenticatedNotifier.new,
            child: const AgreementReviewScreen(
              projectId: 'draft_colombo_villa_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Navigate to Step 4
        await tester.tap(find.text('Activate'));
        await tester.pumpAndSettle();

        // Agreement is Active
        expect(find.text('Active'), findsOneWidget);

        // CRITICAL M3-05 AUTHORIZATION GUARD:
        // Unauthorized user must NOT see 'Open Active Project Workspace' button
        expect(find.text('Open Active Project Workspace'), findsNothing);

        // Must display locked banner requiring Owner authorization
        expect(
          find.textContaining(
            'Workspace access locked: Authoritative Owner authorization required',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Hides Owner confirmation and displays upload notice when Contractor has not uploaded PDF yet',
      (tester) async {
        tester.view.physicalSize = const Size(393, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repo = FakeAgreementRepository(seedInitialData: false);
        final noPdfAgreement = AgreementDraft(
          id: 'agr_no_pdf_01',
          projectId: 'draft_no_pdf_01',
          projectTitle: 'Kandy Ridge Residence',
          tenderId: 'tender_kandy_01',
          selectedQuotationId: 'quote_kandy_v1',
          selectedQuotationVersion: 1,
          contractorId: 'org_kandy_01',
          contractorName: 'Kandy Builders Ltd',
          contractorGrade: 'CIDA C2',
          contractorLocation: 'Kandy',
          agreedAmountMinorUnits: 950000000,
          durationMonths: 10,
          hasUploadedDocument: false,
          agreementDocumentName: null,
          agreementDocumentUrl: null,
          revision: 1,
          status: AgreementStatus.draft,
          ownerConfirmation: AgreementPartyConfirmation.unconfirmed(
            partyRole: 'Project Owner',
            partyName: 'You (Owner)',
          ),
          contractorConfirmation: AgreementPartyConfirmation.unconfirmed(
            partyRole: 'Contractor',
            partyName: 'Kandy Builders Ltd',
          ),
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );
        final parsed = AgreementDraft.fromJson({
          ...noPdfAgreement.toJson(),
          'agreementDocumentUrl': 'buildzync://agreements/agr_no_pdf_01/v1',
        });
        expect(parsed.hasUploadedDocument, isFalse);
        expect(parsed.agreementDocumentName, isNull);
        repo.seedCustomAgreement(parsed);

        await tester.pumpWidget(
          _buildTestableWidget(
            fakeRepo: repo,
            child: const AgreementReviewScreen(
              projectId: 'draft_no_pdf_01',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Contract'));
        await tester.pumpAndSettle();
        expect(
          find.text('Awaiting Contractor Agreement PDF Upload'),
          findsOneWidget,
        );

        await tester.tap(find.text('Activate'));
        await tester.pumpAndSettle();
        expect(find.text('Awaiting Contractor Agreement PDF'), findsOneWidget);
        expect(find.text('Confirm Agreement as Owner'), findsNothing);
        expect(find.text('BuildZync-Agreement.pdf'), findsNothing);
      },
    );
  });
}
