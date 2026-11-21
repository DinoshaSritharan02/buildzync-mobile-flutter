import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/fake_auth_repository.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/owner_onboarding_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';

void main() {
  group('Owner Onboarding Form Widget Tests (M1-06 / OWN-SCR-003)', () {
    late FakeAuthRepository fakeRepo;

    setUp(() {
      fakeRepo = FakeAuthRepository(simulateNewUser: true);
    });

    Widget createWidgetUnderTest() {
      return ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(
          home: OwnerOnboardingScreen(),
        ),
      );
    }

    testWidgets('renders onboarding form with initial fields and verified email', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('Complete Profile'), findsOneWidget);
      expect(find.text('Welcome to BuildZync!'), findsOneWidget);
      expect(find.text('Verified Google Identity'), findsOneWidget);
      expect(find.text('Full Name *'), findsOneWidget);
      expect(find.text('Mobile Phone Number *'), findsOneWidget);
      expect(find.text('Construction District *'), findsOneWidget);
      expect(find.text('Preferred Language'), findsOneWidget);
      expect(find.text('Complete Onboarding'), findsOneWidget);
    });

    testWidgets('rejects submission when mandatory fields and consent are missing', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Clear the name controller
      final nameField = find.widgetWithText(TextFormField, 'Full Name *');
      await tester.enterText(nameField, '');

      // Tap Complete Onboarding
      final submitButton = find.text('Complete Onboarding');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Verify validation error messages
      expect(find.text('Full Name is required'), findsOneWidget);
      expect(find.text('Mobile phone number is required'), findsOneWidget);
      expect(find.text('You must agree to the platform terms to continue.'), findsOneWidget);
    });

    testWidgets('validates Sri Lankan mobile phone number formatting', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final phoneField = find.widgetWithText(TextFormField, 'Mobile Phone Number *');
      final submitButton = find.text('Complete Onboarding');

      // Invalid format
      await tester.enterText(phoneField, '12345');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter a valid Sri Lankan mobile number (e.g. +94771234567)'),
        findsOneWidget,
      );

      // Valid format (+94771234567)
      await tester.enterText(phoneField, '+94771234567');
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter a valid Sri Lankan mobile number (e.g. +94771234567)'),
        findsNothing,
      );
    });

    testWidgets('submits complete form with consent and transitions state', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final nameField = find.widgetWithText(TextFormField, 'Full Name *');
      final phoneField = find.widgetWithText(TextFormField, 'Mobile Phone Number *');
      final consentCheckbox = find.byType(Checkbox);
      final submitButton = find.text('Complete Onboarding');

      await tester.enterText(nameField, 'Mahinda Rajapaksa');
      await tester.enterText(phoneField, '+94712345678');
      await tester.tap(consentCheckbox);
      await tester.pumpAndSettle();

      await tester.tap(submitButton);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();

      expect(find.text('You must agree to the platform terms to continue.'), findsNothing);
      expect(find.text('Full Name is required'), findsNothing);
      expect(find.text('Mobile phone number is required'), findsNothing);
    });
  });
}
