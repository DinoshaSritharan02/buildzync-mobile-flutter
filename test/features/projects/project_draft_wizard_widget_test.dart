import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/create_project_basic_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/create_project_finance_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/project_draft_readiness_screen.dart';
import 'package:buildzync_mobile_flutter/l10n/app_localizations.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildTestableWidget({
  required Widget child,
  Size size = const Size(393, 852),
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [
      projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
      aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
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
    testWidgets('Renders all Step 1 fields, step indicator and AI Scope button',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const CreateProjectBasicScreen(projectId: 'test_proj_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Step indicator
      expect(find.text('1. Basic & Scope'), findsOneWidget);
      expect(find.text('2. Budget & Time'), findsOneWidget);
      expect(find.text('3. Readiness'), findsOneWidget);

      // Verify Form Fields
      expect(find.text('Project Title *'), findsOneWidget);
      expect(find.text('District *'), findsOneWidget);
      expect(find.text('Building Typology'), findsOneWidget);
      expect(find.text('Finish Quality Tier'), findsOneWidget);
      expect(find.text('Scope of Work / Key Requirements *'), findsOneWidget);

      // Verify AI Scope button
      expect(find.text('AI Draft Scope'), findsOneWidget);

      // Verify Action buttons
      expect(find.text('Save Draft'), findsNWidgets(2)); // AppBar and bottom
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
      expect(find.text('Please enter a project title'), findsOneWidget);
      expect(
          find.text('Please describe the construction scope (min 10 characters)'),
          findsOneWidget);
    });

    testWidgets('Tapping AI Draft Scope opens F17 modal with trilingual chips',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const CreateProjectBasicScreen(projectId: 'test_proj_ai'),
        ),
      );
      await tester.pumpAndSettle();

      // Tap AI Draft Scope
      await tester.ensureVisible(find.text('AI Draft Scope'));
      await tester.tap(find.text('AI Draft Scope'));
      await tester.pumpAndSettle();

      // Modal bottom sheet should be presented
      expect(find.text('AI Scope Writer (AI 02)'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('தமிழ்'), findsOneWidget);
      expect(find.text('සිංහල'), findsOneWidget);
      expect(find.text('Generate Structured Scope'), findsOneWidget);
    });

    testWidgets('Renders responsively without overflow across mobile viewports',
        (tester) async {
      final viewports = [
        const Size(360, 640), // Small Android phone
        const Size(393, 852), // Modern standard portrait
        const Size(412, 915), // Pixel 7 / Large Android
      ];

      for (final size in viewports) {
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
    });
  });

  group('CreateProjectFinanceScreen Widget Tests (OWN-SCR-011 / M2-06)', () {
    testWidgets('Renders Target Budget, AI Budget Sanity Card and Handover badge',
        (tester) async {
      await tester.pumpWidget(
        _buildTestableWidget(
          child: const CreateProjectFinanceScreen(projectId: 'test_finance_01'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Step 2 is active
      expect(find.text('2. Budget & Time'), findsOneWidget);

      // Verify Budget input and formatting
      expect(find.text('Owner Target Budget (LKR) *'), findsOneWidget);
      expect(find.textContaining('Formatted: LKR'), findsOneWidget);

      // Verify AI Budget Sanity Card
      expect(find.text('AI Budget Sanity Check (AI 03)'), findsOneWidget);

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
      expect(find.text('3. Readiness'), findsOneWidget);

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
