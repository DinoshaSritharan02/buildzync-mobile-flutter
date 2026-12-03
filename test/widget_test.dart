import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:buildzync_mobile_flutter/app/app.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/language_selection_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/splash_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/welcome_screen.dart';

void main() {
  testWidgets(
    'BuildZync App launches on Logo-only SplashScreen, transitions to LanguageSelectionScreen, then WelcomeScreen',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: BuildZyncApp(),
        ),
      );

      // 1. Immediately renders Logo-only Splash Screen (no text clutter)
      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byKey(const Key('splash_logo')), findsOneWidget);
      expect(find.byKey(const Key('splash_loading_bar')), findsOneWidget);
      expect(find.byType(Text), findsNothing);

      // 2. After loading animation completes, transitions to Language Selection Screen
      await tester.pumpAndSettle();
      expect(find.byType(LanguageSelectionScreen), findsOneWidget);
      expect(find.text('Select Your Language'), findsOneWidget);

      // 3. Continuing from Language Selection enters Welcome Screen
      await tester.tap(find.byKey(const Key('btn_language_continue')));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text('PROJECT OWNER MOBILE WORKSPACE'), findsOneWidget);
      expect(find.text('Explore Contractors'), findsOneWidget);
      expect(find.text('Get Started (Sign In / Register)'), findsOneWidget);
    },
  );
}
