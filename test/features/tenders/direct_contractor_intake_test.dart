import '../../support/fake_ai_matchmaker_service.dart';
import '../../support/fake_contractor_repository.dart';
import '../../support/fake_tender_repository.dart';
import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';
import 'package:buildzync_mobile_flutter/features/contractors/presentation/providers/contractor_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/project_draft_readiness_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/project_draft.dart';
import 'package:buildzync_mobile_flutter/features/projects/data/services/project_file_upload_service.dart';
import 'package:dio/dio.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/providers/tender_providers.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/screens/direct_contractor_intake_screen.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget _buildTestableWidget({
  required Widget child,
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => child,
      ),
      GoRoute(
        path: '/project/:projectId/tenders',
        builder: (context, state) =>
            const Scaffold(body: Text('Tender Tracking Screen')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      contractorRepositoryProvider.overrideWith((_) => FakeContractorRepository()),
        aiMatchmakerServiceProvider.overrideWith((_) => FakeAiMatchmakerService()),
      tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
      projectDraftRepositoryProvider.overrideWith((_) => _ServerLikeDraftRepository(seedInitialData: true)),
      projectFileUploadServiceProvider.overrideWith((_) => _FakeProjectFileUploadService()),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
}

class _FakeProjectFileUploadService extends ProjectFileUploadService {
  _FakeProjectFileUploadService() : super(Dio());

  @override
  Future<ProjectAttachment> uploadDescription({
    required String projectId,
    required String description,
  }) async => ProjectAttachment(
        id: 'att_scope_test',
        name: 'tender-description.txt',
        fileType: 'TXT',
        sizeBytes: description.length,
        uploadedAt: DateTime.now(),
      );
}

class _ServerLikeDraftRepository extends FakeProjectDraftRepository {
  _ServerLikeDraftRepository({super.seedInitialData});

  @override
  Future<ProjectDraft> saveDraft(ProjectDraft draft) {
    final canonicalDraft = draft.id.startsWith('draft_')
        ? draft.copyWith(id: 'project_saved_direct')
        : draft;
    return super.saveDraft(canonicalDraft);
  }
}

void main() {
  group('DirectContractorIntakeScreen Widget Tests (OWN-SCR-008 / M2-07)', () {
    testWidgets('Renders single contractor recipient banner and draft selector',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const DirectContractorIntakeScreen(
            contractorId: 'contractor_primebuild_01',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Screen Title & Primary CTA both fit cleanly in viewport
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Request Direct Quotation'),
        ),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(ElevatedButton, 'Request Direct Quotation'),
        findsOneWidget,
      );

      // Verify Locked Recipient Banner
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('Direct RFQ'), findsOneWidget);
      expect(find.text('CIDA C1 • Direct Quotation Recipient'), findsOneWidget);

      // Verify Draft Selection section and absence of duplicate description form
      expect(find.text('1. Select Project to Quote'), findsOneWidget);
      expect(find.text('Tender description *'), findsNothing);
      expect(find.text('Voice / Language'), findsNothing);
      expect(find.text('Review & Customize Project Brief'), findsNothing);
    });

    testWidgets('Does not render duplicate target budget or scope description inputs',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const DirectContractorIntakeScreen(
            contractorId: 'contractor_primebuild_01',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Owner Target Budget (LKR) *'), findsNothing);
    });

    testWidgets('Tapping Request Direct Quotation dispatches single-recipient RFQ',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const DirectContractorIntakeScreen(
            contractorId: 'contractor_primebuild_01',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final submitButton = find.widgetWithText(
          ElevatedButton, 'Request Direct Quotation');
      await tester.scrollUntilVisible(submitButton, 250,
          scrollable: find.byType(Scrollable).first);
      expect(submitButton, findsOneWidget);

      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Tap executed cleanly and routed to tracking
      expect(tester.takeException(), isNull);
      expect(find.text('Tender Tracking Screen'), findsOneWidget);
    });

    testWidgets(
        'ProjectDraftReadinessScreen with directContractorId sends direct RFQ instead of multi-contractor tender composer',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const ProjectDraftReadinessScreen(
            projectId: 'draft_colombo_villa_01',
            directContractorId: 'contractor_primebuild_01',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Direct Request Summary'), findsOneWidget);
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('Direct RFQ'), findsOneWidget);
      expect(find.text('Invite Contractors to Tender'), findsNothing);

      final sendBtn = find.text('Send Direct Quotation Request');
      expect(sendBtn, findsOneWidget);
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Tender Tracking Screen'), findsOneWidget);
    });
  });
}
