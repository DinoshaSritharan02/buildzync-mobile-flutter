import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../projects/presentation/providers/project_draft_providers.dart';
import '../../../tenders/presentation/providers/tender_providers.dart';
import '../../../workspace/presentation/providers/workspace_providers.dart';
import '../../data/repositories/agreement_repository_impl.dart';
import '../../data/repositories/i_agreement_repository.dart';
import '../../domain/models/agreement_draft.dart';
import '../../domain/models/ai_agreement_explanation.dart';

/// Production HTTP Agreement Repository Provider.
final agreementRepositoryProvider = Provider<IAgreementRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return AgreementRepositoryImpl(dio);
});

/// Stepper step notifier for AgreementReviewScreen (1: Select, 2: Docs, 3: Contract, 4: Activate).
class AgreementReviewStepNotifier extends Notifier<int> {
  final String projectId;
  AgreementReviewStepNotifier(this.projectId);

  @override
  int build() => 1;

  void setStep(int step) {
    if (step >= 1 && step <= 4) {
      state = step;
    }
  }

  void nextStep() {
    if (state < 4) {
      state = state + 1;
    }
  }

  void previousStep() {
    if (state > 1) {
      state = state - 1;
    }
  }

  void reset() => state = 1;
}

final agreementReviewStepProvider =
    NotifierProvider.family<AgreementReviewStepNotifier, int, String>(
  (projectId) => AgreementReviewStepNotifier(projectId),
);

/// AI 06 Explainer language selection notifier ('en', 'ta', 'si').
class AiAgreementLanguageNotifier extends Notifier<String> {
  @override
  String build() => 'en';

  void setLanguage(String lang) {
    if (['en', 'ta', 'si'].contains(lang)) {
      state = lang;
    }
  }
}

final aiAgreementLanguageProvider =
    NotifierProvider<AiAgreementLanguageNotifier, String>(
  AiAgreementLanguageNotifier.new,
);

/// Parameters for looking up or initializing an AgreementDraft.
class AgreementDraftParams {
  final String projectId;
  final String? quoteId;
  final int? quoteVersion;

