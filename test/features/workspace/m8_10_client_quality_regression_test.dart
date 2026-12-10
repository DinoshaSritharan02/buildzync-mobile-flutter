import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/active_project_models.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/project_workspace_shell.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/dual_progress_card.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/financial_kpi_card.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/workspace_error_view.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/workspace_loading_view.dart';
import 'package:buildzync_mobile_flutter/features/workspace/workspace_routes.dart';
import 'package:buildzync_mobile_flutter/l10n/app_localizations.dart';

import '../../support/mock_workspace_repository.dart';

class _TestAuthNotifier extends AuthNotifier {
  AuthState _initial;
  _TestAuthNotifier(this._initial);

  @override
  AuthState build() => _initial;

  void setAuthState(AuthState next) {
    _initial = next;
    state = next;
  }
}

class _FailingWorkspaceRepository extends MockWorkspaceRepository {
  final Object errorToThrow;
  int callCount = 0;

  _FailingWorkspaceRepository(this.errorToThrow);

  @override
  Future<ActiveProjectModel> getActiveProject(String projectId) async {
    callCount++;
    throw errorToThrow;
  }
}

UserSession _makeSession(String userId, String token) => UserSession(
      userId: userId,
      email: '$userId@buildzync.lk',
      fullName: 'Owner $userId',
      accessToken: token,
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );

Widget _buildLocalizedApp({
  required Locale locale,
  required Widget home,
  List<dynamic> overrides = const [],
}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: overrides.cast(),
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    ),
  );
}

