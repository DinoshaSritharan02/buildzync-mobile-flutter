import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/discovery/presentation/contractor_directory_screen.dart';
import '../../features/projects/presentation/my_projects_screen.dart';
import '../../features/workspace/workspace_routes.dart';
import 'route_paths.dart';

/// Riverpod provider for GoRouter configuration
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: RoutePaths.welcome,
    debugLogDiagnostics: false,
    routes: [
      // Pre-Active & Onboarding Routes (Dev5 Owned)
      GoRoute(
        path: RoutePaths.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: RoutePaths.auth,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: RoutePaths.myProjects,
        builder: (context, state) => const MyProjectsScreen(),
      ),
      GoRoute(
        path: RoutePaths.contractorDirectory,
        builder: (context, state) => const ContractorDirectoryScreen(),
      ),

      // Active Project Execution Workspace Routes (Dev6 Owned Extension)
      ...workspaceRoutes,
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri.path}'),
      ),
    ),
  );
});
