import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/fake_project_draft_repository.dart';
import '../../data/repositories/i_project_draft_repository.dart';
import '../../data/repositories/project_draft_repository_impl.dart';
import '../../data/services/ai_preaward_service_impl.dart';
import '../../data/services/fake_ai_preaward_service.dart';
import '../../data/services/i_ai_preaward_service.dart';
import '../../domain/models/ai_budget_sanity.dart';
import '../../domain/models/ai_scope_draft.dart';
import '../../domain/models/project_draft.dart';

/// Provider checking whether M2-06 operates in development mock mode.
final isMockDraftsEnabledProvider = Provider<bool>((ref) {
  return ref.watch(isMockAuthEnabledProvider);
});

/// Shared in-memory fake repository for mock development testing.
final fakeProjectDraftRepositoryProvider =
    Provider<FakeProjectDraftRepository>((ref) {
  return FakeProjectDraftRepository(seedInitialData: true);
});

/// Shared fake AI service for mock development testing.
final fakeAiPreAwardServiceProvider = Provider<FakeAiPreAwardService>((ref) {
  return FakeAiPreAwardService();
});

/// Repository Provider for Project Drafts.
final projectDraftRepositoryProvider = Provider<IProjectDraftRepository>((ref) {
  final isMock = ref.watch(isMockDraftsEnabledProvider);
  if (isMock) {
    return ref.watch(fakeProjectDraftRepositoryProvider);
  }
  final dio = ref.watch(dioProvider);
  return ProjectDraftRepositoryImpl(dio);
});

/// Pre-Award AI Service Provider (AI 02 / AI 03).
final aiPreAwardServiceProvider = Provider<IAiPreAwardService>((ref) {
  final isMock = ref.watch(isMockDraftsEnabledProvider);
  if (isMock) {
    return ref.watch(fakeAiPreAwardServiceProvider);
  }
  final dio = ref.watch(dioProvider);
  return AiPreAwardServiceImpl(dio);
});

