import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/create_project_basic_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/create_project_finance_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/project_draft_readiness_screen.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildTestableWidget({
  required Widget child,
  Size size = const Size(393, 852),
}) {
  return ProviderScope(
    overrides: [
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
  group('CreateProjectBasicScreen Widget Tests (OWN-SCR-010 / M2-06)', () {
    testWidgets('Renders Step 1 fields and voice description action',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const CreateProjectBasicScreen(projectId: 'test_proj_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Step indicator
      expect(find.text('Scope'), findsOneWidget);
      expect(find.text('Budget'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);

      // Verify Form Fields
      expect(find.text('Project Title *'), findsOneWidget);
      expect(find.text('District *'), findsOneWidget);
      expect(find.text('Building Typology'), findsOneWidget);
      expect(find.text('Finish Quality Tier'), findsOneWidget);
      expect(find.text('Scope of Work *'), findsOneWidget);

      expect(find.text('Voice / Language'), findsOneWidget);

      // Verify Action buttons
      expect(find.text('Save Draft'), findsOneWidget);
      expect(find.text('Continue to Finance'), findsOneWidget);
    });

    testWidgets('Enforces required field validation before progressing',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const CreateProjectBasicScreen(projectId: 'test_empty_proj'),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Continue without filling required title and scope
      await tester.ensureVisible(find.text('Continue to Finance'));
      await tester.tap(find.text('Continue to Finance'));
      await tester.pumpAndSettle();

      // Validation error messages should be visible
      expect(find.text('Enter a project title.'), findsOneWidget);
      expect(
          find.text('Add at least 10 characters.'),
          findsOneWidget);
    });

    testWidgets('Description sheet offers typing and voice language choices',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const CreateProjectBasicScreen(projectId: 'test_proj_ai'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Voice / Language'));
      await tester.tap(find.text('Voice / Language'));
      await tester.pumpAndSettle();

      // Modal bottom sheet should be presented
      expect(find.text('Tender description'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('தமிழ்'), findsOneWidget);
      expect(find.text('සිංහල'), findsOneWidget);
      expect(find.text('Speak description'), findsOneWidget);
      expect(find.text('Use description'), findsOneWidget);
    });

    testWidgets('Renders responsively without overflow across mobile viewports',
        (tester) async {
      final viewports = [
        const Size(320, 640),
        const Size(360, 640), // Small Android phone
        const Size(393, 852), // Modern standard portrait
        const Size(412, 915), // Pixel 7 / Large Android
      ];

      for (final size in viewports) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          _buildTestableWidget(
            child: const CreateProjectBasicScreen(projectId: 'test_responsive'),
            size: size,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Project Title *'), findsOneWidget);
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });

  group('CreateProjectFinanceScreen Widget Tests (OWN-SCR-011 / M2-06)', () {
    testWidgets('Keeps finance fields inside a narrow phone viewport', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(_buildTestableWidget(
        child: const CreateProjectFinanceScreen(projectId: 'test_finance_narrow'),
        size: const Size(320, 640),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Renders target budget and handover badge',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const CreateProjectFinanceScreen(projectId: 'test_finance_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Step 2 is active
      expect(find.text('Budget'), findsOneWidget);

      // Verify Budget input and formatting
      expect(find.text('Owner Target Budget (LKR) *'), findsOneWidget);
      expect(find.textContaining('Formatted: LKR'), findsNothing);

      // Verify Budget disclosure switch
      expect(
          find.text('Disclose Target Budget to Contractors'), findsOneWidget);

      // Verify Duration and projected handover
      expect(find.text('Expected Completion Duration'), findsOneWidget);
      expect(find.text('Projected Handover Target'), findsOneWidget);
      expect(find.text('Review Readiness'), findsOneWidget);
    });
  });

  group('ProjectDraftReadinessScreen Widget Tests (OWN-SCR-012 / M2-06)', () {
    testWidgets('Renders checklist, draft summary and sourcing gate CTAs',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child:
              const ProjectDraftReadinessScreen(projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Step 3 is active
      expect(find.text('Review'), findsOneWidget);

      // Verify Checklist items
      expect(find.text('Tender Readiness Checklist'), findsOneWidget);
      expect(find.text('Project Title & District'), findsOneWidget);
      expect(find.text('Construction Scope of Work'), findsOneWidget);
      expect(find.text('Target Budget & Disclosure'), findsOneWidget);

      // Verify Sourcing Gate
      expect(find.text('Contractor Sourcing Gate (M2-07)'), findsOneWidget);
      expect(find.text('Invite 2–3 Contractors (Tender)'), findsOneWidget);
      expect(find.text('Edit Scope'), findsOneWidget);
      expect(find.text('Edit Budget'), findsOneWidget);
      expect(find.text('Save & Exit to My Projects'), findsOneWidget);
    });
  });
}
