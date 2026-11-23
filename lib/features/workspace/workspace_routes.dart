
import 'package:go_router/go_router.dart';

import '../../app/routes/route_paths.dart';
import 'presentation/milestone_detail_screen.dart';
import 'presentation/project_workspace_shell.dart';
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
        path: 'actions',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          return ProjectWorkspaceShell(
            projectId: projectId,
            initialTabIndex: 4,
          );
        },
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
      GoRoute(
        path: 'notifications',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? 'default-project';
          return WorkspaceNotificationsScreen(projectId: projectId);
        },
      ),
    ],
  ),
  // Direct route supporting prototype path convention (/project/:projectId/progress/:milestoneId)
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
  // M5-10: Direct route for published revision notifications.
  GoRoute(
    path: '/project/:projectId/notifications',
    builder: (context, state) {
      final projectId = state.pathParameters['projectId'] ?? 'default-project';
      return WorkspaceNotificationsScreen(projectId: projectId);
    },
  ),
];
