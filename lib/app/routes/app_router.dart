import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/agreement/presentation/screens/agreement_review_screen.dart';
import '../../features/auth/domain/auth_state.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/language_selection_screen.dart';
import '../../features/auth/presentation/owner_onboarding_screen.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/start_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/contractors/presentation/screens/contractor_directory_screen.dart';
import '../../features/contractors/presentation/screens/contractor_profile_screen.dart';
import '../../features/profile/presentation/owner_profile_screen.dart';
import '../../features/projects/presentation/home_screen.dart';
import '../../features/projects/presentation/my_projects_screen.dart';
import '../../features/projects/presentation/screens/create_project_basic_screen.dart';
import '../../features/projects/presentation/screens/create_project_finance_screen.dart';
import '../../features/projects/presentation/screens/project_draft_readiness_screen.dart';
import '../../features/quotations/presentation/screens/quotation_detail_screen.dart';
import '../../features/quotations/presentation/screens/quotation_inbox_screen.dart';
import '../../features/tenders/presentation/screens/direct_contractor_intake_screen.dart';
import '../../features/tenders/presentation/screens/tender_composer_screen.dart';
import '../../features/tenders/presentation/screens/tender_tracking_screen.dart';
import '../../features/workspace/workspace_routes.dart';
import '../../shared/widgets/global_nav_widgets.dart';
import 'route_paths.dart';

/// Listenable adapter enabling GoRouter to re-evaluate route guards on auth state changes.
class AuthRouterListenable extends ChangeNotifier {
  AuthRouterListenable(Ref ref) {
    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      notifyListeners();
    });
  }
}

final authRouterListenableProvider = Provider<AuthRouterListenable>((ref) {
  return AuthRouterListenable(ref);
});

String? extractDirectContractorId(GoRouterState state, String projectId) {
  final fromQuery = state.uri.queryParameters['contractorId']?.trim();
  if (fromQuery != null && fromQuery.isNotEmpty) return fromQuery;
  if (projectId.startsWith('direct_')) {
    final extracted = projectId.substring('direct_'.length).trim();
    if (extracted.isNotEmpty) return extracted;
  }
  return null;
}

