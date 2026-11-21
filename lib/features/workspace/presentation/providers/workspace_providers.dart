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

/// FutureProvider that fetches notices for a given [projectId].
final workspaceNoticesProvider =
    FutureProvider.family<List<ActiveProjectNotice>, String>((ref, projectId) async {
  final repository = ref.watch(workspaceRepositoryProvider);
  return repository.getProjectNotices(projectId);
});

/// Milestone Filter Enum for WBS Section
enum MilestoneFilterOption {
  all,
  inProgress,
  accepted,
  pending,
}

/// Notifier for filtering milestones in the overview and progress tabs (Riverpod 3.x).
class MilestoneFilterNotifier extends Notifier<MilestoneFilterOption> {
  @override
  MilestoneFilterOption build() => MilestoneFilterOption.all;

  void setFilter(MilestoneFilterOption option) {
    state = option;
  }
}

/// NotifierProvider for milestone filter option.
final workspaceMilestoneFilterProvider =
    NotifierProvider<MilestoneFilterNotifier, MilestoneFilterOption>(
  MilestoneFilterNotifier.new,
);