/// Provider for listing all Owner Drafts (Riverpod 3 AsyncNotifier).
class OwnerDraftsNotifier extends AsyncNotifier<List<ProjectDraft>> {
  @override
  Future<List<ProjectDraft>> build() async {
    final repository = ref.watch(projectDraftRepositoryProvider);
    return repository.getDrafts();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final repository = ref.read(projectDraftRepositoryProvider);
      final drafts = await repository.getDrafts();
      if (!ref.mounted) return;
      state = AsyncValue.data(drafts);
    } catch (e, st) {
      if (!ref.mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteDraft(String id) async {
    final repository = ref.read(projectDraftRepositoryProvider);
    await repository.deleteDraft(id);
    if (!ref.mounted) return;
    await refresh();
  }
}

final ownerDraftsListProvider =
    AsyncNotifierProvider<OwnerDraftsNotifier, List<ProjectDraft>>(
  OwnerDraftsNotifier.new,
);

/// State model for the currently active/editing project draft.
class CurrentDraftState {
  final ProjectDraft draft;
  final bool isLoading;
  final bool isSaving;
  final bool hasUnsavedChanges;
  final String? errorMessage;
  final String? successMessage;

  const CurrentDraftState({
    required this.draft,
    this.isLoading = false,
    this.isSaving = false,
    this.hasUnsavedChanges = false,
    this.errorMessage,
    this.successMessage,
  });

  CurrentDraftState copyWith({
    ProjectDraft? draft,
    bool? isLoading,
    bool? isSaving,
    bool? hasUnsavedChanges,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return CurrentDraftState(
      draft: draft ?? this.draft,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

/// Riverpod 3.x Notifier managing the wizard's active draft by draftId.
class CurrentDraftNotifier extends Notifier<CurrentDraftState> {
  final String draftId;

  CurrentDraftNotifier(this.draftId);

  @override
  CurrentDraftState build() {
    _loadExistingDraft(draftId);
    return CurrentDraftState(
      draft: ProjectDraft.createEmpty(draftId),
      isLoading: true,
    );
  }

  Future<void> _loadExistingDraft(String id) async {
    final repository = ref.read(projectDraftRepositoryProvider);
    try {
      final existing = await repository.getDraftById(id);
      if (!ref.mounted) return;
      if (existing != null) {
        state = state.copyWith(
          draft: existing,
          isLoading: false,
          hasUnsavedChanges: false,
        );
      } else {
        state = state.copyWith(isLoading: false, hasUnsavedChanges: false);
      }
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load project draft: $e',
      );
    }
  }

  void updateTitle(String title) {
    state = state.copyWith(
      draft: state.draft.copyWith(title: title),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateDistrict(String district) {
    state = state.copyWith(
      draft: state.draft.copyWith(district: district),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateDetailedLocation(String location) {
    state = state.copyWith(
      draft: state.draft.copyWith(detailedLocation: location),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateBuildingType(String buildingType) {
    state = state.copyWith(
      draft: state.draft.copyWith(buildingType: buildingType),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateFinishTier(String finishTier) {
    state = state.copyWith(
      draft: state.draft.copyWith(finishTier: finishTier),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateAreaSqFt(double? sqFt) {
    state = state.copyWith(
      draft: state.draft.copyWith(estimatedAreaSqFt: sqFt),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateScope(String scope) {
    state = state.copyWith(
      draft: state.draft.copyWith(scopeDescription: scope),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateBudget(int minorUnits) {
    state = state.copyWith(
      draft: state.draft.copyWith(budgetMinorUnits: minorUnits),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateBudgetDisclosure(bool disclosed) {
    state = state.copyWith(
      draft: state.draft.copyWith(targetBudgetDisclosed: disclosed),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateDurationMonths(int months) {
    state = state.copyWith(
      draft: state.draft.copyWith(durationMonths: months),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void updateCoverPhoto(String assetPath) {
    state = state.copyWith(
      draft: state.draft.copyWith(coverPhotoAsset: assetPath),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void addAttachment(ProjectAttachment attachment) {
    final updatedList = List<ProjectAttachment>.from(state.draft.attachments)
      ..add(attachment);
    state = state.copyWith(
      draft: state.draft.copyWith(attachments: updatedList),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  void removeAttachment(String attachmentId) {
    final updatedList = List<ProjectAttachment>.from(state.draft.attachments)
      ..removeWhere((a) => a.id == attachmentId);
    state = state.copyWith(
      draft: state.draft.copyWith(attachments: updatedList),
      hasUnsavedChanges: true,
      clearError: true,
      clearSuccess: true,
    );
  }

  Future<bool> saveDraft() async {
    state = state.copyWith(isSaving: true, clearError: true, clearSuccess: true);
    final repository = ref.read(projectDraftRepositoryProvider);
    try {
      final saved = await repository.saveDraft(state.draft);
      if (!ref.mounted) return true;
      state = state.copyWith(
        draft: saved,
        isSaving: false,
        hasUnsavedChanges: false,
        successMessage: 'Project draft saved successfully',
      );
      // Refresh the master list of drafts
      ref.read(ownerDraftsListProvider.notifier).refresh();
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Failed to save project draft: $e',
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }
}

/// Riverpod 3.x NotifierProvider.family for CurrentDraftNotifier
final currentDraftNotifierProvider =
    NotifierProvider.family<CurrentDraftNotifier, CurrentDraftState, String>(
  (draftId) => CurrentDraftNotifier(draftId),
);

/// AI Scope Generator Notifier (AI 02 in Riverpod 3).
class AiScopeGeneratorNotifier extends Notifier<AsyncValue<AiScopeDraft?>> {
  @override
  AsyncValue<AiScopeDraft?> build() => const AsyncValue.data(null);

  Future<AiScopeDraft?> generateScope({
    required String prompt,
    required String locale,
    String? finishTier,
    String? buildingType,
  }) async {
    final aiService = ref.read(aiPreAwardServiceProvider);
    state = const AsyncValue.loading();
    try {
      final result = await aiService.generateScopeDraft(
        prompt: prompt,
        locale: locale,
        finishTier: finishTier,
        buildingType: buildingType,
      );
      if (!ref.mounted) return result;
      state = AsyncValue.data(result);
      return result;
    } catch (e, st) {
      if (!ref.mounted) return null;
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  void reset() {
    state = const AsyncValue.data(null);
  }
}

final aiScopeGeneratorProvider =
    NotifierProvider<AiScopeGeneratorNotifier, AsyncValue<AiScopeDraft?>>(
  AiScopeGeneratorNotifier.new,
);

/// AI Budget Sanity Notifier (AI 03 in Riverpod 3).
class AiBudgetSanityNotifier extends Notifier<AsyncValue<AiBudgetSanity?>> {
  @override
  AsyncValue<AiBudgetSanity?> build() => const AsyncValue.data(null);

  Future<AiBudgetSanity?> checkSanity({
    required String district,
    required double areaSqFt,
    required String buildingType,
    required int plannedBudgetMinorUnits,
  }) async {
    final aiService = ref.read(aiPreAwardServiceProvider);
    state = const AsyncValue.loading();
    try {
      final result = await aiService.checkBudgetSanity(
        district: district,
        areaSqFt: areaSqFt,
        buildingType: buildingType,
        plannedBudgetMinorUnits: plannedBudgetMinorUnits,
      );
      if (!ref.mounted) return result;
      state = AsyncValue.data(result);
      return result;
    } catch (e, st) {
      if (!ref.mounted) return null;
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  void reset() {
    state = const AsyncValue.data(null);
  }
}

final aiBudgetSanityNotifierProvider =
    NotifierProvider<AiBudgetSanityNotifier, AsyncValue<AiBudgetSanity?>>(
  AiBudgetSanityNotifier.new,
);