/// Riverpod provider for GoRouter configuration with protected navigation guards (M1-06).
final routerProvider = Provider<GoRouter>((ref) {
  final listenable = ref.watch(authRouterListenableProvider);

  return GoRouter(
    initialLocation: RoutePaths.splash,
    refreshListenable: listenable,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final location = state.uri.path;

      final isOnboardingRequired = authState is AuthOnboardingRequired;
      final isAuthenticated = authState is AuthAuthenticated;
      final isUnauthenticated = !isAuthenticated && !isOnboardingRequired;

      final isSplashRoute = location == RoutePaths.splash;
      final isStartRoute = location == RoutePaths.start;
      final isHomeRoute = location == RoutePaths.home;
      final isWelcomeRoute =
          location == RoutePaths.welcome || location == RoutePaths.welcomeAlias;
      final isLanguageRoute =
          location == RoutePaths.languageSelection ||
          location == RoutePaths.languageAlias;
      final isAuthRoute = location == RoutePaths.auth;
      final isContractorDirectoryRoute =
          location == RoutePaths.contractorDirectory ||
          location == RoutePaths.exploreAlias;
      final isContractorProfileRoute =
          (location.startsWith('/contractor/') ||
              location.startsWith('/contractors/')) &&
          !location.contains('/direct-intake');
      final isOnboardingRoute = location == RoutePaths.onboarding;

      final isPublicRoute =
          isSplashRoute ||
          isStartRoute ||
          isHomeRoute ||
          isWelcomeRoute ||
          isAuthRoute ||
          isLanguageRoute ||
          isContractorDirectoryRoute ||
          isContractorProfileRoute;

      // 1. If onboarding is required, force navigation to /onboarding
      if (isOnboardingRequired) {
        return isOnboardingRoute ? null : RoutePaths.onboarding;
      }

      // 2. If unauthenticated, redirect away from protected routes to /auth with intendedRoute
      if (isUnauthenticated) {
        if (!isPublicRoute) {
          if (location == RoutePaths.profile ||
              location == RoutePaths.account) {
            return RoutePaths.auth;
          }
          return Uri(
            path: RoutePaths.auth,
            queryParameters: {'intendedRoute': state.uri.toString()},
          ).toString();
        }
        return null;
      }

      // 3. If authenticated, prevent landing on splash, auth, onboarding, or welcome landing page
      if (isAuthenticated) {
        if (isSplashRoute || isAuthRoute || isOnboardingRoute || isWelcomeRoute) {
          final intendedRoute = state.uri.queryParameters['intendedRoute'];
          if (intendedRoute != null &&
              intendedRoute.isNotEmpty &&
              intendedRoute.startsWith('/')) {
            return intendedRoute;
          }
          return RoutePaths.home;
        }
      }

      return null;
    },
    routes: [
      // Pre-Active & Onboarding Top-Level Routes (Dev5 Owned)
      GoRoute(
        path: RoutePaths.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.start,
        builder: (context, state) => const StartScreen(),
      ),
      GoRoute(
        path: RoutePaths.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: RoutePaths.welcomeAlias,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: RoutePaths.languageSelection,
        builder: (context, state) => const LanguageSelectionScreen(),
      ),
      GoRoute(
        path: RoutePaths.languageAlias,
        builder: (context, state) => const LanguageSelectionScreen(),
      ),
      GoRoute(
        path: RoutePaths.auth,
        builder: (context, state) => AuthScreen(
          initialMode: state.uri.queryParameters['mode'] ?? 'login',
        ),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        builder: (context, state) => const OwnerOnboardingScreen(),
      ),
      GoRoute(
        path: RoutePaths.profile,
        builder: (context, state) => const OwnerProfileScreen(),
      ),
      GoRoute(
        path: RoutePaths.account,
        builder: (context, state) => const OwnerProfileScreen(),
      ),

      // Global 3-Tab Shell (Home / Explore / Projects)
      ShellRoute(
        builder: (context, state, child) => GlobalShellScaffold(child: child),
        routes: [
          GoRoute(
            path: RoutePaths.home,
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: RoutePaths.contractorDirectory,
            builder: (context, state) => const ContractorDirectoryScreen(),
          ),
          GoRoute(
            path: RoutePaths.exploreAlias,
            builder: (context, state) => const ContractorDirectoryScreen(),
          ),
          GoRoute(
            path: RoutePaths.myProjects,
            builder: (context, state) => const MyProjectsScreen(),
          ),
          GoRoute(
            path: RoutePaths.myProjectsAlias,
            builder: (context, state) => const MyProjectsScreen(),
          ),
        ],
      ),

      GoRoute(
        path: RoutePaths.contractorProfile,
        builder: (context, state) {
          final contractorId =
              state.pathParameters['contractorId'] ?? 'c1_harborline';
          return ContractorProfileScreen(contractorId: contractorId);
        },
      ),
      GoRoute(
        path: RoutePaths.contractorProfileAlias,
        builder: (context, state) {
          final contractorId =
              state.pathParameters['contractorId'] ?? 'c1_harborline';
          return ContractorProfileScreen(contractorId: contractorId);
        },
      ),

      GoRoute(
        path: RoutePaths.directContractorIntake,
        builder: (context, state) {
          final contractorId = state.pathParameters['contractorId'] ?? '';
          return DirectContractorIntakeScreen(contractorId: contractorId);
        },
      ),
      GoRoute(
        path: RoutePaths.directContractorIntakeAlias,
        builder: (context, state) {
          final contractorId = state.pathParameters['contractorId'] ?? '';
          return DirectContractorIntakeScreen(contractorId: contractorId);
        },
      ),

      // Project Intake & Draft Wizard Routes (Dev5 - M2-06 / OWN-SCR-010 to 012)
      // Also supports direct contractor flow via ?contractorId=<id> or direct_<id>.
      GoRoute(
        path: RoutePaths.projectIntakeBasic,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'draft_new';
          return CreateProjectBasicScreen(
            projectId: projectId,
            directContractorId: extractDirectContractorId(state, projectId),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.projectIntakeFinance,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'draft_new';
          return CreateProjectFinanceScreen(
            projectId: projectId,
            directContractorId: extractDirectContractorId(state, projectId),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.projectDraftReadiness,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'draft_new';
          return ProjectDraftReadinessScreen(
            projectId: projectId,
            directContractorId: extractDirectContractorId(state, projectId),
          );
        },
      ),

      // Tender Composer & Tracking Routes (Dev5 - M2-07 / OWN-SCR-013 & OWN-SCR-014)
      GoRoute(
        path: RoutePaths.tenderComposer,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return TenderComposerScreen(projectId: projectId);
        },
      ),
      GoRoute(
        path: RoutePaths.tenderTracking,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return TenderTrackingScreen(projectId: projectId);
        },
      ),
      GoRoute(
        path: RoutePaths.tenderTrackingAlias,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return TenderTrackingScreen(projectId: projectId);
        },
      ),

      // Quotation Inbox & Comparison Routes (Dev5 - M2-08 / OWN-SCR-015 & OWN-SCR-016)
      GoRoute(
        path: RoutePaths.quotationInbox,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return QuotationInboxScreen(projectId: projectId);
        },
      ),
      GoRoute(
        path: RoutePaths.quotationInboxAlias,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return QuotationInboxScreen(projectId: projectId);
        },
      ),
      GoRoute(
        path: RoutePaths.quotationDetail,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          final quoteId = state.pathParameters['quoteId'] ?? '';
          return QuotationDetailScreen(projectId: projectId, quoteId: quoteId);
        },
      ),
      GoRoute(
        path: RoutePaths.quotationDetailAlias,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          final quoteId = state.pathParameters['quoteId'] ?? '';
          return QuotationDetailScreen(projectId: projectId, quoteId: quoteId);
        },
      ),

      // Contract Agreement Review & Dual Confirmation Routes (Dev5 - M3-05 / OWN-SCR-017)
      GoRoute(
        path: RoutePaths.agreementSelect,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          final quoteId = state.pathParameters['quoteId'] ?? '';
          return AgreementReviewScreen(
            projectId: projectId,
            quoteId: quoteId,
            isDirectPath: false,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.agreementSelectAlias,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          final quoteId = state.pathParameters['quoteId'] ?? '';
          return AgreementReviewScreen(
            projectId: projectId,
            quoteId: quoteId,
            isDirectPath: false,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.agreementDirect,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return AgreementReviewScreen(
            projectId: projectId,
            isDirectPath: true,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.agreementDirectAlias,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return AgreementReviewScreen(
            projectId: projectId,
            isDirectPath: true,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.agreementReviewByProject,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return AgreementReviewScreen(
            projectId: projectId,
            isDirectPath: false,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.agreementReviewByProjectAlias,
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return AgreementReviewScreen(
            projectId: projectId,
            isDirectPath: false,
          );
        },
      ),
      GoRoute(
        path: RoutePaths.agreementReview,
        builder: (context, state) {
          final agreementId = state.pathParameters['agreementId'] ?? '';
          return AgreementReviewScreen(
            projectId: agreementId,
            isDirectPath: false,
          );
        },
      ),
      // Active Project Execution Workspace Routes (Dev6 Owned Extension)
      ...workspaceRoutes,
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.uri.path}')),
    ),
  );
});
