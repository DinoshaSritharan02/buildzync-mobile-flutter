import 'package:go_router/go_router.dart';

import '../../app/routes/route_paths.dart';
import 'presentation/milestone_detail_screen.dart';
import 'presentation/project_workspace_shell.dart';
import 'presentation/screens/digital_handover_screen.dart';
import 'presentation/screens/document_detail_screen.dart';
import 'presentation/screens/milestone_claim_detail_screen.dart';
import 'presentation/screens/variation_detail_screen.dart';
import 'presentation/screens/variation_list_screen.dart';
import 'presentation/screens/finish_decision_detail_screen.dart';
import 'presentation/screens/notification_centre_screen.dart';
import 'presentation/screens/owner_decision_centre_screen.dart';
import 'presentation/screens/project_messages_screen.dart';
import 'presentation/screens/workspace_notifications_screen.dart';

/// Workspace Routes for Dev6 (Active Project Features: OWN-SCR-017..033)
/// Dev6 can register or extend child routes here without modifying Dev5's root router.
final List<RouteBase> workspaceRoutes = [
  GoRoute(
    path: RoutePaths.workspace,
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      return ProjectWorkspaceShell(projectId: projectId);
    },
    routes: [
      GoRoute(
        path: 'overview',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          return ProjectWorkspaceShell(
            projectId: projectId,
            initialTabIndex: 0,
          );
        },
      ),
      GoRoute(
        path: 'progress',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          return ProjectWorkspaceShell(
            projectId: projectId,
            initialTabIndex: 1,
          );
        },
      ),
      GoRoute(
        path: 'progress/:milestoneId',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          final milestoneId = state.pathParameters['milestoneId'] ?? '';

          return MilestoneDetailScreen(
            projectId: projectId,
            milestoneId: milestoneId,
          );
        },
      ),
      GoRoute(
        path: 'documents',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          return ProjectWorkspaceShell(
            projectId: projectId,
            initialTabIndex: 2,
          );
        },
      ),
      GoRoute(
        path: 'documents/:documentId',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          final documentId = state.pathParameters['documentId'] ?? '';
          return DocumentDetailScreen(
            projectId: projectId,
            documentId: documentId,
          );
        },
      ),
      GoRoute(
        path: 'finance',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          return ProjectWorkspaceShell(
            projectId: projectId,
            initialTabIndex: 3,
          );
        },
      ),
      GoRoute(
        path: 'finance/claims/:claimId',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          final claimId = state.pathParameters['claimId'] ?? '';
          return MilestoneClaimDetailScreen(
            projectId: projectId,
            claimId: claimId,
          );
        },
      ),
      GoRoute(
        path: 'actions',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          return ProjectWorkspaceShell(
            projectId: projectId,
            initialTabIndex: 4,
          );
        },
        routes: [
          GoRoute(
            path: 'variations',
            builder: (context, state) {
              final projectId = state.pathParameters['projectId'] ?? 'default-project';
              return VariationListScreen(projectId: projectId);
            },
            routes: [
              GoRoute(
                path: ':variationId',
                builder: (context, state) {
                  final projectId = state.pathParameters['projectId'] ?? 'default-project';
                  final variationId = state.pathParameters['variationId'] ?? '';
                  return VariationDetailScreen(
                    projectId: projectId,
                    variationId: variationId,
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: 'decisions',
            builder: (context, state) {
              final projectId = state.pathParameters['projectId'] ?? 'default-project';
              return OwnerDecisionCentreScreen(projectId: projectId);
            },
            routes: [
              GoRoute(
                path: ':decisionId',
                builder: (context, state) {
                  final projectId = state.pathParameters['projectId'] ?? 'default-project';
                  final decisionId = state.pathParameters['decisionId'] ?? '';
                  return FinishDecisionDetailScreen(
                    projectId: projectId,
                    decisionId: decisionId,
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: 'messages',
            builder: (context, state) {
              final projectId = state.pathParameters['projectId'] ?? 'default-project';
              return ProjectMessagesScreen(projectId: projectId);
            },
          ),
          GoRoute(
            path: 'handover',
            builder: (context, state) {
              final projectId = state.pathParameters['projectId'] ?? 'default-project';
              return DigitalHandoverScreen(projectId: projectId);
            },
          ),
        ],
      ),
      GoRoute(
        path: 'notifications',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          return WorkspaceNotificationsScreen(
            projectId: projectId,
          );
        },
      ),
    ],
  ),

  // Direct route supporting the prototype path convention.
  // /project/:projectId/progress/:milestoneId
  GoRoute(
    path: '/project/:projectId/progress/:milestoneId',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      final milestoneId = state.pathParameters['milestoneId'] ?? '';

      return MilestoneDetailScreen(
        projectId: projectId,
        milestoneId: milestoneId,
      );
    },
  ),
  // M6-07: Direct route supporting prototype path convention (/project/:projectId/documents/:documentId)
  GoRoute(
    path: '/project/:projectId/documents/:documentId',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      final documentId = state.pathParameters['documentId'] ?? '';
      return DocumentDetailScreen(
        projectId: projectId,
        documentId: documentId,
      );
    },
  ),
  // M5-10: Direct route for published revision notifications.
  GoRoute(
    path: '/project/:projectId/notifications',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';

      return WorkspaceNotificationsScreen(
        projectId: projectId,
      );
    },
  ),
  // M6-11: Direct route supporting prototype path convention (/project/:projectId/finance/claim/:claimId)
  GoRoute(
    path: '/project/:projectId/finance/claim/:claimId',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      final claimId = state.pathParameters['claimId'] ?? '';
      return MilestoneClaimDetailScreen(
        projectId: projectId,
        claimId: claimId,
      );
    },
  ),
  // M6-14: Direct routes supporting prototype path convention
  GoRoute(
    path: '/project/:projectId/actions/variations',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      return VariationListScreen(projectId: projectId);
    },
  ),
  GoRoute(
    path: '/project/:projectId/actions/variations/:variationId',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      final variationId = state.pathParameters['variationId'] ?? '';
      return VariationDetailScreen(
        projectId: projectId,
        variationId: variationId,
      );
    },
  ),
  // M6-18: Direct routes supporting prototype path convention (OWN-SCR-026, 027, 030, 032)
  GoRoute(
    path: '/project/:projectId/actions/decisions',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      return OwnerDecisionCentreScreen(projectId: projectId);
    },
  ),
  GoRoute(
    path: '/project/:projectId/actions/decisions/:decisionId',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      final decisionId = state.pathParameters['decisionId'] ?? '';
      return FinishDecisionDetailScreen(
        projectId: projectId,
        decisionId: decisionId,
      );
    },
  ),
  GoRoute(
    path: '/project/:projectId/actions/messages',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      return ProjectMessagesScreen(projectId: projectId);
    },
  ),
  GoRoute(
    path: '/notifications',
    builder: (context, state) {
      return const NotificationCentreScreen();
    },
  ),
  GoRoute(
    path: RoutePaths.workspaceHandover,
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      return DigitalHandoverScreen(projectId: projectId);
    },
  ),
  GoRoute(
    path: RoutePaths.projectHandoverAlias,
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      return DigitalHandoverScreen(projectId: projectId);
    },
  ),
];
