import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../data/repositories/mock_workspace_repository.dart';
import '../../domain/repositories/i_workspace_repository.dart';

/// Provider for the active workspace repository contract.
/// In M0–M4, defaults to [MockWorkspaceRepository].
/// Overridable in tests and during later milestone API integration.
final workspaceRepositoryProvider = Provider<IWorkspaceRepository>((ref) {
  return MockWorkspaceRepository();
});

/// FutureProvider that fetches an [ActiveProjectModel] by [projectId].
/// Handles loading, successful fixture resolution, and missing-data/error states.
final workspaceProjectProvider =
    FutureProvider.family<ActiveProjectModel, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getActiveProject(projectId);
});

/// FutureProvider that fetches milestones for a given [projectId].
final workspaceMilestonesProvider =
    FutureProvider.family<List<ActiveMilestoneModel>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getMilestones(projectId);
});
