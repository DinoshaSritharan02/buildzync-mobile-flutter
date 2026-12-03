import 'support/mock_workspace_repository.dart';
import 'support/fake_tender_repository.dart';
import 'package:buildzync_mobile_flutter/features/tenders/presentation/providers/tender_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'support/fake_profile_repository.dart';
import 'support/fake_ai_preaward_service.dart';
import 'support/fake_project_draft_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/app/app.dart';
import 'package:buildzync_mobile_flutter/app/routes/app_router.dart';
import 'package:buildzync_mobile_flutter/app/routes/route_paths.dart';
import 'support/fake_auth_repository.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/profile/presentation/providers/profile_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';

void main() {
  group('GoRouter & Protected Navigation Route Guard Tests (M1-06)', () {
    late FakeAuthRepository fakeAuthRepo;
    late FakeProfileRepository fakeProfileRepo;

    setUp(() {
      fakeAuthRepo = FakeAuthRepository();
      fakeProfileRepo = FakeProfileRepository();
    });

    testWidgets('unauthenticated user navigates from Splash -> LanguageSelection -> WelcomeScreen -> AuthScreen', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuthRepo),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          ],
          child: const BuildZyncApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Splash loading finishes onto Language Selection Screen
      expect(find.text('Select Your Language'), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn_language_continue')));
      await tester.pumpAndSettle();

      expect(find.text('PROJECT OWNER MOBILE WORKSPACE'), findsOneWidget);

      final getStartedBtn = find.text('Get Started (Sign In / Register)');
      expect(getStartedBtn, findsOneWidget);
      await tester.tap(getStartedBtn);
      await tester.pumpAndSettle();

      // Verify AuthScreen is pushed
      expect(find.text('Sign In / Register'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Sign In with Email'), findsOneWidget);
    });

    testWidgets('unauthenticated user attempting to access /projects is redirected to /auth', (tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
          tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
          workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository()),
          ownerProjectsProvider.overrideWith((_) async => [
                await MockWorkspaceRepository().getActiveProject('proj-colombo-residence-01'),
              ]),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Attempt to access protected route
      router.go(RoutePaths.myProjects);
      await tester.pumpAndSettle();

      // Should be redirected to /auth
      expect(find.text('Sign In / Register'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    });

    testWidgets('unauthenticated user attempting to access Dev6 workspace is redirected to /auth', (tester) async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
          tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
          workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository()),
          ownerProjectsProvider.overrideWith((_) async => [
                await MockWorkspaceRepository().getActiveProject('proj-colombo-residence-01'),
              ]),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Attempt to access Dev6 workspace route directly without auth
      router.go(RoutePaths.workspace.replaceFirst(':projectId', 'proj-colombo-residence-01'));
      await tester.pumpAndSettle();

      // Verification: Guard intercepted and redirected to AuthScreen
      expect(find.text('Sign In / Register'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    });

    testWidgets('user in AuthOnboardingRequired state is redirected to /onboarding', (tester) async {
      fakeAuthRepo.simulateNewUser = true;
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
          tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
          workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository()),
          ownerProjectsProvider.overrideWith((_) async => [
                await MockWorkspaceRepository().getActiveProject('proj-colombo-residence-01'),
              ]),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initiate Google sign in resulting in onboarding required
      await container.read(authNotifierProvider.notifier).signInWithGoogle();
      await tester.pumpAndSettle();

      // Should be redirected to Owner Onboarding Screen
      expect(find.text('Complete Profile'), findsOneWidget);
      expect(find.text('Verified Google Identity'), findsOneWidget);
      expect(find.text('Complete Onboarding'), findsOneWidget);
    });

    testWidgets('authenticated user can access My Projects and Dev6 Workspace', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final authenticatedSession = UserSession(
        userId: 'owner-authenticated-01',
        email: 'authenticated.owner@buildzync.lk',
        fullName: 'Sunil Perera',
        accessToken: 'bz_valid_jwt_mock',
        expiresAt: DateTime.now().add(const Duration(hours: 4)),
      );
      fakeAuthRepo.currentSession = authenticatedSession;

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
          tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
          workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository()),
          ownerProjectsProvider.overrideWith((_) async => [
                await MockWorkspaceRepository().getActiveProject('proj-colombo-residence-01'),
              ]),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await container.read(authNotifierProvider.notifier).restoreSession();
      await tester.pumpAndSettle();

      // Navigate to My Projects
      router.go(RoutePaths.myProjects);
      await tester.pumpAndSettle();

      expect(find.text('My Projects'), findsOneWidget);
      expect(find.text('Active (1)'), findsOneWidget);

      // Navigate to Dev6 workspace
      router.go(RoutePaths.workspace.replaceFirst(':projectId', 'proj-colombo-residence-01'));
      await tester.pumpAndSettle();

      // Verify Dev6 Project Workspace Shell loaded
      expect(find.text('Modern 3-Story Luxury Residence'), findsOneWidget);
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Progress'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Finance'), findsOneWidget);
      expect(find.text('Actions'), findsOneWidget);
    });

    testWidgets('sign out immediately redirects user away from protected workspace', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final authenticatedSession = UserSession(
        userId: 'owner-authenticated-01',
        email: 'authenticated.owner@buildzync.lk',
        fullName: 'Sunil Perera',
        accessToken: 'bz_valid_jwt_mock',
        expiresAt: DateTime.now().add(const Duration(hours: 4)),
      );
      fakeAuthRepo.currentSession = authenticatedSession;

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeAuthRepo),
          profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
          tenderRepositoryProvider.overrideWith((_) => FakeTenderRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
          workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository()),
          ownerProjectsProvider.overrideWith((_) async => [
                await MockWorkspaceRepository().getActiveProject('proj-colombo-residence-01'),
              ]),
        ],
      );
      addTearDown(container.dispose);

      final router = container.read(routerProvider);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );
      await container.read(authNotifierProvider.notifier).restoreSession();
      await tester.pumpAndSettle();

      router.go(RoutePaths.myProjects);
      await tester.pumpAndSettle();
      expect(find.text('My Projects'), findsOneWidget);

      // Sign out
      await container.read(authNotifierProvider.notifier).signOut();
      await tester.pumpAndSettle();

      // User must be ejected to auth screen
      expect(find.text('Sign In / Register'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
    });
  });
}
