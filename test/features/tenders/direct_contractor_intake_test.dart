import '../../support/fake_ai_matchmaker_service.dart';
import '../../support/fake_contractor_repository.dart';
import '../../support/fake_tender_repository.dart';
import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';
import 'package:buildzync_mobile_flutter/features/contractors/presentation/providers/contractor_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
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
      projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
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
      expect(find.text('Request Direct Quotation'), findsNWidgets(2)); // AppBar and bottom button

      // Verify Locked Recipient Banner
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('Direct RFQ'), findsOneWidget);
      expect(find.text('CIDA C1 • Direct Quotation Recipient'), findsOneWidget);

      // Verify Draft Selection section
      expect(find.text('1. Select Project to Quote'), findsOneWidget);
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
      await tester.tap(find.text('Review & Customize Project Brief'));
      await tester.pumpAndSettle();

      // Form fields and AI tools should be visible
      expect(find.text('Project Title *'), findsOneWidget);
      expect(find.text('Scope of Work *'), findsOneWidget);
      expect(find.text('AI Scope Writer (AI 02)'), findsOneWidget);
      expect(find.text('Owner Target Budget (LKR) *'), findsOneWidget);
      expect(find.text('AI Budget Sanity Check (AI 03)'), findsOneWidget);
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
