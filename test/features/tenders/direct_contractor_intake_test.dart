import '../../support/fake_ai_matchmaker_service.dart';
import '../../support/fake_contractor_repository.dart';
import '../../support/fake_tender_repository.dart';
import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';
import 'package:buildzync_mobile_flutter/features/contractors/presentation/providers/contractor_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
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

      // Verify Screen Title
      expect(find.text('Request Direct Quotation'), findsOneWidget); // AppBar

      // Verify Locked Recipient Banner
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('Direct RFQ'), findsOneWidget);
      expect(find.text('CIDA C1 • Direct Quotation Recipient'), findsOneWidget);

      // Verify Draft Selection section
      expect(find.text('1. Select Project to Quote'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Tender description *'), 250,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Tender description *'), findsOneWidget);
      expect(find.text('Voice / Language'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Review & Customize Project Brief'), 250,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Review & Customize Project Brief'), findsOneWidget);
    });

    testWidgets('Expanding inline brief editor reveals AI scope and budget tools',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const DirectContractorIntakeScreen(
            contractorId: 'contractor_primebuild_01',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand inline editor
      await tester.scrollUntilVisible(find.text('Review & Customize Project Brief'), 250,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Review & Customize Project Brief'));
      await tester.pumpAndSettle();

      // Description input and project fields should be visible.
      expect(find.text('Project Title *'), findsOneWidget);
      expect(find.text('Owner Target Budget (LKR) *'), findsOneWidget);
      expect(
          find.text('Disclose Target Budget to Contractor'), findsOneWidget);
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
  });
}
