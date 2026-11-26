import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/fake_auth_repository.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/profile/data/profile_repository.dart';
import 'package:buildzync_mobile_flutter/features/profile/domain/user_profile.dart';
import 'package:buildzync_mobile_flutter/features/profile/presentation/owner_profile_screen.dart';
import 'package:buildzync_mobile_flutter/features/profile/presentation/providers/profile_providers.dart';

void main() {
  group('OwnerProfileScreen Widget Tests (M1-06 / OWN-SCR-033)', () {
    late FakeProfileRepository fakeProfileRepo;
    late FakeAuthRepository fakeAuthRepo;

    setUp(() {
      fakeProfileRepo = FakeProfileRepository(
        initialProfile: const UserProfile(
          userId: 'user-001',
          email: 'sunil.perera@buildzync.lk',
          name: 'Sunil Perera',
          phone: '+94771234567',
          district: 'Colombo',
          preferredLocale: 'en',
        ),
      );
      fakeAuthRepo = FakeAuthRepository();
    });

    Widget createWidgetUnderTest() {
      return ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
        ],
        child: const MaterialApp(
          home: OwnerProfileScreen(),
        ),
      );
    }

    testWidgets('renders Owner profile details and verification badge', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('Account & Profile'), findsOneWidget);
      expect(find.text('Sunil Perera'), findsAtLeastNWidgets(1));
      expect(find.text('sunil.perera@buildzync.lk'), findsAtLeastNWidgets(1));
      expect(find.text('Verified Project Owner'), findsOneWidget);
      expect(find.text('+94771234567'), findsOneWidget);
      expect(find.text('Colombo'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);
    });

    testWidgets('opens edit profile bottom sheet and updates name', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final editButton = find.text('Edit');
      expect(editButton, findsOneWidget);
      await tester.tap(editButton);
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile Details'), findsOneWidget);
      final nameField = find.widgetWithText(TextFormField, 'Full Name *');
      await tester.enterText(nameField, 'Sunil D. Perera');

      final saveButton = find.text('Save Changes');
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Sunil D. Perera'), findsAtLeastNWidgets(1));
      expect(find.text('Profile updated successfully.'), findsOneWidget);
    });

    testWidgets('sign out shows confirmation dialog and confirms sign-out', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      final signOutBtn = find.text('Sign Out');
      await tester.tap(signOutBtn);
      await tester.pumpAndSettle();

      expect(find.text('Are you sure you want to sign out of BuildZync?'), findsOneWidget);

      final confirmBtn = find.widgetWithText(TextButton, 'Sign Out');
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(fakeAuthRepo.currentSession, isNull);
    });

    testWidgets('shows sign out action even when profile load fails', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileNotifierProvider.overrideWith(_ErrorProfileNotifier.new),
            authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          ],
          child: const MaterialApp(
            home: OwnerProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Failed to load profile details'), findsOneWidget);
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dialog_btn_signout_confirm')));
      await tester.pumpAndSettle();

      expect(fakeAuthRepo.currentSession, isNull);
    });
  });
}

class _ErrorProfileNotifier extends ProfileNotifier {
  @override
  Future<UserProfile> build() => Future.error(Exception('Profile load failed'));
}
