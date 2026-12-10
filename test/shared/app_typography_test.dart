import 'package:buildzync_mobile_flutter/features/profile/domain/user_profile.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/screens/create_project_finance_screen.dart';
import '../support/fake_profile_repository.dart';
import '../support/fake_project_draft_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_auth_repository.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/auth_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/language_selection_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/owner_onboarding_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/start_screen.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/welcome_screen.dart';
import 'package:buildzync_mobile_flutter/features/profile/presentation/owner_profile_screen.dart';
import 'package:buildzync_mobile_flutter/features/profile/presentation/providers/profile_providers.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_theme.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_tokens.dart';
import 'package:buildzync_mobile_flutter/shared/theme/app_typography.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/buildzync_button.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/bz_app_bar.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/bz_button.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/dual_progress_bar.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/google_sign_in_button.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/status_badge.dart';

void main() {
  group('AppTypography Design System Tests', () {
    test('verifies centralized font size tokens conform to approved standards', () {
      expect(AppTypography.fontFamily, 'Inter');
      expect(AppTypography.fontFamilyFallback, containsAll(['Noto Sans Tamil', 'Noto Sans Sinhala']));

      // Headings & Titles
      expect(AppTypography.fontSizeDisplay, 32.0);
      expect(AppTypography.fontSizeMainHeading, 25.0);
      expect(AppTypography.fontSizeSectionHeading, 20.0);
      expect(AppTypography.fontSizeCardTitle, 17.5);

      // Body & Inputs
      expect(AppTypography.fontSizePrimaryBody, 15.5);
      expect(AppTypography.fontSizeSecondaryBody, 14.5);
      expect(AppTypography.fontSizeButton, 15.5);
      expect(AppTypography.fontSizeInput, 15.5);
      expect(AppTypography.fontSizeFormLabel, 14.5);

      // Navigation & Captions
      expect(AppTypography.fontSizeNavigation, 13.5);
      expect(AppTypography.fontSizeCaption, 13.0);
      expect(AppTypography.fontSizeBadge, 12.5);
      expect(AppTypography.fontSizeMicro, 12.0);
    });

    test('verifies AppTokens exposes typography size constants matching AppTypography', () {
      expect(AppTokens.fontSizeDisplay, AppTypography.fontSizeDisplay);
      expect(AppTokens.fontSizeMainHeading, AppTypography.fontSizeMainHeading);
      expect(AppTokens.fontSizeSectionHeading, AppTypography.fontSizeSectionHeading);
      expect(AppTokens.fontSizeCardTitle, AppTypography.fontSizeCardTitle);
      expect(AppTokens.fontSizePrimaryBody, AppTypography.fontSizePrimaryBody);
      expect(AppTokens.fontSizeSecondaryBody, AppTypography.fontSizeSecondaryBody);
      expect(AppTokens.fontSizeButton, AppTypography.fontSizeButton);
      expect(AppTokens.fontSizeInput, AppTypography.fontSizeInput);
      expect(AppTokens.fontSizeFormLabel, AppTypography.fontSizeFormLabel);
      expect(AppTokens.fontSizeNavigation, AppTypography.fontSizeNavigation);
      expect(AppTokens.fontSizeCaption, AppTypography.fontSizeCaption);
      expect(AppTokens.fontSizeBadge, AppTypography.fontSizeBadge);
      expect(AppTokens.fontSizeMicro, AppTypography.fontSizeMicro);
    });

    test('verifies ThemeData applies AppTypography and complete TextTheme hierarchy', () {
      final theme = AppTheme.light;

      // TextTheme hierarchy checks
      final textTheme = theme.textTheme;
      expect(textTheme.bodyLarge?.fontFamily, 'Inter');
      expect(textTheme.bodyLarge?.fontFamilyFallback, containsAll(['Noto Sans Tamil', 'Noto Sans Sinhala']));
      expect(textTheme.headlineLarge?.fontSize, 32.0);
      expect(textTheme.headlineSmall?.fontSize, 25.0);
      expect(textTheme.titleLarge?.fontSize, 20.0);
      expect(textTheme.titleMedium?.fontSize, 17.5);
      expect(textTheme.titleSmall?.fontSize, 15.5);
      expect(textTheme.bodyLarge?.fontSize, 15.5);
      expect(textTheme.bodyMedium?.fontSize, 14.5);
      expect(textTheme.bodySmall?.fontSize, 13.0);
      expect(textTheme.labelLarge?.fontSize, 15.5);
      expect(textTheme.labelMedium?.fontSize, 14.5);
      expect(textTheme.labelSmall?.fontSize, 12.5);

      // AppBar theme title check
      expect(theme.appBarTheme.titleTextStyle?.fontSize, 20.0);

      // Button styles
      expect(theme.elevatedButtonTheme.style?.textStyle?.resolve({})?.fontSize, 15.5);
      expect(theme.outlinedButtonTheme.style?.textStyle?.resolve({})?.fontSize, 15.5);
    });
  });

  group('Shared Widgets Typography Rendering Tests', () {
    testWidgets('BzAppBar renders title with revised section heading size', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            appBar: BzAppBar(title: 'Active Projects'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFinder = find.text('Active Projects');
      expect(textFinder, findsOneWidget);

      final textWidget = tester.widget<Text>(textFinder);
      expect(textWidget.style?.fontSize, 20.0);
    });

    testWidgets('BzButton renders with buttonLabel font size (15.5 sp)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: BzButton(
              label: 'Submit Bid',
              onPressed: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textWidget = tester.widget<Text>(find.text('Submit Bid'));
      expect(textWidget.style?.fontSize, 15.5);
    });

    testWidgets('BuildZyncButton renders with buttonLabel font size (15.5 sp)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: BuildZyncButton(
              text: 'Explore Contractors',
              onPressed: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textWidget = tester.widget<Text>(find.text('Explore Contractors'));
      expect(textWidget.style?.fontSize, 15.5);
    });

    testWidgets('GoogleSignInButton renders with buttonLabel font size (15.5 sp)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: GoogleSignInButton(
              onPressed: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textWidget = tester.widget<Text>(find.text('Continue with Google'));
      expect(textWidget.style?.fontSize, 15.5);
    });

    testWidgets('StatusBadge renders with badge font size (12.5 sp)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: StatusBadge(status: 'ACTIVE'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textWidget = tester.widget<Text>(find.text('Active'));
      expect(textWidget.style?.fontSize, 12.5);
    });

    testWidgets('DualProgressBar renders legend with caption font size (13.0 sp)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: DualProgressBar(
              reportedProgress: 0.65,
              acceptedProgress: 0.50,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final reportedLabel = tester.widget<Text>(find.text('Reported: '));
      expect(reportedLabel.style?.fontSize, 13.0);
    });
  });

  group('Mobile Viewport & Viva Projector Responsiveness Tests', () {
    const mobile360 = Size(360, 640);
    const mobile393 = Size(393, 852);
    const mobile430 = Size(430, 932);

    testWidgets('StartScreen renders without overflow on narrow 360dp mobile screen', (tester) async {
      tester.view.physicalSize = mobile360;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const StartScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('LanguageSelectionScreen renders cleanly on 393dp screen with Sinhala & Tamil', (tester) async {
      tester.view.physicalSize = mobile393;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LanguageSelectionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Select Your Language'), findsOneWidget);
      expect(find.text('தமிழ்'), findsOneWidget);
      expect(find.text('සිංහල'), findsOneWidget);
    });

    testWidgets('WelcomeScreen renders comfortably on 430dp large mobile display', (tester) async {
      tester.view.physicalSize = mobile430;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: const WelcomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Explore Contractors'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
    });

    testWidgets('AuthScreen supports 1.2x accessibility text scaling without overflow', (tester) async {
      tester.view.physicalSize = mobile393;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeRepo = FakeAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: MediaQuery(
              data: const MediaQueryData(
                size: mobile393,
                textScaler: TextScaler.linear(1.2),
              ),
              child: const AuthScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Welcome to BuildZync'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    });

    testWidgets('OwnerOnboardingScreen renders with enlarged form labels and trilingual chips', (tester) async {
      tester.view.physicalSize = mobile393;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeRepo = FakeAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const OwnerOnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Welcome to BuildZync!'), findsOneWidget);
      expect(find.text('Verified Google Identity'), findsOneWidget);
      expect(find.text('Preferred Language'), findsOneWidget);
    });

    testWidgets('OwnerProfileScreen renders with revised section headings and avatar initials', (tester) async {
      tester.view.physicalSize = mobile393;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeAuthRepo = FakeAuthRepository();
      fakeAuthRepo.currentSession = UserSession(
        userId: 'owner-test-01',
        email: 'thanuravi2006@gmail.com',
        fullName: 'Thanusika Ravithas',
        accessToken: 'bz_mock_token',
        expiresAt: DateTime.now().add(const Duration(hours: 4)),
      );

      final fakeProfileRepo = FakeProfileRepository(
        initialProfile: const UserProfile(
          userId: 'owner-test-01',
          email: 'thanuravi2006@gmail.com',
          name: 'Sunil Perera',
          phone: '+94771234567',
          district: 'Colombo',
          preferredLocale: 'en',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuthRepo),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const OwnerProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Account & Settings'), findsOneWidget);
      expect(find.text('Sunil Perera'), findsAtLeastNWidgets(1));
      expect(find.text('Verified Project Owner'), findsOneWidget);
    });

    testWidgets(
      'CreateProjectFinanceScreen maintains uniform form label typography across all fields',
      (tester) async {
        tester.view.physicalSize = const Size(393, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              projectDraftRepositoryProvider.overrideWith(
                (_) => FakeProjectDraftRepository(seedInitialData: true),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const CreateProjectFinanceScreen(
                projectId: 'draft_colombo_villa_01',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        for (final label in [
          'Owner Target Budget (LKR) *',
          'Target Ground-Breaking Date *',
          'Requested Handover Duration (Months) *',
          'Disclose budget to bidders?',
        ]) {
          final widget = tester.widget<Text>(find.text(label));
          expect(
            widget.style?.fontSize,
            AppTypography.fontSizeFormLabel,
            reason: 'Label "$label" should match AppTypography.fontSizeFormLabel',
          );
          expect(
            widget.style?.color,
            AppTokens.navyDark,
            reason: 'Label "$label" should use AppTokens.navyDark',
          );
        }
      },
    );
  });
}
