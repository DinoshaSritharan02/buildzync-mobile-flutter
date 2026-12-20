import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/repositories/contractor_repository_impl.dart';
import '../../data/repositories/i_contractor_repository.dart';
import '../../data/services/ai_matchmaker_service_impl.dart';
import '../../data/services/i_ai_matchmaker_service.dart';
import '../../domain/models/contractor.dart';

/// Production HTTP Contractor Discovery Repository Provider.
final contractorRepositoryProvider = Provider<IContractorRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return ContractorRepositoryImpl(dio);
});

/// AI 01 Matchmaker Service Provider backed by BuildZync Backend API.
final aiMatchmakerServiceProvider = Provider<IAiMatchmakerService>((ref) {
  final dio = ref.watch(dioProvider);
  return AiMatchmakerServiceImpl(dio);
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
  ContractorFilterState build() {
    // Filters belong to the current owner; clear Saved Only on sign-out.
    ref.watch(authNotifierProvider);
    return const ContractorFilterState();
  }

  void setSearchQuery(String q) {
    state = state.copyWith(searchQuery: q);
  }

  void setDistrict(String district) {
    state = state.copyWith(district: district);
  }

  void setSpecialization(String spec) {
    state = state.copyWith(specialization: spec);
  }

  void setSavedOnly(bool savedOnly) {
    state = state.copyWith(savedOnly: savedOnly);
  }

  void selectAll() {
    state = state.copyWith(specialization: 'All', savedOnly: false);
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

/// Dynamic directory metadata derived from live contractors & saved bookmarks:
/// - [availableCategories] only includes specializations with >= 1 contractor.
/// - [savedContractorIds] tracks currently bookmarked contractor IDs so the
///   Saved chip appears only when >= 1 contractor is saved.
class ContractorDirectoryMeta {
  final List<String> availableCategories;
  final Set<String> savedContractorIds;

  const ContractorDirectoryMeta({
    this.availableCategories = const [],
    this.savedContractorIds = const {},
  });

  bool get hasSavedContractors => savedContractorIds.isNotEmpty;
  int get savedCount => savedContractorIds.length;

  ContractorDirectoryMeta copyWith({
    List<String>? availableCategories,
    Set<String>? savedContractorIds,
  }) {
    return ContractorDirectoryMeta(
      availableCategories: availableCategories ?? this.availableCategories,
      savedContractorIds: savedContractorIds ?? this.savedContractorIds,
    );
  }
}

class ContractorDirectoryMetaNotifier extends Notifier<ContractorDirectoryMeta> {
  static const List<String> _preferredOrder = [
    'Residential',
    'Eco Villas',
    'Commercial',
    'Renovations',
  ];

  @override
  ContractorDirectoryMeta build() {
    final isGuest = ref.watch(authNotifierProvider).isGuest;
    return isGuest
        ? const ContractorDirectoryMeta()
        : const ContractorDirectoryMeta();
  }

  void updateAvailableCategories(List<Contractor> fullList) {
    final found = <String>{};
    for (final contractor in fullList) {
      for (final raw in contractor.specializations) {
        final trimmed = raw.trim();
        if (trimmed.isNotEmpty && trimmed.toLowerCase() != 'all') {
          found.add(trimmed);
        }
      }
    }

    final ordered = <String>[];
    for (final preferred in _preferredOrder) {
      final match = found.where(
        (c) => c.toLowerCase() == preferred.toLowerCase(),
      );
      if (match.isNotEmpty) {
        ordered.add(match.first);
        found.remove(match.first);
      }
    }
    final remaining = found.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    ordered.addAll(remaining);

    state = state.copyWith(availableCategories: ordered);
  }

  void setSavedIds(Set<String> ids) {
    state = state.copyWith(savedContractorIds: Set<String>.from(ids));
  }

  void setContractorSaved(String contractorId, bool isSaved) {
    final next = Set<String>.from(state.savedContractorIds);
    if (isSaved) {
      next.add(contractorId);
    } else {
      next.remove(contractorId);
    }
    state = state.copyWith(savedContractorIds: next);
  }
}

final contractorDirectoryMetaProvider =
    NotifierProvider<ContractorDirectoryMetaNotifier, ContractorDirectoryMeta>(
      ContractorDirectoryMetaNotifier.new,
    );

/// Riverpod 3 Notifier for listing Contractors (fails fast without indefinite retries).
class ContractorListNotifier extends Notifier<AsyncValue<List<Contractor>>> {
  int _loadVersion = 0;

  @override
  AsyncValue<List<Contractor>> build() {
    final isGuest = ref.watch(authNotifierProvider).isGuest;
    final filter = ref.watch(contractorFilterProvider);
    final repository = ref.watch(contractorRepositoryProvider);
    _loadContractors(
      filter,
      repository,
      isGuest: isGuest,
      loadVersion: ++_loadVersion,
    );
    return const AsyncValue.loading();
  }

  String _contractorsFingerprint(List<Contractor> items) => items
      .map(
        (c) =>
            '${c.id}|${c.companyName}|${c.coverAsset}|${c.logoAsset}|${c.cidaGrade}|${c.isSaved}|${c.verificationTier}',
      )
      .join(';');

  Future<void> _loadContractors(
    ContractorFilterState filter,
    IContractorRepository repository, {
    required bool isGuest,
    required int loadVersion,
    bool silent = false,
  }) async {
    try {
      var list = await repository.getContractors(
        searchQuery: filter.searchQuery,
        district: filter.district,
        specialization: filter.specialization,
        savedOnly: !isGuest && filter.savedOnly,
      );
      Set<String> resolvedSavedIds = const {};
      if (!isGuest && !filter.savedOnly) {
        try {
          resolvedSavedIds = await repository.getSavedContractorIds();
          list = list
              .map(
                (contractor) => contractor.copyWith(
                  isSaved: resolvedSavedIds.contains(contractor.id),
                ),
              )
              .toList();
        } catch (_) {
          // Public directory remains usable if saved items cannot be loaded.
          list = list
              .map((contractor) => contractor.copyWith(isSaved: false))
              .toList();
        }
      } else if (!isGuest && filter.savedOnly) {
        resolvedSavedIds = list.map((c) => c.id).toSet();
      }
      if (!ref.mounted || loadVersion != _loadVersion) return;

      final metaNotifier = ref.read(contractorDirectoryMetaProvider.notifier);
      final isUnfilteredFullLoad =
          filter.specialization == 'All' &&
          !filter.savedOnly &&
          filter.searchQuery.trim().isEmpty &&
          filter.district == 'All';
      if (isUnfilteredFullLoad) {
        metaNotifier.updateAvailableCategories(list);
      }
      if (!isGuest && (isUnfilteredFullLoad || filter.savedOnly)) {
        metaNotifier.setSavedIds(resolvedSavedIds);
      } else if (isGuest) {
        metaNotifier.setSavedIds(const {});
      }

      final nextList = isGuest
          ? list
                .map((contractor) => contractor.copyWith(isSaved: false))
                .toList()
          : list;
      final existing = state.value;
      if (silent &&
          existing != null &&
          _contractorsFingerprint(existing) == _contractorsFingerprint(nextList)) {
        return;
      }
      state = AsyncValue.data(nextList);
    } catch (e, st) {
      if (!ref.mounted || loadVersion != _loadVersion) return;
      if (!silent) {
        state = AsyncValue.error(e, st);
      }
    }
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      state = const AsyncValue.loading();
    }
    await _loadContractors(
      ref.read(contractorFilterProvider),
      ref.read(contractorRepositoryProvider),
      isGuest: ref.read(authNotifierProvider).isGuest,
      loadVersion: ++_loadVersion,
      silent: silent,
    );
  }

  Future<bool> toggleSave(String contractorId) async {
    if (ref.read(authNotifierProvider).isGuest) return false;
    final repository = ref.read(contractorRepositoryProvider);
    try {
      final newSavedStatus = await repository.toggleSaveContractor(
        contractorId,
      );

      if (!ref.mounted) return true;
      ref
          .read(contractorDirectoryMetaProvider.notifier)
          .setContractorSaved(contractorId, newSavedStatus);

      final isSavedFilterActive = ref.read(contractorFilterProvider).savedOnly;
      // Update local state without full reload
      state = state.whenData((contractors) {
        if (isSavedFilterActive && !newSavedStatus) {
          return contractors.where((c) => c.id != contractorId).toList();
        }
        return contractors.map((c) {
          if (c.id == contractorId) {
            return c.copyWith(isSaved: newSavedStatus);
          }
          return c;
        }).toList();
      });

      // If the user just unsaved their last saved contractor while on Saved tab,
      // automatically return to All so the Saved chip disappears cleanly.
      final hasAnySaved = ref
          .read(contractorDirectoryMetaProvider)
          .hasSavedContractors;
      if (isSavedFilterActive && !hasAnySaved) {
        ref.read(contractorFilterProvider.notifier).setSavedOnly(false);
      }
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
class ContractorDetailNotifier extends Notifier<AsyncValue<Contractor?>> {
  final String contractorId;

  ContractorDetailNotifier(this.contractorId);

  @override
  AsyncValue<Contractor?> build() {
    _loadContractor();
    return const AsyncValue.loading();
  }

  Future<void> _loadContractor({bool silent = false}) async {
    final repository = ref.read(contractorRepositoryProvider);
    try {
      final contractor = await repository.getContractorById(contractorId);
      if (!ref.mounted) return;
      state = AsyncValue.data(contractor);
    } catch (e, st) {
      if (!ref.mounted) return;
      if (!silent) {
        state = AsyncValue.error(e, st);
      }
    }
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      state = const AsyncValue.loading();
    }
    await _loadContractor(silent: silent);
  }

  Future<bool> toggleSave() async {
    final repository = ref.read(contractorRepositoryProvider);
    final current = state.value;
    if (current == null) return false;

    try {
      final newSaved = await repository.toggleSaveContractor(contractorId);
      if (!ref.mounted) return true;
      state = AsyncValue.data(current.copyWith(isSaved: newSaved));

      ref
          .read(contractorDirectoryMetaProvider.notifier)
          .setContractorSaved(contractorId, newSaved);
      if (ref.read(contractorFilterProvider).savedOnly &&
          !ref.read(contractorDirectoryMetaProvider).hasSavedContractors) {
        ref.read(contractorFilterProvider.notifier).setSavedOnly(false);
      }

      // Also refresh master list if mounted
      await ref.read(contractorListProvider.notifier).refresh();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final contractorDetailProvider =
    NotifierProvider.family<
      ContractorDetailNotifier,
      AsyncValue<Contractor?>,
      String
    >((contractorId) => ContractorDetailNotifier(contractorId));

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

final aiMatchmakerProvider =
    NotifierProvider<AiMatchmakerNotifier, AsyncValue<List<ContractorAiMatch>>>(
      AiMatchmakerNotifier.new,
    );
