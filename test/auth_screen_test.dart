import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_auth_repository.dart';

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
        overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
        child: const MaterialApp(home: AuthScreen()),
      );
    }

    testWidgets('renders Google sign-in button and email/password fields', (
      tester,
    ) async {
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

    testWidgets('triggers Google sign-in on tap and shows loading state', (
      tester,
    ) async {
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

      // Check authenticating spinner / contextual message
      expect(find.text('Connecting to Google...'), findsOneWidget);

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

    testWidgets('displays error container when Google auth is cancelled', (
      tester,
    ) async {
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
      expect(
        find.text('User closed the Google account selection dialog.'),
        findsOneWidget,
      );

      // Dismiss error
      final closeBtn = find.byIcon(Icons.close);
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      expect(find.text('Google Sign-In Cancelled'), findsNothing);
    });

    testWidgets('validates email & password input before submission', (
      tester,
    ) async {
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
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
    });

    testWidgets('shows a short message for invalid login credentials', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      fakeRepo.simulateInvalidCredentials = true;
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('input_auth_email')),
        'owner@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('input_auth_password')),
        'WrongPass123',
      );
      await tester.tap(find.byKey(const Key('btn_email_signin')));
      await tester.pumpAndSettle();

      expect(find.text('Email or password is incorrect.'), findsOneWidget);
      expect(find.text('Invalid email or password provided.'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'supports Owner email registration -> OTP mode and Forgot password flow',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.pumpAndSettle();

        // Switch to Create Account
        await tester.tap(find.text('Create Account'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Full Name'),
          'Charan Perera',
        );
        await tester.enterText(
          find.byKey(const Key('input_auth_email')),
          'charan@buildzync.lk',
        );
        await tester.enterText(
          find.byKey(const Key('input_auth_password')),
          'OwnerPass123!',
        );
        await tester.tap(find.byKey(const Key('btn_email_signin')));
        await tester.pumpAndSettle();

        expect(
          find.text('Only @gmail.com email addresses are allowed'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const Key('input_auth_email')),
          'charan.perera@gmail.com',
        );
        await tester.tap(find.byKey(const Key('btn_email_signin')));
        await tester.pumpAndSettle();

        expect(find.text('Verify Your Email'), findsOneWidget);
        expect(find.byKey(const Key('input_auth_otp')), findsOneWidget);

        // Navigate back to Sign In and open Forgot password
        await tester.tap(find.text('Back to Sign In'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn_forgot_password')));
        await tester.pumpAndSettle();

        expect(find.text('Reset Password'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('input_recovery_email')),
          'charan@buildzync.lk',
        );
        await tester.tap(find.byKey(const Key('btn_send_recovery_code')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('input_recovery_code')), findsOneWidget);
        expect(
          find.byKey(const Key('input_recovery_new_password')),
          findsOneWidget,
        );
      },
    );
  });
}
