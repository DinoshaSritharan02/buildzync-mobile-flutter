import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../projects/presentation/providers/project_draft_providers.dart';
import '../../data/repositories/fake_quotation_repository.dart';
import '../../data/repositories/i_quotation_repository.dart';
import '../../data/repositories/quotation_repository_impl.dart';
import '../../domain/models/ai_quotation_analysis.dart';
import '../../domain/models/owner_quotation.dart';
import '../../domain/models/quotation_clarification.dart';

/// Provider checking whether Quotation operations run in mock mode.
final isMockQuotationsEnabledProvider = Provider<bool>((ref) {
  return ref.watch(isMockAuthEnabledProvider);
});

/// Shared in-memory fake repository for Quotations in mock/development mode.
final fakeQuotationRepositoryProvider = Provider<FakeQuotationRepository>((ref) {
  return FakeQuotationRepository(seedInitialData: true);
});

/// Quotation Repository Provider (switches between Fake and Dio implementation).
final quotationRepositoryProvider = Provider<IQuotationRepository>((ref) {
  final isMock = ref.watch(isMockQuotationsEnabledProvider);
  if (isMock) {
    return ref.watch(fakeQuotationRepositoryProvider);
  }
  final dio = ref.watch(dioProvider);
  return QuotationRepositoryImpl(dio);
});

/// View mode notifier for Quotation Inbox (Card View vs Side-by-Side Comparison Matrix).
class QuotationComparisonViewModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void setComparing(bool value) => state = value;
}

final quotationComparisonViewModeProvider =
    NotifierProvider<QuotationComparisonViewModeNotifier, bool>(
  QuotationComparisonViewModeNotifier.new,
);

/// Riverpod 3 Notifier managing the list of received quotations for a project.
class QuotationInboxNotifier
    extends Notifier<AsyncValue<List<OwnerQuotation>>> {
  final String projectId;

  QuotationInboxNotifier(this.projectId);

  @override
  AsyncValue<List<OwnerQuotation>> build() {
    final repository = ref.read(quotationRepositoryProvider);
    if (repository is FakeQuotationRepository) {
      final syncData = repository.getQuotationsForProjectSync(projectId);
      return AsyncValue.data(syncData);
    }
    _loadQuotations();
    return const AsyncValue.loading();
  }

  Future<void> _loadQuotations() async {
    final repository = ref.read(quotationRepositoryProvider);
    try {
      final quotes = await repository.getQuotationsForProject(projectId);
      if (!ref.mounted) return;
      state = AsyncValue.data(quotes);
    } catch (e, st) {
      if (!ref.mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    await _loadQuotations();
  }
}

final quotationInboxProvider = NotifierProvider.family<
    QuotationInboxNotifier, AsyncValue<List<OwnerQuotation>>, String>(
  (projectId) => QuotationInboxNotifier(projectId),
);

/// Riverpod 3 Notifier managing a single Quotation and its BOQ / clarifications.
class QuotationDetailNotifier
    extends Notifier<AsyncValue<OwnerQuotation?>> {
  final String quoteId;

  QuotationDetailNotifier(this.quoteId);

  @override
  AsyncValue<OwnerQuotation?> build() {
    final repository = ref.read(quotationRepositoryProvider);
    if (repository is FakeQuotationRepository) {
      final syncData = repository.getQuotationByIdSync(quoteId);
      if (syncData != null) {
        return AsyncValue.data(syncData);
      }
    }
    _loadDetail();
    return const AsyncValue.loading();
  }

  Future<void> _loadDetail() async {
    final repository = ref.read(quotationRepositoryProvider);
    try {
      final quote = await repository.getQuotationById(quoteId);
      if (!ref.mounted) return;
      state = AsyncValue.data(quote);
    } catch (e, st) {
      if (!ref.mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    await _loadDetail();
  }

  /// Post a clarification question to the contractor and update local state immediately.
  Future<bool> sendClarification(String messageText) async {
    final text = messageText.trim();
    if (text.isEmpty) return false;

    final repository = ref.read(quotationRepositoryProvider);
    try {
      final newMsg = await repository.addClarification(
        quoteId: quoteId,
        messageText: text,
      );

      final current = state.value;
      if (current != null && ref.mounted) {
        final updatedMsgs = List<QuotationClarificationMessage>.from(
          current.clarificationMessages,
        )..add(newMsg);
        state = AsyncValue.data(
          current.copyWith(clarificationMessages: updatedMsgs),
        );
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Formally mark quotation as rejected.
  Future<bool> rejectQuotation(String reason) async {
    final repository = ref.read(quotationRepositoryProvider);
    try {
      await repository.rejectQuotation(
        quoteId: quoteId,
        reason: reason,
      );
      final current = state.value;
      if (current != null && ref.mounted) {
        state = AsyncValue.data(
          current.copyWith(status: QuotationStatus.rejected),
        );
      }
      return true;
    } catch (e) {
      return false;
    }
  }
}

final quotationDetailProvider = NotifierProvider.family<
    QuotationDetailNotifier, AsyncValue<OwnerQuotation?>, String>(
  (quoteId) => QuotationDetailNotifier(quoteId),
);

/// AI 04 Quotation Comparator Provider:
/// Synthesizes multi-bid comparison highlights and top pick recommendation.
final aiQuotationComparatorProvider = FutureProvider.family<
    AiQuotationComparisonSummary, String>((ref, projectId) async {
  final repository = ref.watch(quotationRepositoryProvider);
  final quotesAsync = ref.watch(quotationInboxProvider(projectId));
  final quotes = quotesAsync.value ?? [];

  if (quotes.isEmpty) {
    return AiQuotationComparisonSummary.empty();
  }

  final currentDraftState = ref.watch(currentDraftNotifierProvider(projectId));
  final ownerBudgetMinorUnits = currentDraftState.draft.budgetMinorUnits;

  return repository.compareQuotations(
    projectId: projectId,
    quotes: quotes,
    ownerBudgetMinorUnits: ownerBudgetMinorUnits,
  );
});

/// AI 05 BOQ Risk Detector Provider:
/// Audits line items, unpriced gaps, and exclusions for a single quote.
final aiQuotationRiskProvider = FutureProvider.family<
    AiQuotationAnalysis, String>((ref, quoteId) async {
  final repository = ref.watch(quotationRepositoryProvider);
  final quoteAsync = ref.watch(quotationDetailProvider(quoteId));
  final quote = quoteAsync.value;

  if (quote == null) {
    return const AiQuotationAnalysis(
      quotationId: '',
      riskLevel: AiRiskLevel.low,
      completenessScore: 100,
      summaryText: 'Quotation details unavailable.',
    );
  }

  final peerQuotes = ref
          .watch(quotationInboxProvider(quote.projectId))
          .value ??
      [];

  final currentDraftState =
      ref.watch(currentDraftNotifierProvider(quote.projectId));
  final ownerBudgetMinorUnits = currentDraftState.draft.budgetMinorUnits;

  return repository.analyzeQuotation(
    quoteId: quoteId,
    quote: quote,
    peerQuotes: peerQuotes,
    ownerBudgetMinorUnits: ownerBudgetMinorUnits,
  );
});
