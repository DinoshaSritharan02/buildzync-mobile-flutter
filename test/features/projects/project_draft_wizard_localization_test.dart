import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/create_project_basic_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/create_project_finance_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/project_draft_readiness_screen.dart';
import 'package:buildzync_mobile_flutter/l10n/app_localizations.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';

Widget _harness(Widget child, Locale locale, {Size size = const Size(393, 852)}) {
  return ProviderScope(
    overrides: [
      projectDraftRepositoryProvider.overrideWith(
        (_) => FakeProjectDraftRepository(seedInitialData: true),
      ),
      aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light,
      home: MediaQuery(data: MediaQueryData(size: size), child: child),
    ),
  );
}

void main() {
  const locales = [Locale('en'), Locale('ta'), Locale('si')];

  for (final locale in locales) {
    final l10n = lookupAppLocalizations(locale);

    testWidgets('Basic project fields use ${locale.languageCode} labels',
        (tester) async {
      await tester.pumpWidget(_harness(
        const CreateProjectBasicScreen(projectId: 'test_proj_01'), locale));
      await tester.pumpAndSettle();

      // The number lives in a separate step dot so labels stay readable.
      expect(find.text(l10n.projectStepBasicScope.replaceFirst(RegExp(r'^\d+\.\s*'), '')),
          findsOneWidget);
      expect(find.text(l10n.projectFieldTitle), findsOneWidget);
      expect(find.text(l10n.projectFieldDistrict), findsOneWidget);
      expect(find.text(l10n.projectFieldBuildingType), findsOneWidget);
      expect(find.text(l10n.projectAiDraftScopeButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Finance project fields use ${locale.languageCode} labels',
        (tester) async {
      await tester.pumpWidget(_harness(
        const CreateProjectFinanceScreen(projectId: 'test_finance_01'), locale));
      await tester.pumpAndSettle();

      expect(find.text(l10n.projectStepBudgetTime.replaceFirst(RegExp(r'^\d+\.\s*'), '')),
          findsOneWidget);
      expect(find.text(l10n.projectFieldTargetBudget), findsOneWidget);
      expect(find.text(l10n.projectFieldDuration), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Readiness uses ${locale.languageCode} labels', (tester) async {
      await tester.pumpWidget(_harness(
        const ProjectDraftReadinessScreen(projectId: 'draft_colombo_villa_01'),
        locale,
      ));
      await tester.pumpAndSettle();

      expect(find.text(l10n.projectStepReadiness.replaceFirst(RegExp(r'^\d+\.\s*'), '')),
          findsOneWidget);
      expect(find.text(l10n.projectReadinessTitle), findsOneWidget);
      expect(find.text(l10n.projectReadinessChecklistHeading), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Tamil AI scope modal uses current translated labels',
      (tester) async {
    const locale = Locale('ta');
    final l10n = lookupAppLocalizations(locale);
    await tester.pumpWidget(_harness(
      const CreateProjectBasicScreen(projectId: 'test_proj_ai_ta'), locale));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(l10n.projectAiDraftScopeButton));
    await tester.tap(find.text(l10n.projectAiDraftScopeButton));
    await tester.pumpAndSettle();

    expect(find.text(l10n.projectAiScopeModalTitle), findsOneWidget);
    expect(find.text(l10n.projectAiScopeLanguageLabel), findsOneWidget);
    expect(find.text(l10n.projectAiScopeRequirementsLabel), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Compact Tamil and Sinhala project screens have no overflow',
      (tester) async {
    for (final locale in const [Locale('ta'), Locale('si')]) {
      for (final child in const [
        CreateProjectBasicScreen(projectId: 'test_proj_overflow'),
        CreateProjectFinanceScreen(projectId: 'test_proj_overflow'),
        ProjectDraftReadinessScreen(projectId: 'test_proj_overflow'),
      ]) {
        await tester.pumpWidget(_harness(child, locale,
            size: const Size(360, 690)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });
}
