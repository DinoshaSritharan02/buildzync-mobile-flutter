import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/auth/data/fake_auth_repository.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/auth_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';

void main() {
  group('AuthScreen Widget Tests (M1-06 / OWN-SCR-004)', () {
    late FakeAuthRepository fakeRepo;

    setUp(() {
      fakeRepo = FakeAuthRepository();
    });

    Widget createWidgetUnderTest() {
      return ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
        ],
        child: const MaterialApp(
          home: AuthScreen(),
        ),
      ); 
    }

    testWidgets('renders Google sign-in button and email/password fields', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('Welcome to BuildZync'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In with Email'), findsOneWidget);
      expect(find.text('Explore Contractors as Guest'), findsOneWidget);
    });

    testWidgets('triggers Google sign-in on tap and shows loading state', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final completer = Completer<AuthState>();
      fakeRepo.pendingAuthCompleter = completer;

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final googleButton = find.text('Continue with Google');
      await tester.tap(googleButton);
      await tester.pump();

      // Check authenticating spinner / text
      expect(find.text('Authenticating with Google...'), findsOneWidget);

      // Complete the pending auth
      completer.complete(
        AuthAuthenticated(
          UserSession(
            userId: 'user-01',
            email: 'test@example.com',
            fullName: 'Test User',
            accessToken: 'token',
            expiresAt: DateTime(2030),
          ),
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('displays error container when Google auth is cancelled', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      fakeRepo.simulateCancel = true;
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final googleButton = find.text('Continue with Google');
      await tester.tap(googleButton);
      await tester.pumpAndSettle();

      expect(find.text('Google Sign-In Cancelled'), findsOneWidget);
      expect(find.text('User closed the Google account selection dialog.'), findsOneWidget);

      // Dismiss error
      final closeBtn = find.byIcon(Icons.close);
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      expect(find.text('Google Sign-In Cancelled'), findsNothing);
    });

    testWidgets('validates email & password input before submission', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final emailSignInBtn = find.text('Sign In with Email');
      await tester.tap(emailSignInBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);

      // Enter invalid email and short password
      final emailField = find.widgetWithText(TextFormField, 'Email Address');
      final passField = find.widgetWithText(TextFormField, 'Password');

      await tester.enterText(emailField, 'not-an-email');
      await tester.enterText(passField, '123');
      await tester.tap(emailSignInBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    });
  });
}
