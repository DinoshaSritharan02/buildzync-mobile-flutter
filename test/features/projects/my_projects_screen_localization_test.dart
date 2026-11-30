import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:buildzync_mobile_flutter/app/routes/route_paths.dart';
import 'package:buildzync_mobile_flutter/core/localization/locale_provider.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/auth_state.dart';
import 'package:buildzync_mobile_flutter/features/auth/domain/user_session.dart';
import 'package:buildzync_mobile_flutter/features/auth/presentation/providers/auth_providers.dart';
import 'package:buildzync_mobile_flutter/features/projects/data/repositories/i_project_draft_repository.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/project_draft.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/my_projects_screen.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/active_project_models.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/l10n/app_localizations.dart';

class _StubAuthNotifier extends AuthNotifier {
  final AuthState _initialState;

  _StubAuthNotifier(this._initialState);

  @override
  AuthState build() => _initialState;
}

class _FailingDraftRepository implements IProjectDraftRepository {
  @override
  Future<void> deleteDraft(String id) async {}

  @override
  Future<ProjectDraft?> getDraftById(String id) async => null;

  @override
  Future<List<ProjectDraft>> getDrafts() async {
    throw Exception('Draft service unavailable');
  }

  @override
  Future<ProjectDraft> saveDraft(ProjectDraft draft) async {
    throw UnimplementedError();
  }
}

class _StaticDraftRepository implements IProjectDraftRepository {
  final List<ProjectDraft> drafts;

  _StaticDraftRepository(this.drafts);

  @override
  Future<void> deleteDraft(String id) async {}

  @override
  Future<ProjectDraft?> getDraftById(String id) async {
    for (final d in drafts) {
      if (d.id == id) return d;
    }
    return null;
  }

  @override
  Future<List<ProjectDraft>> getDrafts() async => drafts;

  @override
  Future<ProjectDraft> saveDraft(ProjectDraft draft) async => draft;
}

