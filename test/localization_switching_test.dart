import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:buildzync_mobile_flutter/app/app.dart';
import 'package:buildzync_mobile_flutter/app/routes/app_router.dart';
import 'package:buildzync_mobile_flutter/app/routes/route_paths.dart';
import 'package:buildzync_mobile_flutter/core/localization/locale_provider.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/language_selection_screen.dart';
import 'package:buildzync_mobile_flutter/l10n/app_localizations.dart';

void main() {
  group('Trilingual Localization Wiring (Step 1)', () {
    test('AppLocalizations supports en, ta, and si', () {
      expect(
        AppLocalizations.supportedLocales,
        containsAll(const [
          Locale('en'),
          Locale('ta'),
          Locale('si'),
        ]),
      );

      final en = lookupAppLocalizations(const Locale('en'));
      final ta = lookupAppLocalizations(const Locale('ta'));
      final si = lookupAppLocalizations(const Locale('si'));

      expect(en.selectYourLanguageTitle, 'Select Your Language');
      expect(ta.selectYourLanguageTitle, 'உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்');
      expect(si.selectYourLanguageTitle, 'ඔබේ භාෂාව තෝරන්න');
    });

    test('LocaleNotifier transitions en -> ta -> si and ignores invalid codes', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(localeNotifierProvider), 'en');

      container.read(localeNotifierProvider.notifier).setLocale('ta');
      expect(container.read(localeNotifierProvider), 'ta');

      container.read(localeNotifierProvider.notifier).setLocale('si');
      expect(container.read(localeNotifierProvider), 'si');

      container.read(localeNotifierProvider.notifier).setLocale('fr');
      expect(container.read(localeNotifierProvider), 'si');
    });

    testWidgets(
      'BuildZyncApp wires localeNotifierProvider to MaterialApp.router and switches LanguageSelectionScreen UI en -> ta -> si',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const BuildZyncApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Verify MaterialApp is wired with supportedLocales and delegates
        final initialMaterialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(initialMaterialApp.locale, const Locale('en'));
        expect(
          initialMaterialApp.supportedLocales,
          containsAll(const [Locale('en'), Locale('ta'), Locale('si')]),
        );
        expect(initialMaterialApp.localizationsDelegates, isNotNull);

        // Navigate to Language Selection Screen via router
        container.read(routerProvider).go(RoutePaths.languageSelection);
        await tester.pumpAndSettle();

        expect(find.byType(LanguageSelectionScreen), findsOneWidget);

        // 1. English (default)
        expect(find.text('Language'), findsOneWidget);
        expect(find.text('PREFERRED LANGUAGE'), findsOneWidget);
        expect(find.text('Select Your Language'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);

        // 2. Switch to Tamil ('ta')
        await tester.tap(find.byKey(const Key('lang_option_ta')));
        await tester.pumpAndSettle();

        expect(container.read(localeNotifierProvider), 'ta');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
          const Locale('ta'),
        );
        expect(find.text('மொழி'), findsOneWidget);
        expect(find.text('விருப்பமான மொழி'), findsOneWidget);
        expect(find.text('உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்'), findsOneWidget);
        expect(find.text('தொடரவும்'), findsOneWidget);
        expect(find.text('Select Your Language'), findsNothing);

        // 3. Switch to Sinhala ('si')
        await tester.tap(find.byKey(const Key('lang_option_si')));
        await tester.pumpAndSettle();

        expect(container.read(localeNotifierProvider), 'si');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
          const Locale('si'),
        );
        expect(find.text('භාෂාව'), findsOneWidget);
        expect(find.text('කැමති භාෂාව'), findsOneWidget);
        expect(find.text('ඔබේ භාෂාව තෝරන්න'), findsOneWidget);
        expect(find.text('ඉදිරියට යන්න'), findsOneWidget);
        expect(find.text('உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்'), findsNothing);

        // 4. Switch back to English ('en')
        await tester.tap(find.byKey(const Key('lang_option_en')));
        await tester.pumpAndSettle();

        expect(container.read(localeNotifierProvider), 'en');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).locale,
          const Locale('en'),
        );
        expect(find.text('Select Your Language'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);
      },
    );
  });
}
