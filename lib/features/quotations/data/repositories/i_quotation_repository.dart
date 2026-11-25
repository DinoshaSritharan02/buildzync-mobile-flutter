import '../../domain/models/ai_quotation_analysis.dart';
import '../../domain/models/owner_quotation.dart';
import '../../domain/models/quotation_clarification.dart';

/// Repository interface for Owner Quotation review, comparisons, and clarifications.
/// Aligned with Shared API Contract v2.4 (Section 04 Tendering & Structured Quotations).
abstract class IQuotationRepository {
  /// Fetch all submitted contractor quotations for a specific project.
  Future<List<OwnerQuotation>> getQuotationsForProject(String projectId);

  /// Fetch a specific quotation with its line items, attachments, and clarification thread.
  Future<OwnerQuotation?> getQuotationById(String quoteId);

  /// AI 04 Quotation Comparator: synthesize multi-bid spread and advisory insights.
  Future<AiQuotationComparisonSummary> compareQuotations({
    required String projectId,
    required List<OwnerQuotation> quotes,
    int? ownerBudgetMinorUnits,
  });

  /// AI 05 BOQ Risk Detector: audit line items, unpriced gaps, and exclusions.
  Future<AiQuotationAnalysis> analyzeQuotation({
    required String quoteId,
    required OwnerQuotation quote,
    List<OwnerQuotation> peerQuotes = const [],
    int? ownerBudgetMinorUnits,
  });

  /// Post a clarification query from Owner to the bidding contractor.
  Future<QuotationClarificationMessage> addClarification({
    required String quoteId,
    required String messageText,
  });

  /// Formally reject a quotation revision with a reason.
  Future<void> rejectQuotation({
    required String quoteId,
    required String reason,
  });
}