  const AgreementDraftParams({
    required this.projectId,
    this.quoteId,
    this.quoteVersion,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AgreementDraftParams &&
          runtimeType == other.runtimeType &&
          projectId == other.projectId &&
          quoteId == other.quoteId &&
          quoteVersion == other.quoteVersion;

  @override
  int get hashCode =>
      projectId.hashCode ^ quoteId.hashCode ^ quoteVersion.hashCode;
}

/// Riverpod 3 Notifier managing the AgreementDraft lifecycle.
class AgreementDraftNotifier
    extends Notifier<AsyncValue<AgreementDraft?>> {
  final AgreementDraftParams params;

  AgreementDraftNotifier(this.params);

  @override
  AsyncValue<AgreementDraft?> build() {
    _loadAgreement();
    return const AsyncValue.loading();
  }

  Future<void> _loadAgreement({bool silent = false}) async {
    final repository = ref.read(agreementRepositoryProvider);
    try {
      // Check for an existing agreement on this project first (avoids 412 stale-version
      // errors when navigating here after selecting a revised v2+ quotation).
      final existing = params.projectId.startsWith('agr_')
          ? await repository.getAgreementById(params.projectId)
          : await repository.getAgreementByProject(params.projectId);
      AgreementDraft? agreement = existing;
      if (agreement == null && params.quoteId != null) {
        agreement = await repository.createOrGetAgreementForQuotation(
          projectId: params.projectId,
          quotationId: params.quoteId!,
          quotationVersion: params.quoteVersion ?? 1,
        );
      }
      if (!ref.mounted) return;
      state = AsyncValue.data(agreement);
      if (agreement != null && agreement.isAuthoritativelyActive) {
        ref.invalidate(ownerProjectsProvider);
        ref.invalidate(ownerDraftsListProvider);
        ref.invalidate(ownerTendersListProvider);
      }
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
    await _loadAgreement(silent: silent);
  }

  /// Explicit Owner confirmation for current agreement revision.
  Future<void> confirmAsOwner({required int expectedRevision}) async {
    final current = state.value;
    if (current == null) return;

    final repository = ref.read(agreementRepositoryProvider);
    state = const AsyncValue.loading();
    try {
      final updated = await repository.confirmAgreementAsOwner(
        agreementId: current.id,
        expectedRevision: expectedRevision,
        expectedFingerprint: current.fingerprint,
        expectedRowVersion: current.rowVersion,
      );
      if (!ref.mounted) return;
      state = AsyncValue.data(updated);
      if (updated.isAuthoritativelyActive) {
        ref.invalidate(ownerProjectsProvider);
        ref.invalidate(ownerDraftsListProvider);
        ref.invalidate(ownerTendersListProvider);
      }
    } catch (e, st) {
      if (!ref.mounted) rethrow;
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Owner requests amendment before signing.
  Future<void> returnForAmendment({required String reason}) async {
    final current = state.value;
    if (current == null) return;

    final repository = ref.read(agreementRepositoryProvider);
    state = const AsyncValue.loading();
    try {
      final updated = await repository.returnForAmendment(
        agreementId: current.id,
        reason: reason,
      );
      if (!ref.mounted) return;
      state = AsyncValue.data(updated);
    } catch (e, st) {
      if (!ref.mounted) rethrow;
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Test harness: simulate Contractor confirming the current revision.
  Future<void> simulateContractorConfirmation({required int revision}) async {
    final current = state.value;
    if (current == null) return;

    final repository = ref.read(agreementRepositoryProvider);
    state = const AsyncValue.loading();
    try {
      final updated = await repository.simulateContractorConfirmation(
        agreementId: current.id,
        revision: revision,
      );
      if (!ref.mounted) return;
      state = AsyncValue.data(updated);
    } catch (e, st) {
      if (!ref.mounted) rethrow;
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Test harness: simulate an agreement revision/amendment (e.g. revision 1 -> 2).
  /// Verifies that prior Owner confirmations become stale and re-confirm is required.
  Future<void> simulateAgreementRevision({required String reason}) async {
    final current = state.value;
    if (current == null) return;

    final repository = ref.read(agreementRepositoryProvider);
    state = const AsyncValue.loading();
    try {
      final updated = await repository.simulateAgreementRevision(
        agreementId: current.id,
        amendmentReason: reason,
      );
      if (!ref.mounted) return;
      state = AsyncValue.data(updated);
    } catch (e, st) {
      if (!ref.mounted) rethrow;
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Owner revises and reissues the agreement via real backend endpoint.
  Future<void> reviseAgreement([String? reason, int? agreedContractSumMinorUnits]) async {
    final current = state.value;
    if (current == null) return;

    final repository = ref.read(agreementRepositoryProvider);
    state = const AsyncValue.loading();
    try {
      final updated = await repository.reviseAgreement(
        agreementId: current.id,
        agreedContractSumMinorUnits:
            agreedContractSumMinorUnits ?? current.agreedAmountMinorUnits,
        amendmentReason: reason,
      );
      if (!ref.mounted) return;
      state = AsyncValue.data(updated);
    } catch (e, st) {
      if (!ref.mounted) rethrow;
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Owner cancels a pending contract award before activation.
  Future<AgreementDraft?> cancelAgreement(String reason) async {
    final current = state.value;
    if (current == null) return null;

    final repository = ref.read(agreementRepositoryProvider);
    state = const AsyncValue.loading();
    try {
      final cancelled = await repository.cancelAgreement(
        agreementId: current.id,
        reason: reason,
      );
      if (!ref.mounted) return cancelled;
      state = AsyncValue.data(cancelled);
      return cancelled;
    } catch (e, st) {
      if (!ref.mounted) rethrow;
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Explicit Owner quotation selection action (Workflow T05).
  Future<AgreementDraft> selectQuotationForAward({
    required String projectId,
    required String quotationId,
    required int quotationVersion,
    required String contractorId,
    String? tenderId,
  }) async {
    final repository = ref.read(agreementRepositoryProvider);
    state = const AsyncValue.loading();
    try {
      final agreement = await repository.selectQuotationForAward(
        projectId: projectId,
        quotationId: quotationId,
        quotationVersion: quotationVersion,
        contractorId: contractorId,
        tenderId: tenderId,
      );
      if (!ref.mounted) return agreement;
      state = AsyncValue.data(agreement);
      return agreement;
    } catch (e, st) {
      if (!ref.mounted) rethrow;
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Authoritatively transitions a dual-confirmed agreement into ACTIVE project status.
  Future<void> activateAuthoritatively() async {
    final current = state.value;
    if (current == null) return;

    final repository = ref.read(agreementRepositoryProvider);
    state = const AsyncValue.loading();
    try {
      final updated = await repository.activateAgreementAuthoritatively(
        agreementId: current.id,
      );
      if (!ref.mounted) return;
      state = AsyncValue.data(updated);
      ref.invalidate(ownerProjectsProvider);
      ref.invalidate(ownerDraftsListProvider);
    } catch (e, st) {
      if (!ref.mounted) rethrow;
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final agreementDraftProvider = NotifierProvider.family<
    AgreementDraftNotifier,
    AsyncValue<AgreementDraft?>,
    AgreementDraftParams>(
  (params) => AgreementDraftNotifier(params),
);

/// AI 06 Agreement Explainer Provider.
/// Automatically re-evaluates when the selected language changes.
final aiAgreementExplainerProvider =
    FutureProvider.family<AiAgreementSummary, String>(
  (ref, agreementId) async {
    final language = ref.watch(aiAgreementLanguageProvider);
    final repository = ref.watch(agreementRepositoryProvider);
    return repository.getAiAgreementExplanation(
      agreementId: agreementId,
      language: language,
    );
  },
);
