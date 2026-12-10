import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:buildzync_mobile_flutter/core/localization/locale_provider.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/language_selection_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/splash_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/start_screen.dart';

void main() {
  group('SplashScreen, StartScreen & LanguageSelectionScreen Tests (OWN-SCR-001 / OWN-SCR-002)', () {
    testWidgets('renders Logo-only SplashScreen cleanly on narrow 360dp display with zero text', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: SplashScreen(autoNavigate: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('splash_logo')), findsOneWidget);
      expect(find.byKey(const Key('splash_loading_bar')), findsOneWidget);
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('renders StartScreen with vector blueprint backdrop and branding', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: StartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PROJECT OWNER PORTAL'), findsOneWidget);
      expect(find.text('PLAN'), findsOneWidget);
      expect(find.text('BUILD'), findsOneWidget);
      expect(find.text('MANAGE'), findsOneWidget);
      expect(find.text('Verified Builders'), findsOneWidget);
      expect(find.text('Milestone QA'), findsOneWidget);
      expect(find.text('Clear Finance'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('renders LanguageSelectionScreen and updates Riverpod locale state', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: LanguageSelectionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Select Your Language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('தமிழ்'), findsOneWidget);
      expect(find.text('සිංහල'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Verify default locale is 'en'
      expect(container.read(localeNotifierProvider), 'en');

      // Select Tamil
      final tamilOption = find.byKey(const Key('lang_option_ta'));
      expect(tamilOption, findsOneWidget);
      await tester.tap(tamilOption);
      await tester.pumpAndSettle();

      // Verify locale changed to 'ta'
      expect(container.read(localeNotifierProvider), 'ta');

      // Select Sinhala
      final sinhalaOption = find.byKey(const Key('lang_option_si'));
      expect(sinhalaOption, findsOneWidget);
      await tester.tap(sinhalaOption);
      await tester.pumpAndSettle();

      // Verify locale changed to 'si'
      expect(container.read(localeNotifierProvider), 'si');
    });
  });
}
