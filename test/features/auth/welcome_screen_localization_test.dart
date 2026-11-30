import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:buildzync_mobile_flutter/app/routes/route_paths.dart';
import 'package:buildzync_mobile_flutter/core/localization/locale_provider.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/welcome_screen.dart';
import 'package:buildzync_mobile_flutter/l10n/app_localizations.dart';

void main() {
  group('WelcomeScreen Trilingual Localization (OWN-SCR-003)', () {
    Widget buildWelcomeHarness(ProviderContainer container, GoRouter router) {
      return UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final localeCode = ref.watch(localeNotifierProvider);
            return MaterialApp.router(
              locale: Locale(localeCode),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              routerConfig: router,
            );
          },
        ),
      );
    }

    GoRouter createTestRouter() {
      return GoRouter(
        initialLocation: RoutePaths.welcome,
        routes: [
          GoRoute(
            path: RoutePaths.welcome,
            builder: (context, state) => const WelcomeScreen(),
          ),
          GoRoute(
            path: RoutePaths.languageSelection,
            builder: (context, state) => const Scaffold(body: Text('ROUTE:LANGUAGE')),
          ),
          GoRoute(
            path: RoutePaths.contractorDirectory,
            builder: (context, state) => const Scaffold(body: Text('ROUTE:CONTRACTORS')),
          ),
          GoRoute(
            path: RoutePaths.auth,
            builder: (context, state) {
              final mode = state.uri.queryParameters['mode'] ?? 'signin';
              return Scaffold(body: Text('ROUTE:AUTH:$mode'));
            },
          ),
          GoRoute(
            path: RoutePaths.home,
            builder: (context, state) => const Scaffold(body: Text('ROUTE:HOME')),
          ),
        ],
      );
    }

    testWidgets('updates all WelcomeScreen labels across en, ta, and si locales', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final router = createTestRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(buildWelcomeHarness(container, router));
      await tester.pumpAndSettle();

      // English default
      expect(find.text('EN'), findsOneWidget);
      expect(find.byTooltip('Change language'), findsOneWidget);
      expect(find.bySemanticsLabel('Construction team collaborating on site'), findsOneWidget);
      expect(find.text('Owner Portal'), findsOneWidget);
      expect(find.text('BUILDZYNC'), findsOneWidget);
      expect(find.text('Project Owner Mobile Workspace'), findsOneWidget);
      expect(find.textContaining('Plan. Build.', findRichText: true), findsOneWidget);
      expect(find.textContaining('Stay in control.', findRichText: true), findsOneWidget);
      expect(
        find.text('Find contractors and manage your construction journey in one place.'),
        findsOneWidget,
      );
      expect(find.text('Explore Contractors'), findsOneWidget);
      expect(find.text('Get Started (Sign In / Register)'), findsOneWidget);
      expect(find.text('Continue as Guest'), findsOneWidget);
      expect(find.text('New to BuildZync? '), findsOneWidget);
      expect(find.text('Create an account'), findsOneWidget);

      // Switch to Tamil ('ta')
      container.read(localeNotifierProvider.notifier).setLocale('ta');
      await tester.pumpAndSettle();

      expect(find.text('TA'), findsOneWidget);
      expect(find.byTooltip('மொழியை மாற்றவும்'), findsOneWidget);
      expect(
        find.bySemanticsLabel('தளத்தில் இணைந்து செயல்படும் கட்டுமானக் குழு'),
        findsOneWidget,
      );
      expect(find.text('உரிமையாளர் தளம்'), findsOneWidget);
      expect(find.text('திட்ட உரிமையாளர் மொபைல் பணியிடம்'), findsOneWidget);
      expect(
        find.textContaining('திட்டமிடுங்கள். கட்டுங்கள்.', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('கட்டுப்பாட்டில் இருங்கள்.', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.text('ஒப்பந்ததாரர்களைக் கண்டறிந்து உங்கள் கட்டுமானப் பயணத்தை ஒரே இடத்தில் நிர்வகியுங்கள்.'),
        findsOneWidget,
      );
      expect(find.text('ஒப்பந்ததாரர்களைக் கண்டறியவும்'), findsOneWidget);
      expect(find.text('தொடங்குங்கள் (உள்நுழைக / பதிவு செய்க)'), findsOneWidget);
      expect(find.text('விருந்தினராகத் தொடரவும்'), findsOneWidget);
      expect(find.text('BuildZync-க்கு புதியவரா? '), findsOneWidget);
      expect(find.text('கணக்கை உருவாக்கவும்'), findsOneWidget);

      // Switch to Sinhala ('si')
      container.read(localeNotifierProvider.notifier).setLocale('si');
      await tester.pumpAndSettle();

      expect(find.text('SI'), findsOneWidget);
      expect(find.byTooltip('භාෂාව වෙනස් කරන්න'), findsOneWidget);
      expect(
        find.bySemanticsLabel('වැඩබිමේ එක්ව කටයුතු කරන ඉදිකිරීම් කණ්ඩායම'),
        findsOneWidget,
      );
      expect(find.text('හිමිකරු ද්වාරය'), findsOneWidget);
      expect(find.text('ව්‍යාපෘති හිමිකරු ජංගම වැඩබිම'), findsOneWidget);
      expect(
        find.textContaining('සැලසුම් කරන්න. ගොඩනඟන්න.', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('පාලනය තබාගන්න.', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.text('කොන්ත්‍රාත්කරුවන් සොයාගෙන ඔබේ ඉදිකිරීම් කටයුතු එකම ස්ථානයක කළමනාකරණය කරන්න.'),
        findsOneWidget,
      );
      expect(find.text('කොන්ත්‍රාත්කරුවන් ගවේෂණය කරන්න'), findsOneWidget);
      expect(find.text('ආරම්භ කරන්න (පිවිසෙන්න / ලියාපදිංචි වන්න)'), findsOneWidget);
      expect(find.text('ආගන්තුකයෙකු ලෙස ඉදිරියට යන්න'), findsOneWidget);
      expect(find.text('BuildZync සඳහා අලුත්ද? '), findsOneWidget);
      expect(find.text('ගිණුමක් සාදන්න'), findsOneWidget);
    });

    testWidgets('preserves navigation flows from WelcomeScreen', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      Future<void> pumpWelcome(WidgetTester tester, GoRouter router) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        await tester.pumpWidget(buildWelcomeHarness(container, router));
        await tester.pumpAndSettle();
      }

      // Language pill -> /language-selection
      final r1 = createTestRouter();
      addTearDown(r1.dispose);
      await pumpWelcome(tester, r1);
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text('ROUTE:LANGUAGE'), findsOneWidget);

      // Explore Contractors -> /contractors
      final r2 = createTestRouter();
      addTearDown(r2.dispose);
      await pumpWelcome(tester, r2);
      await tester.tap(find.text('Explore Contractors'));
      await tester.pumpAndSettle();
      expect(find.text('ROUTE:CONTRACTORS'), findsOneWidget);

      // Get Started -> /auth
      final r3 = createTestRouter();
      addTearDown(r3.dispose);
      await pumpWelcome(tester, r3);
      await tester.tap(find.text('Get Started (Sign In / Register)'));
      await tester.pumpAndSettle();
      expect(find.text('ROUTE:AUTH:signin'), findsOneWidget);

      // Continue as Guest -> /home
      final r4 = createTestRouter();
      addTearDown(r4.dispose);
      await pumpWelcome(tester, r4);
      await tester.tap(find.text('Continue as Guest'));
      await tester.pumpAndSettle();
      expect(find.text('ROUTE:HOME'), findsOneWidget);

      // Create an account -> /auth?mode=register
      final r5 = createTestRouter();
      addTearDown(r5.dispose);
      await pumpWelcome(tester, r5);
      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      expect(find.text('ROUTE:AUTH:register'), findsOneWidget);
    });
  });
}
