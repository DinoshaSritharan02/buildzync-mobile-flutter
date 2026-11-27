import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/contractor_repository_impl.dart';
import '../../data/repositories/fake_contractor_repository.dart';
import '../../data/repositories/i_contractor_repository.dart';
import '../../data/services/fake_ai_matchmaker_service.dart';
import '../../data/services/i_ai_matchmaker_service.dart';
import '../../domain/models/contractor.dart';

/// Provider checking whether Contractor Discovery operates in mock mode (tests override explicitly).
final isMockContractorsEnabledProvider = Provider<bool>((ref) => false);

/// Shared in-memory fake repository for Contractor Discovery.
final fakeContractorRepositoryProvider =
    Provider<FakeContractorRepository>((ref) {
  return FakeContractorRepository();
});

/// Contractor Repository Provider.
final contractorRepositoryProvider = Provider<IContractorRepository>((ref) {
  final isMock = ref.watch(isMockContractorsEnabledProvider);
  if (isMock) {
    return ref.watch(fakeContractorRepositoryProvider);
  }
  final dio = ref.watch(dioProvider);
  return ContractorRepositoryImpl(dio);
});

/// Shared fake AI Matchmaker service.
final fakeAiMatchmakerServiceProvider =
    Provider<FakeAiMatchmakerService>((ref) {
  final repo = ref.watch(fakeContractorRepositoryProvider);
  return FakeAiMatchmakerService(repo);
});

/// AI 01 Matchmaker Service Provider.
final aiMatchmakerServiceProvider = Provider<IAiMatchmakerService>((ref) {
  return ref.watch(fakeAiMatchmakerServiceProvider);
});

/// State filter for Contractor Directory.
class ContractorFilterState {
  final String searchQuery;
  final String district;
  final String specialization;
  final bool savedOnly;

  const ContractorFilterState({
    this.searchQuery = '',
    this.district = 'All',
    this.specialization = 'All',
    this.savedOnly = false,
  });

  ContractorFilterState copyWith({
    String? searchQuery,
    String? district,
    String? specialization,
    bool? savedOnly,
  }) {
    return ContractorFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      district: district ?? this.district,
      specialization: specialization ?? this.specialization,
      savedOnly: savedOnly ?? this.savedOnly,
    );
  }
}

class ContractorFilterNotifier extends Notifier<ContractorFilterState> {
  @override
  ContractorFilterState build() => const ContractorFilterState();

  void setSearchQuery(String q) {
    state = state.copyWith(searchQuery: q);
  }

  void setDistrict(String district) {
    state = state.copyWith(district: district);
  }

  void setSpecialization(String spec) {
    state = state.copyWith(specialization: spec);
  }

  void toggleSavedOnly() {
    state = state.copyWith(savedOnly: !state.savedOnly);
  }

  void resetFilters() {
    state = const ContractorFilterState();
  }
}

final contractorFilterProvider =
    NotifierProvider<ContractorFilterNotifier, ContractorFilterState>(
  ContractorFilterNotifier.new,
);

/// Riverpod 3 Notifier for listing Contractors (fails fast without indefinite retries).
class ContractorListNotifier extends Notifier<AsyncValue<List<Contractor>>> {
  @override
  AsyncValue<List<Contractor>> build() {
    final filter = ref.watch(contractorFilterProvider);
    final repository = ref.watch(contractorRepositoryProvider);
    _loadContractors(filter, repository);
    return const AsyncValue.loading();
  }

  Future<void> _loadContractors(
    ContractorFilterState filter,
    IContractorRepository repository,
  ) async {
    try {
      final list = await repository.getContractors(
        searchQuery: filter.searchQuery,
        district: filter.district,
        specialization: filter.specialization,
        savedOnly: filter.savedOnly,
      );
      if (!ref.mounted) return;
      state = AsyncValue.data(list);
    } catch (e, st) {
      if (!ref.mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    await _loadContractors(
      ref.read(contractorFilterProvider),
      ref.read(contractorRepositoryProvider),
    );
  }

  Future<bool> toggleSave(String contractorId) async {
    final repository = ref.read(contractorRepositoryProvider);
    try {
      final newSavedStatus =
          await repository.toggleSaveContractor(contractorId);

      if (!ref.mounted) return true;
      // Update local state without full reload
      state = state.whenData((contractors) {
        return contractors.map((c) {
          if (c.id == contractorId) {
            return c.copyWith(isSaved: newSavedStatus);
          }
          return c;
        }).toList();
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}

final contractorListProvider =
    NotifierProvider<ContractorListNotifier, AsyncValue<List<Contractor>>>(
  ContractorListNotifier.new,
);

/// Riverpod 3 Notifier for fetching Contractor Profile by ID.
class ContractorDetailNotifier
    extends Notifier<AsyncValue<Contractor?>> {
  final String contractorId;

  ContractorDetailNotifier(this.contractorId);

  @override
  AsyncValue<Contractor?> build() {
    final repository = ref.read(contractorRepositoryProvider);
    if (repository is FakeContractorRepository) {
      final syncContractor = repository.getContractorByIdSync(contractorId);
      if (syncContractor != null) {
        return AsyncValue.data(syncContractor);
      }
    }
    _loadContractor();
    return const AsyncValue.loading();
  }

  Future<void> _loadContractor() async {
    final repository = ref.read(contractorRepositoryProvider);
    try {
      final contractor = await repository.getContractorById(contractorId);
      if (!ref.mounted) return;
      state = AsyncValue.data(contractor);
    } catch (e, st) {
      if (!ref.mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    await _loadContractor();
  }

  Future<bool> toggleSave() async {
    final repository = ref.read(contractorRepositoryProvider);
    final current = state.value;
    if (current == null) return false;

    try {
      final newSaved = await repository.toggleSaveContractor(contractorId);
      if (!ref.mounted) return true;
      state = AsyncValue.data(current.copyWith(isSaved: newSaved));

      // Also refresh master list if mounted
      await ref.read(contractorListProvider.notifier).refresh();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final contractorDetailProvider = NotifierProvider.family<
    ContractorDetailNotifier, AsyncValue<Contractor?>, String>(
  (contractorId) => ContractorDetailNotifier(contractorId),
);

/// Riverpod 3 Notifier for AI 01 Contractor Matchmaker Recommendations.
class AiMatchmakerNotifier
    extends Notifier<AsyncValue<List<ContractorAiMatch>>> {
  @override
  AsyncValue<List<ContractorAiMatch>> build() => const AsyncValue.data([]);

  Future<void> getMatches({
    required String district,
    String? scopeKeywords,
    int? budgetMinorUnits,
  }) async {
    state = const AsyncValue.loading();
    final service = ref.read(aiMatchmakerServiceProvider);
    try {
      final matches = await service.getRecommendations(
        district: district,
        scopeKeywords: scopeKeywords,
        budgetMinorUnits: budgetMinorUnits,
      );
      if (!ref.mounted) return;
      state = AsyncValue.data(matches);
    } catch (e, st) {
      if (!ref.mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  void clear() {
    state = const AsyncValue.data([]);
  }
}

final aiMatchmakerProvider = NotifierProvider<AiMatchmakerNotifier,
    AsyncValue<List<ContractorAiMatch>>>(
  AiMatchmakerNotifier.new,
);
