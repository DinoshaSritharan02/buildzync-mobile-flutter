import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/create_project_basic_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/create_project_finance_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/project_draft_readiness_screen.dart';
import 'package:buildzync_mobile_flutter/l10n/app_localizations.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';

import '../../support/fake_ai_preaward_service.dart';
import '../../support/fake_project_draft_repository.dart';

Widget _buildLocalizedHarness({
  required Widget child,
  Locale initialLocale = const Locale('en'),
  Size size = const Size(393, 852),
}) {
  return ProviderScope(
    overrides: [
      projectDraftRepositoryProvider.overrideWith(
          (_) => FakeProjectDraftRepository(seedInitialData: true)),
      aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
    ],
    child: MaterialApp(
      locale: initialLocale,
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
  group('Project Creation Wizard Trilingual UI & Localization Tests', () {
    testWidgets('Step 1 (Basic & Scope) displays correct translations for EN, TA, SI',
        (tester) async {
      // 1. English
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('en'),
          child: const CreateProjectBasicScreen(projectId: 'test_proj_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1. Basic & Scope'), findsOneWidget);
      expect(find.text('Project Title *'), findsOneWidget);
      expect(find.text('District *'), findsOneWidget);
      expect(find.text('Building Typology'), findsOneWidget);
      expect(find.text('Finish Quality Tier'), findsOneWidget);
      expect(find.text('Scope of Work / Key Requirements *'), findsOneWidget);
      expect(find.text('AI Draft Scope'), findsOneWidget);
      expect(find.text('Continue to Finance'), findsOneWidget);
      expect(find.text('Save Draft'), findsNWidgets(2));

      // 2. Tamil
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('ta'),
          child: const CreateProjectBasicScreen(projectId: 'test_proj_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1. அடிப்படை & பணி விவரம்'), findsOneWidget);
      expect(find.text('திட்டத்தின் பெயர் *'), findsOneWidget);
      expect(find.text('மாவட்டம் *'), findsOneWidget);
      expect(find.text('கட்டிட வகை'), findsOneWidget);
      expect(find.text('வேலைப்பாட்டின் தரம்'), findsOneWidget);
      expect(find.text('திட்டப் பணிகளின் விவரம் / முக்கிய தேவைகள் *'), findsOneWidget);
      expect(find.text('AI பணி விவர வரைவு'), findsOneWidget);
      expect(find.text('நிதி விவரங்களுக்குத் தொடர்க'), findsOneWidget);
      expect(find.text('வரைவைச் சேமி'), findsNWidgets(2));

      // 3. Sinhala
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('si'),
          child: const CreateProjectBasicScreen(projectId: 'test_proj_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1. මූලික සහ විෂය පථය'), findsOneWidget);
      expect(find.text('ව්‍යාපෘති නාමය *'), findsOneWidget);
      expect(find.text('දිස්ත්‍රික්කය *'), findsOneWidget);
      expect(find.text('ගොඩනැගිලි වර්ගය'), findsOneWidget);
      expect(find.text('නිමාවේ ගුණාත්මක මට්ටම'), findsOneWidget);
      expect(find.text('වැඩ විෂය පථය / ප්‍රධාන අවශ්‍යතා *'), findsOneWidget);
      expect(find.text('AI විෂය පථ කෙටුම්පත'), findsOneWidget);
      expect(find.text('මූල්‍ය විස්තර වෙත ඉදිරියට'), findsOneWidget);
      expect(find.text('කෙටුම්පත සුරකින්න'), findsNWidgets(2));
    });

    testWidgets('Step 1 Enforces localized validation messages in Tamil and Sinhala',
        (tester) async {
      // Tamil Validation
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('ta'),
          child: const CreateProjectBasicScreen(projectId: 'test_empty_proj_ta'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('நிதி விவரங்களுக்குத் தொடர்க'));
      await tester.tap(find.text('நிதி விவரங்களுக்குத் தொடர்க'));
      await tester.pumpAndSettle();

      expect(find.text('தயவுசெய்து திட்டத்தின் பெயரை உள்ளிடவும்'), findsOneWidget);
      expect(
          find.text('கட்டுமான பணி விவரத்தை உள்ளிடவும் (குறைந்தது 10 எழுத்துக்கள்)'),
          findsOneWidget);

      // Sinhala Validation
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('si'),
          child: const CreateProjectBasicScreen(projectId: 'test_empty_proj_si'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('මූල්‍ය විස්තර වෙත ඉදිරියට'));
      await tester.tap(find.text('මූල්‍ය විස්තර වෙත ඉදිරියට'));
      await tester.pumpAndSettle();

      expect(find.text('කරුණාකර ව්‍යාපෘති නාමයක් ඇතුළත් කරන්න'), findsOneWidget);
      expect(
          find.text('කරුණාකර ඉදිකිරීම් විෂය පථය විස්තර කරන්න (අවම වශයෙන් අක්ෂර 10ක්)'),
          findsOneWidget);
    });

    testWidgets('Step 2 (Budget & Finance) displays correct translations for EN, TA, SI',
        (tester) async {
      // 1. English
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('en'),
          child: const CreateProjectFinanceScreen(projectId: 'test_finance_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2. Budget & Time'), findsOneWidget);
      expect(find.text('Project Budget'), findsOneWidget);
      expect(find.text('Owner Target Budget (LKR) *'), findsOneWidget);
      expect(find.text('Disclose Target Budget to Contractors'), findsOneWidget);
      expect(find.text('Expected Completion Duration'), findsOneWidget);
      expect(find.text('Projected Handover Target'), findsOneWidget);
      expect(find.text('Back to Scope'), findsOneWidget);
      expect(find.text('Review Readiness'), findsOneWidget);

      // 2. Tamil
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('ta'),
          child: const CreateProjectFinanceScreen(projectId: 'test_finance_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2. பட்ஜெட் & கால அளவு'), findsOneWidget);
      expect(find.text('திட்ட பட்ஜெட்'), findsOneWidget);
      expect(find.text('உரிமையாளரின் இலக்கு பட்ஜெட் (LKR) *'), findsOneWidget);
      expect(find.text('ஒப்பந்ததாரர்களுக்கு இலக்கு பட்ஜெட்டை வெளிப்படுத்து'), findsOneWidget);
      expect(find.text('எதிர்பார்க்கப்படும் பூர்த்தி கால அளவு'), findsOneWidget);
      expect(find.text('திட்டமிடப்பட்ட ஒப்படைப்பு இலக்கு'), findsOneWidget);
      expect(find.text('பணி விவரத்திற்குத் திரும்பு'), findsOneWidget);
      expect(find.text('தயார்நிலையை மதிப்பாய்வு செய்'), findsOneWidget);

      // 3. Sinhala
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('si'),
          child: const CreateProjectFinanceScreen(projectId: 'test_finance_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2. අයවැය සහ කාලය'), findsOneWidget);
      expect(find.text('ව්‍යාපෘති අයවැය'), findsOneWidget);
      expect(find.text('හිමිකරුගේ ඉලක්ක අයවැය (LKR) *'), findsOneWidget);
      expect(find.text('කොන්ත්‍රාත්කරුවන්ට ඉලක්ක අයවැය හෙළි කරන්න'), findsOneWidget);
      expect(find.text('අපේක්ෂිත නිම කිරීමේ කාලසීමාව'), findsOneWidget);
      expect(find.text('අපේක්ෂිත භාරදීමේ ඉලක්කය'), findsOneWidget);
      expect(find.text('විෂය පථය වෙත ආපසු'), findsOneWidget);
      expect(find.text('සූදානම සමාලෝචනය කරන්න'), findsOneWidget);
    });

    testWidgets('Step 3 (Draft Readiness) displays correct checklist and CTAs for EN, TA, SI',
        (tester) async {
      // 1. English
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('en'),
          child: const ProjectDraftReadinessScreen(
              projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('3. Readiness'), findsOneWidget);
      expect(find.text('Draft Readiness'), findsOneWidget);
      expect(find.text('Tender Readiness Checklist'), findsOneWidget);
      expect(find.text('Project Title & District'), findsOneWidget);
      expect(find.text('Construction Scope of Work'), findsOneWidget);
      expect(find.text('Target Budget & Disclosure'), findsOneWidget);

      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text('Contractor Sourcing Gate (M2-07)'), findsOneWidget);
      expect(find.text('Invite 2–3 Contractors (Tender)'), findsOneWidget);
      expect(find.text('Edit Scope'), findsOneWidget);
      expect(find.text('Edit Budget'), findsOneWidget);
      expect(find.text('Save & Exit to My Projects'), findsOneWidget);

      // 2. Tamil
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('ta'),
          child: const ProjectDraftReadinessScreen(
              projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('3. தயார்நிலை'), findsOneWidget);
      expect(find.text('வரைவு தயார்நிலை'), findsOneWidget);
      expect(find.text('டெண்டர் தயார்நிலை சரிபார்ப்புப் பட்டியல்'), findsOneWidget);
      expect(find.text('திட்டத்தின் பெயர் & மாவட்டம்'), findsOneWidget);
      expect(find.text('கட்டுமானப் பணிகளின் விவரம்'), findsOneWidget);
      expect(find.text('இலக்கு பட்ஜெட் & வெளிப்படுத்தல்'), findsOneWidget);

      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text('ஒப்பந்ததாரர் தேர்வு நுழைவாயில் (M2-07)'), findsOneWidget);
      expect(find.text('2–3 ஒப்பந்ததாரர்களை அழைக்கவும் (டெண்டர்)'), findsOneWidget);
      expect(find.text('பணி விவரத்தைத் திருத்து'), findsOneWidget);
      expect(find.text('பட்ஜெட்டைத் திருத்து'), findsOneWidget);
      expect(find.text('சேமித்து எனது திட்டங்களுக்கு வெளியேறு'), findsOneWidget);

      // 3. Sinhala
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('si'),
          child: const ProjectDraftReadinessScreen(
              projectId: 'draft_colombo_villa_01'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('3. සූදානම'), findsOneWidget);
      expect(find.text('කෙටුම්පත් සූදානම'), findsOneWidget);
      expect(find.text('ටෙන්ඩර් සූදානම් කිරීමේ පිරික්සුම් ලැයිස්තුව'), findsOneWidget);
      expect(find.text('ව්‍යාපෘති නාමය සහ දිස්ත්‍රික්කය'), findsOneWidget);
      expect(find.text('ඉදිකිරීම් වැඩ විෂය පථය'), findsOneWidget);
      expect(find.text('ඉලක්ක අයවැය සහ හෙළිදරව් කිරීම'), findsOneWidget);

      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text('කොන්ත්‍රාත්කරු තෝරා ගැනීමේ දොරටුව (M2-07)'), findsOneWidget);
      expect(find.text('කොන්ත්‍රාත්කරුවන් 2-3 දෙනෙකුට ඇරයුම් කරන්න (ටෙන්ඩර්)'), findsOneWidget);
      expect(find.text('විෂය පථය සංස්කරණය'), findsOneWidget);
      expect(find.text('අයවැය සංස්කරණය'), findsOneWidget);
      expect(find.text('සුරැක මගේ ව්‍යාපෘති වෙත ඉවත් වන්න'), findsOneWidget);
    });

    testWidgets('AI Scope Writer Modal opens with localized UI strings',
        (tester) async {
      await tester.pumpWidget(
        _buildLocalizedHarness(
          initialLocale: const Locale('ta'),
          child: const CreateProjectBasicScreen(projectId: 'test_proj_ai_ta'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('AI பணி விவர வரைவு'));
      await tester.tap(find.text('AI பணி விவர வரைவு'));
      await tester.pumpAndSettle();

      expect(find.text('AI பணி விவர உதவியாளர் (AI 02)'), findsOneWidget);
      expect(find.text('குரல் & உள்ளீட்டு மொழி'), findsOneWidget);
      expect(find.text('வேலைப்பாட்டின் தரம்'), findsNWidgets(2)); // basic screen and modal
      expect(find.text('தேவைகள் அல்லது விரும்பிய அம்சங்களை விவரிக்கவும்'), findsOneWidget);
      expect(find.text('குரல் உள்ளீடு'), findsOneWidget);
      expect(find.text('கட்டமைக்கப்பட்ட பணி விவரத்தை உருவாக்கு'), findsOneWidget);
    });

    testWidgets('Zero layout overflow on compact & large screens for Tamil and Sinhala',
        (tester) async {
      final viewports = [
        const Size(360, 690), // Compact Android phone
        const Size(393, 852), // Standard Android/iOS portrait
        const Size(412, 915), // Large flagship screen
      ];

      for (final locale in [const Locale('ta'), const Locale('si')]) {
        for (final size in viewports) {
          // Test Step 1
          await tester.pumpWidget(
            _buildLocalizedHarness(
              initialLocale: locale,
              size: size,
              child: const CreateProjectBasicScreen(projectId: 'test_proj_overflow'),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Test Step 2
          await tester.pumpWidget(
            _buildLocalizedHarness(
              initialLocale: locale,
              size: size,
              child: const CreateProjectFinanceScreen(projectId: 'test_finance_overflow'),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Test Step 3
          await tester.pumpWidget(
            _buildLocalizedHarness(
              initialLocale: locale,
              size: size,
              child: const ProjectDraftReadinessScreen(
                  projectId: 'draft_colombo_villa_01'),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    });
  });
}