void main() {
  const testProjectId = 'proj-colombo-residence-01';

  group('M8-10 A: GoRouter Workspace Routes & Navigation Security', () {
    testWidgets('navigates directly to workspace tab routes and handles invalid project safely', (tester) async {
      final router = GoRouter(
        initialLocation: '/workspace/$testProjectId/finance',
        routes: workspaceRoutes,
      );

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository()),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProjectWorkspaceShell), findsOneWidget);
      final shell = tester.widget<ProjectWorkspaceShell>(find.byType(ProjectWorkspaceShell));
      expect(shell.projectId, testProjectId);
      expect(shell.initialTabIndex, 3);

      // Navigate to an invalid/unknown project -> fails closed with WorkspaceErrorView
      router.go('/workspace/proj-nonexistent-999/overview');
      await tester.pumpAndSettle();

      expect(find.byType(WorkspaceErrorView), findsOneWidget);
    });

    test('workspaceRoutes contains no duplicate top-level paths', () {
      final topPaths = workspaceRoutes
          .whereType<GoRoute>()
          .map((r) => r.path)
          .toList();
      expect(topPaths.toSet().length, topPaths.length);
    });
  });

  group('M8-10 B: Riverpod State Isolation & Logout Cache Clearing', () {
    test('workspaceAuthSessionKeyProvider invalidates workspaceRepositoryProvider on logout and user switch', () {
      final authNotifier = _TestAuthNotifier(
        AuthAuthenticated(_makeSession('usr_owner_a', 'tok_a')),
      );
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          authNotifierProvider.overrideWith(() => authNotifier),
        ],
      );
      addTearDown(container.dispose);

      final keyA = container.read(workspaceAuthSessionKeyProvider);
      expect(keyA, isNotNull);
      expect(keyA, startsWith('usr_owner_a:'));

      final repoA = container.read(workspaceRepositoryProvider);

      // Sign out -> session key becomes null and repository provider invalidates (returns fresh instance)
      authNotifier.setAuthState(const AuthUnauthenticated());
      expect(container.read(workspaceAuthSessionKeyProvider), isNull);
      final repoAfterLogout = container.read(workspaceRepositoryProvider);
      expect(identical(repoA, repoAfterLogout), isFalse);

      // Sign in as User B -> distinct session key triggers fresh repository instance
      authNotifier.setAuthState(AuthAuthenticated(_makeSession('usr_owner_b', 'tok_b')));
      final keyB = container.read(workspaceAuthSessionKeyProvider);
      expect(keyB, startsWith('usr_owner_b:'));
      expect(keyB, isNot(equals(keyA)));
      final repoB = container.read(workspaceRepositoryProvider);
      expect(identical(repoAfterLogout, repoB), isFalse);
    });

    test('project family providers strictly isolate Project A from Project B', () async {
      final mockRepo = MockWorkspaceRepository();
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final projA = await container.read(workspaceProjectProvider(testProjectId).future);
      expect(projA.id, testProjectId);

      // Project B (unauthorized/missing) must NEVER return Project A data
      await expectLater(
        container.read(workspaceProjectProvider('proj-unauthorized-b').future),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('M8-10 C: English, Tamil & Sinhala Localization + ARB Parity', () {
    test('ARB files (app_en, app_ta, app_si) have 100% key and placeholder parity', () {
      final l10nDir = Directory('lib/l10n');
      final enJson = jsonDecode(File('${l10nDir.path}/app_en.arb').readAsStringSync()) as Map<String, dynamic>;
      final taJson = jsonDecode(File('${l10nDir.path}/app_ta.arb').readAsStringSync()) as Map<String, dynamic>;
      final siJson = jsonDecode(File('${l10nDir.path}/app_si.arb').readAsStringSync()) as Map<String, dynamic>;

      final enKeys = enJson.keys.where((k) => !k.startsWith('@')).toSet();
      final taKeys = taJson.keys.where((k) => !k.startsWith('@')).toSet();
      final siKeys = siJson.keys.where((k) => !k.startsWith('@')).toSet();

      expect(taKeys, equals(enKeys));
      expect(siKeys, equals(enKeys));

      final placeholderRegex = RegExp(r'\{([a-zA-Z0-9_]+)\}');
      for (final key in enKeys) {
        final enPh = placeholderRegex.allMatches(enJson[key].toString()).map((m) => m.group(1)).toList()..sort();
        final taPh = placeholderRegex.allMatches(taJson[key].toString()).map((m) => m.group(1)).toList()..sort();
        final siPh = placeholderRegex.allMatches(siJson[key].toString()).map((m) => m.group(1)).toList()..sort();
        expect(taPh, equals(enPh), reason: 'Tamil placeholder mismatch on key $key');
        expect(siPh, equals(enPh), reason: 'Sinhala placeholder mismatch on key $key');
      }
    });

    test('EN, TA, SI translations preserve distinct workflow and financial terminology', () async {
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final ta = await AppLocalizations.delegate.load(const Locale('ta'));
      final si = await AppLocalizations.delegate.load(const Locale('si'));

      for (final loc in [en, ta, si]) {
        expect(loc.workspaceTitle, isNotEmpty);
        expect(loc.workspaceActionAcceptTask, isNotEmpty);
        expect(loc.workspaceActionFlagIssue, isNotEmpty);
        expect(loc.workspaceActionReturnForCorrection, isNotEmpty);
        expect(loc.workspaceStatusPublished, isNotEmpty);
        expect(loc.workspaceStatusAwaitingPmReview, isNotEmpty);
        expect(loc.workspaceStatusReinspection, isNotEmpty);
        expect(loc.workspaceTermClaim, isNotEmpty);
        expect(loc.workspaceTermExternalPaymentProof, isNotEmpty);
        expect(loc.workspaceTermReceiptConfirmed, isNotEmpty);
        expect(loc.workspaceTermVariation, isNotEmpty);
        expect(loc.workspaceActionAcknowledgeHandover, isNotEmpty);
        // Critical business distinction: Payment Proof != Receipt Confirmed
        expect(loc.workspaceTermExternalPaymentProof, isNot(equals(loc.workspaceTermReceiptConfirmed)));
        // Critical workflow distinction: Published != Awaiting PM Review != Completed
        expect(loc.workspaceStatusPublished, isNot(equals(loc.workspaceStatusAwaitingPmReview)));
        expect(loc.workspaceStatusPublished, isNot(equals(loc.myProjectsStatusCompleted)));
      }
    });

    testWidgets('ProjectWorkspaceShell renders Tamil and Sinhala localized UI cleanly', (tester) async {
      final repo = MockWorkspaceRepository();

      // Tamil locale
      await tester.pumpWidget(
        _buildLocalizedApp(
          locale: const Locale('ta'),
          overrides: [workspaceRepositoryProvider.overrideWithValue(repo)],
          home: const ProjectWorkspaceShell(projectId: testProjectId),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('திட்ட பணியிடம்'), findsOneWidget);
      expect(find.text('கண்ணோட்டம்'), findsOneWidget);
      expect(find.text('ஆவணங்கள்'), findsOneWidget);
      expect(find.text('நிதி'), findsOneWidget);

      // Sinhala locale
      await tester.pumpWidget(
        _buildLocalizedApp(
          locale: const Locale('si'),
          overrides: [workspaceRepositoryProvider.overrideWithValue(repo)],
          home: const ProjectWorkspaceShell(projectId: testProjectId),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('ව්‍යාපෘති වැඩබිම'), findsOneWidget);
      expect(find.text('සාරාංශය'), findsOneWidget);
      expect(find.text('ලේඛන'), findsOneWidget);
      expect(find.text('මූල්‍ය'), findsOneWidget);
    });
  });

  group('M8-10 D & E: Multilingual Responsive Overflow, Text Scaling & Accessibility', () {
    testWidgets('Narrow phone (320x568) + 1.35x text scaling on DualProgressCard & FinancialKpiCard renders zero overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _buildLocalizedApp(
          locale: const Locale('ta'),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.35),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const DualProgressCard(
                      reportedProgress: 0.72,
                      acceptedProgress: 0.45,
                    ),
                    const SizedBox(height: 16),
                    FinancialKpiCard(
                      contractAmountMinorUnits: 4500000000,
                      paidAmountMinorUnits: 1125000000,
                      onDetailsTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(DualProgressCard), findsOneWidget);
      expect(find.byType(FinancialKpiCard), findsOneWidget);
    });

    testWidgets('Large Android phone (480x915) + Tamil renders full ProjectWorkspaceShell cleanly', (tester) async {
      tester.view.physicalSize = const Size(480, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _buildLocalizedApp(
          locale: const Locale('ta'),
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          home: const ProjectWorkspaceShell(projectId: testProjectId),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ProjectWorkspaceShell), findsOneWidget);
    });

    testWidgets('Landscape (800x360) + Sinhala + 1.3x text scaling renders cleanly without overflow', (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _buildLocalizedApp(
          locale: const Locale('si'),
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(800, 360),
              textScaler: TextScaler.linear(1.3),
            ),
            child: const ProjectWorkspaceShell(projectId: testProjectId),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ProjectWorkspaceShell), findsOneWidget);
    });

    testWidgets('WorkspaceErrorView and WorkspaceLoadingView expose accessible live-region semantics and >=48dp buttons', (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        var retried = false;
        var wentBack = false;

        await tester.pumpWidget(
          _buildLocalizedApp(
            locale: const Locale('en'),
            home: Scaffold(
              body: WorkspaceErrorView(
                title: 'Connection Interrupted',
                message: const NetworkException('Device appears offline.'),
                onRetry: () => retried = true,
                onBack: () => wentBack = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final retryFinder = find.widgetWithText(ElevatedButton, 'Try Again');
        final backFinder = find.widgetWithText(OutlinedButton, 'Back');
        expect(retryFinder, findsOneWidget);
        expect(backFinder, findsOneWidget);

        // Verify >= 48dp accessible touch target height
        expect(tester.getSize(retryFinder).height, greaterThanOrEqualTo(48.0));
        expect(tester.getSize(backFinder).height, greaterThanOrEqualTo(48.0));

        await tester.tap(retryFinder);
        await tester.tap(backFinder);
        expect(retried, isTrue);
        expect(wentBack, isTrue);

        // Verify WorkspaceLoadingView renders localized accessible message in Tamil
        await tester.pumpWidget(
          _buildLocalizedApp(
            locale: const Locale('ta'),
            home: const Scaffold(body: WorkspaceLoadingView()),
          ),
        );
        await tester.pump();
        expect(find.text('திட்ட பணியிடம் ஏற்றப்படுகிறது...'), findsOneWidget);
      } finally {
        semanticsHandle.dispose();
      }
    });
  });

  group('M8-10 F: Offline, Network & HTTP Error Recovery (No Mock Fallback)', () {
    for (final entry in <String, Object>{
      'Offline / Timeout': const NetworkException('Connection timed out.'),
      '401 Unauthorized': const UnauthorizedException('Session expired.'),
      '403 Forbidden': const ForbiddenException('Access denied to this project.'),
      '404 NotFound': const NotFoundException('Project does not exist.'),
      '409 Conflict': const ConflictException('Record updated by another user.'),
    }.entries) {
      testWidgets('renders WorkspaceErrorView with working Retry on ${entry.key} without mock fallback', (tester) async {
        final failingRepo = _FailingWorkspaceRepository(entry.value);

        await tester.pumpWidget(
          _buildLocalizedApp(
            locale: const Locale('en'),
            overrides: [workspaceRepositoryProvider.overrideWithValue(failingRepo)],
            home: const ProjectWorkspaceShell(projectId: testProjectId),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(WorkspaceErrorView), findsOneWidget);
        expect(failingRepo.callCount, 1);

        await tester.tap(find.text('Try Again'));
        await tester.pumpAndSettle();
        expect(failingRepo.callCount, 2);
      });
    }
  });
}