void main() {
  final testSession = UserSession(
    userId: 'user_owner_1',
    email: 'owner@buildzync.lk',
    fullName: 'Nimal Perera',
    preferredLanguage: 'en',
    accessToken: 'test-token',
    expiresAt: DateTime.now().add(const Duration(hours: 2)),
  );

  final sampleActiveProject = ActiveProjectModel(
    id: 'prj_colombo_01',
    title: 'Colombo Luxury Villa',
    siteLocation: 'Colombo 07',
    contractorName: 'LankaCrest Builders',
    contractorGrade: 'C2',
    status: 'ACTIVE',
    contractAmountMinorUnits: 4500000000,
    claimedAmountMinorUnits: 1500000000,
    paidAmountMinorUnits: 1200000000,
    reportedProgress: 0.45,
    acceptedProgress: 0.40,
    startDate: DateTime(2026, 1, 10),
    targetCompletionDate: DateTime(2026, 12, 20),
    milestones: const [],
  );

  final sampleUntitledDraft = ProjectDraft(
    id: 'draft_01',
    title: '',
    district: 'Galle',
    detailedLocation: 'Unawatuna Road',
    estimatedAreaSqFt: 2200,
    buildingType: 'Villa',
    finishTier: 'Standard',
    scopeDescription: '',
    budgetMinorUnits: 2450000000,
    durationMonths: 12,
    createdAt: DateTime(2026, 11, 1),
    updatedAt: DateTime(2026, 11, 2),
  );

  Widget buildHarness(ProviderContainer container, GoRouter router) {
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
      initialLocation: RoutePaths.myProjects,
      routes: [
        GoRoute(
          path: RoutePaths.myProjects,
          builder: (context, state) => const MyProjectsScreen(),
        ),
        GoRoute(
          path: RoutePaths.projectDraftReadiness,
          builder: (context, state) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Back to My Projects'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: RoutePaths.projectIntakeBasic,
          builder: (context, state) => const Scaffold(body: Text('ROUTE:INTAKE_BASIC')),
        ),
        GoRoute(
          path: RoutePaths.auth,
          builder: (context, state) => const Scaffold(body: Text('ROUTE:AUTH')),
        ),
        GoRoute(
          path: RoutePaths.contractorDirectory,
          builder: (context, state) => const Scaffold(body: Text('ROUTE:CONTRACTORS')),
        ),
        GoRoute(
          path: RoutePaths.workspace,
          builder: (context, state) => const Scaffold(body: Text('ROUTE:WORKSPACE')),
        ),
      ],
    );
  }

  group('MyProjectsScreen Trilingual Localization (M8-10)', () {
    testWidgets('updates MyProjectsScreen header, tabs, active card, and draft card across en, ta, and si without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer(
        overrides: [
          authNotifierProvider.overrideWith(
            () => _StubAuthNotifier(AuthAuthenticated(testSession)),
          ),
          ownerProjectsProvider.overrideWith((ref) async => [sampleActiveProject]),
          projectDraftRepositoryProvider.overrideWithValue(
            _StaticDraftRepository([sampleUntitledDraft]),
          ),
        ],
      );
      addTearDown(container.dispose);

      final router = createTestRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(buildHarness(container, router));
      await tester.pumpAndSettle();

      // English default
      expect(find.text('PORTFOLIO DASHBOARD'), findsOneWidget);
      expect(find.text('My Projects'), findsOneWidget);
      expect(find.text('New Project'), findsOneWidget);
      expect(find.text('Active (1)'), findsOneWidget);
      expect(find.text('Direct Requests (0)'), findsOneWidget);
      expect(find.text('Tendering (0)'), findsOneWidget);
      expect(find.text('Drafts (1)'), findsOneWidget);
      expect(find.text('Done (0)'), findsOneWidget);
      expect(find.text('Colombo Luxury Villa'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Colombo 07 · Villa'), findsOneWidget);
      expect(find.text('LankaCrest Builders (C2)'), findsOneWidget);
      expect(find.text('Open Workspace'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch to Tamil dynamically without app restart
      container.read(localeNotifierProvider.notifier).setLocale('ta');
      await tester.pumpAndSettle();

      expect(find.text('திட்டத் தொகுப்பு முகப்பு'), findsOneWidget);
      expect(find.text('எனது திட்டங்கள்'), findsOneWidget);
      expect(find.text('புதிய திட்டம்'), findsOneWidget);
      expect(find.text('செயலில் (1)'), findsOneWidget);
      expect(find.text('நேரடி கோரிக்கைகள் (0)'), findsOneWidget);
      expect(find.text('டெண்டர் (0)'), findsOneWidget);
      expect(find.text('வரைவுகள் (1)'), findsOneWidget);
      expect(find.text('முடிந்தவை (0)'), findsOneWidget);
      expect(find.text('செயலில்'), findsOneWidget);
      expect(find.text('Colombo 07 · வில்லா'), findsOneWidget);
      expect(find.text('பணியிடம் திற'), findsOneWidget);
      // Domain / user-entered fields remain untouched
      expect(find.text('Colombo Luxury Villa'), findsOneWidget);
      expect(find.text('LankaCrest Builders (C2)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Open Drafts tab in Tamil & verify LKR formatting + overflow safety
      await tester.ensureVisible(find.text('வரைவுகள் (1)'));
      await tester.tap(find.text('வரைவுகள் (1)'));
      await tester.pumpAndSettle();

      expect(find.text('பெயரிடப்படாத வரைவு திட்டம்'), findsOneWidget);
      expect(find.text('வரைவு'), findsOneWidget);
      expect(
        find.text('இலக்கு பட்ஜெட்: LKR 24,500,000.00 · காலம்: 12 மாதங்கள்'),
        findsOneWidget,
      );
      expect(find.text('மதிப்பீடு: LKR 24,500,000.00'), findsOneWidget);
      expect(find.text('திருத்து'), findsOneWidget);
      expect(find.text('அமைப்பைத் தொடரவும்'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch to Sinhala dynamically without app restart
      container.read(localeNotifierProvider.notifier).setLocale('si');
      await tester.pumpAndSettle();

      expect(find.text('ව්‍යාපෘති කළමනාකරණ පුවරුව'), findsOneWidget);
      expect(find.text('මගේ ව්‍යාපෘති'), findsOneWidget);
      expect(find.text('නව ව්‍යාපෘතිය'), findsOneWidget);
      expect(find.text('සක්‍රීය (1)'), findsOneWidget);
      expect(find.text('සෘජු ඉල්ලීම් (0)'), findsOneWidget);
      expect(find.text('ටෙන්ඩර් (0)'), findsOneWidget);
      expect(find.text('කෙටුම්පත් (1)'), findsOneWidget);
      expect(find.text('නිම කළ (0)'), findsOneWidget);
      expect(find.text('නම් නොකළ කෙටුම්පත් ව්‍යාපෘතිය'), findsOneWidget);
      expect(find.text('කෙටුම්පත'), findsOneWidget);
      expect(
        find.text('ඉලක්ක අයවැය: LKR 24,500,000.00 · කාලසීමාව: මාස 12'),
        findsOneWidget,
      );
      expect(find.text('ඇස්තමේන්තුව: LKR 24,500,000.00'), findsOneWidget);
      expect(find.text('සංස්කරණය'), findsOneWidget);
      expect(find.text('සැකසුම ඉදිරියට'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Navigate to Project Details / Readiness and pop back: locale stays Sinhala
      await tester.tap(find.text('නම් නොකළ කෙටුම්පත් ව්‍යාපෘතිය'));
      await tester.pumpAndSettle();
      expect(find.text('Back to My Projects'), findsOneWidget);

      await tester.tap(find.text('Back to My Projects'));
      await tester.pumpAndSettle();
      expect(find.text('මගේ ව්‍යාපෘති'), findsOneWidget);
      expect(container.read(localeNotifierProvider), equals('si'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('translates guest gate, empty states, and draft error view in ta and si',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // 1. Guest gate verification in Tamil & Sinhala
      final guestContainer = ProviderContainer(
        overrides: [
          authNotifierProvider.overrideWith(
            () => _StubAuthNotifier(const AuthUnauthenticated()),
          ),
        ],
      );
      addTearDown(guestContainer.dispose);
      final guestRouter = createTestRouter();
      addTearDown(guestRouter.dispose);

      await tester.pumpWidget(buildHarness(guestContainer, guestRouter));
      await tester.pumpAndSettle();

      guestContainer.read(localeNotifierProvider.notifier).setLocale('ta');
      await tester.pumpAndSettle();
      expect(find.text('உங்கள் திட்டங்களைப் பார்க்க உள்நுழையவும்'), findsOneWidget);
      expect(find.text('உங்கள் கணக்கில் உள்நுழையவும்'), findsOneWidget);
      expect(find.text('இலவச கணக்கை உருவாக்கவும்'), findsOneWidget);
      expect(find.text('பொது ஒப்பந்ததாரர் பட்டியலைப் பார்க்கவும்'), findsOneWidget);
      expect(tester.takeException(), isNull);

      guestContainer.read(localeNotifierProvider.notifier).setLocale('si');
      await tester.pumpAndSettle();
      expect(find.text('ඔබේ ව්‍යාපෘති බැලීමට පිවිසෙන්න'), findsOneWidget);
      expect(find.text('ඔබේ ගිණුමට පිවිසෙන්න'), findsOneWidget);
      expect(find.text('නොමිලේ ගිණුමක් සාදන්න'), findsOneWidget);
      expect(find.text('පොදු කොන්ත්‍රාත්කරු නාමාවලිය බලන්න'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Empty states + Drafts error/Retry verification in Sinhala
      final authContainer = ProviderContainer(
        overrides: [
          authNotifierProvider.overrideWith(
            () => _StubAuthNotifier(AuthAuthenticated(testSession)),
          ),
          ownerProjectsProvider.overrideWith((ref) async => []),
          projectDraftRepositoryProvider.overrideWithValue(_FailingDraftRepository()),
        ],
      );
      addTearDown(authContainer.dispose);
      final authRouter = createTestRouter();
      addTearDown(authRouter.dispose);

      await tester.pumpWidget(buildHarness(authContainer, authRouter));
      await tester.pumpAndSettle();

      authContainer.read(localeNotifierProvider.notifier).setLocale('si');
      await tester.pumpAndSettle();
      expect(find.text('සක්‍රීය ව්‍යාපෘති නොමැත'), findsOneWidget);
      expect(find.text('කෙටුම්පත අරඹන්න'), findsOneWidget);

      await tester.ensureVisible(find.text('සෘජු ඉල්ලීම් (0)'));
      await tester.tap(find.text('සෘජු ඉල්ලීම් (0)'));
      await tester.pumpAndSettle();
      expect(find.text('සෘජු ඉල්ලීම් නොමැත'), findsOneWidget);
      expect(find.text('කොන්ත්‍රාත්කරුවන් ගවේෂණය කරන්න'), findsOneWidget);

      await tester.ensureVisible(find.text('ටෙන්ඩර් (0)'));
      await tester.tap(find.text('ටෙන්ඩර් (0)'));
      await tester.pumpAndSettle();
      expect(find.text('ව්‍යාපෘති හමු නොවීය'), findsOneWidget);
      expect(find.text('නාමාවලිය බලන්න'), findsOneWidget);

      await tester.ensureVisible(find.text('කෙටුම්පත් (0)'));
      await tester.tap(find.text('කෙටුම්පත් (0)'));
      await tester.pumpAndSettle();
      expect(find.text('කෙටුම්පත් පූරණය කළ නොහැකි විය'), findsOneWidget);
      expect(find.text('නැවත උත්සාහ කරන්න'), findsOneWidget);

      await tester.ensureVisible(find.text('නිම කළ (0)'));
      await tester.tap(find.text('නිම කළ (0)'));
      await tester.pumpAndSettle();
      expect(find.text('නිම කළ ව්‍යාපෘති නොමැත'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
