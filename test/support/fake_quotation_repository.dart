import 'package:buildzync_mobile_flutter/features/quotations/domain/models/ai_quotation_analysis.dart';
import 'package:buildzync_mobile_flutter/features/quotations/domain/models/boq_line_item.dart';
import 'package:buildzync_mobile_flutter/features/quotations/domain/models/owner_quotation.dart';
import 'package:buildzync_mobile_flutter/features/quotations/domain/models/quotation_attachment.dart';
import 'package:buildzync_mobile_flutter/features/quotations/domain/models/quotation_clarification.dart';
import 'package:buildzync_mobile_flutter/features/quotations/data/repositories/i_quotation_repository.dart';

/// Seeded in-memory fake repository for Owner Quotations in development and testing.
class FakeQuotationRepository implements IQuotationRepository {
  final Map<String, List<OwnerQuotation>> _quotesByProjectId = {};

  FakeQuotationRepository({bool seedInitialData = true}) {
    if (seedInitialData) {
      _seedSampleData();
    }
  }

  void _seedSampleData() {
    final now = DateTime.now();

    // 1. Multi-Bid Competitive Tender for draft_colombo_villa_01 (3 bids received)
    final colomboQuotes = [
      OwnerQuotation(
        id: 'quote_primebuild_v1',
        projectId: 'draft_colombo_villa_01',
        tenderId: 'tender_colombo_01',
        contractorId: 'contractor_primebuild_01',
        contractorName: 'PrimeBuild Construction Ltd',
        contractorLogo: 'assets/images/phase1/contractor_logo.png',
        contractorGrade: 'CIDA C1',
        version: 1,
        totalAmountMinorUnits: 1820000000, // LKR 18,200,000.00
        durationMonths: 12,
        proposedStartDate: now.add(const Duration(days: 14)),
        proposedEndDate: now.add(const Duration(days: 379)),
        validityDate: now.add(const Duration(days: 45)),
        status: QuotationStatus.submitted,
        lineItems: const [
          BoqLineItem(
            id: 'boq_pb_01',
            quotationId: 'quote_primebuild_v1',
            title: 'Substructure & Foundation Works',
            description: 'Excavation, mass concrete (Grade 20) and reinforced concrete strip footings.',
            category: 'Substructure',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 420000000,
            amountMinorUnits: 420000000,
            orderIndex: 1,
          ),
          BoqLineItem(
            id: 'boq_pb_02',
            quotationId: 'quote_primebuild_v1',
            title: 'Reinforced Concrete Superstructure',
            description: 'Grade 25/30 concrete columns, beams, suspended floor slab and staircases.',
            category: 'Superstructure',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 580000000,
            amountMinorUnits: 580000000,
            orderIndex: 2,
          ),
          BoqLineItem(
            id: 'boq_pb_03',
            quotationId: 'quote_primebuild_v1',
            title: 'Brick Masonry & External Plastering',
            description: 'Solid engineering brick external walls (225mm) and internal partitions (112mm).',
            category: 'Masonry',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 290000000,
            amountMinorUnits: 290000000,
            orderIndex: 3,
          ),
          BoqLineItem(
            id: 'boq_pb_04',
            quotationId: 'quote_primebuild_v1',
            title: 'Roofing & Zinc-Aluminium Truss System',
            description: 'Treated timber/zinc-aluminium trusses, insulated foil and clay roofing tiles.',
            category: 'Roofing',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 240000000,
            amountMinorUnits: 240000000,
            orderIndex: 4,
          ),
          BoqLineItem(
            id: 'boq_pb_05',
            quotationId: 'quote_primebuild_v1',
            title: 'Electrical Installation & Distribution Board',
            description: 'Conduit wiring, modular switches, MCBs and earth leakage circuit breakers.',
            category: 'MEP / Electrical',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 150000000,
            amountMinorUnits: 150000000,
            orderIndex: 5,
          ),
          BoqLineItem(
            id: 'boq_pb_06',
            quotationId: 'quote_primebuild_v1',
            title: 'Internal & External Finishes & Painting',
            description: 'Porcelain floor tiles, skim coat and 3 coats of premium emulsion paint.',
            category: 'Finishes',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 140000000,
            amountMinorUnits: 140000000,
            orderIndex: 6,
          ),
        ],
        attachments: [
          QuotationAttachment(
            id: 'att_pb_01',
            name: 'PrimeBuild_BOQ_Breakdown_v1.pdf',
            type: 'pdf',
            sizeBytes: 2400000,
            uploadedAt: now.subtract(const Duration(days: 1)),
          ),
          QuotationAttachment(
            id: 'att_pb_02',
            name: 'PrimeBuild_Structural_Warranty.pdf',
            type: 'pdf',
            sizeBytes: 1100000,
            uploadedAt: now.subtract(const Duration(days: 1)),
          ),
        ],
        inclusions: const [
          'Full structural warranty for 10 years and waterproofing warranty for 5 years.',
          'Comprehensive all-risk contractor insurance coverage throughout construction.',
          'Dedicated CIDA qualified site supervisor on duty daily.',
        ],
        exclusions: const [
          'External boundary landscaping beyond 5m building perimeter.',
        ],
        clarificationMessages: [
          QuotationClarificationMessage(
            id: 'clar_pb_01',
            quotationId: 'quote_primebuild_v1',
            authorName: 'Project Owner',
            authorRole: 'OWNER',
            isOwner: true,
            messageText: 'Could you confirm whether the clay roofing tiles are imported or locally manufactured?',
            sentAt: now.subtract(const Duration(hours: 18)),
          ),
        ],
        submittedAt: now.subtract(const Duration(days: 1)),
      ),

      OwnerQuotation(
        id: 'quote_lankaheritage_v1',
        projectId: 'draft_colombo_villa_01',
        tenderId: 'tender_colombo_01',
        contractorId: 'contractor_lankaheritage_02',
        contractorName: 'Lanka Heritage Builders',
        contractorLogo: 'assets/images/phase1/contractor_logo.png',
        contractorGrade: 'CIDA C2',
        version: 1,
        totalAmountMinorUnits: 1950000000, // LKR 19,500,000.00
        durationMonths: 14,
        proposedStartDate: now.add(const Duration(days: 20)),
        proposedEndDate: now.add(const Duration(days: 445)),
        validityDate: now.add(const Duration(days: 30)),
        status: QuotationStatus.submitted,
        lineItems: const [
          BoqLineItem(
            id: 'boq_lh_01',
            quotationId: 'quote_lankaheritage_v1',
            title: 'Substructure & Foundation Works',
            description: 'Pad footings and reinforced ground tie beams.',
            category: 'Substructure',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 460000000,
            amountMinorUnits: 460000000,
            orderIndex: 1,
          ),
          BoqLineItem(
            id: 'boq_lh_02',
            quotationId: 'quote_lankaheritage_v1',
            title: 'Soil Stabilization & Anti-Termite Treatment',
            description: 'Subterranean chemical barrier injection and compaction verification.',
            category: 'Substructure',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: null, // UNPRICED
            amountMinorUnits: null, // UNPRICED
            scopeNotes: 'Pending site geotechnical test results; not included in headline sum.',
            orderIndex: 2,
          ),
          BoqLineItem(
            id: 'boq_lh_03',
            quotationId: 'quote_lankaheritage_v1',
            title: 'Reinforced Concrete Superstructure',
            description: 'C25 concrete framing, slabs, and cantilever balconies.',
            category: 'Superstructure',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 620000000,
            amountMinorUnits: 620000000,
            orderIndex: 3,
          ),
          BoqLineItem(
            id: 'boq_lh_04',
            quotationId: 'quote_lankaheritage_v1',
            title: 'Clay Tile Roofing & Ceiling Works',
            description: 'Traditional Calicut tiles with asbestos-free ceiling boards.',
            category: 'Roofing',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 280000000,
            amountMinorUnits: 280000000,
            orderIndex: 4,
          ),
          BoqLineItem(
            id: 'boq_lh_05',
            quotationId: 'quote_lankaheritage_v1',
            title: 'Electrical Installation & Distribution Board',
            description: 'Concealed wiring, 3-phase DB, and earthing pit.',
            category: 'MEP / Electrical',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 190000000,
            amountMinorUnits: 190000000,
            orderIndex: 5,
          ),
          BoqLineItem(
            id: 'boq_lh_06',
            quotationId: 'quote_lankaheritage_v1',
            title: 'Plumbing, Sanitary Ware & Finishes',
            description: 'Rocell porcelain fixtures, PVC drainage lines, and brass taps.',
            category: 'Plumbing',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 400000000,
            amountMinorUnits: 400000000,
            orderIndex: 6,
          ),
        ],
        attachments: [
          QuotationAttachment(
            id: 'att_lh_01',
            name: 'LankaHeritage_BOQ_Draft.pdf',
            type: 'pdf',
            sizeBytes: 1800000,
            uploadedAt: now.subtract(const Duration(days: 2)),
          ),
        ],
        inclusions: const [
          'All statutory municipal inspection coordination and CIDA compliance records.',
          'Complete Rocell Grade-A sanitary fittings and warranty.',
        ],
        exclusions: const [
          'Anti-termite chemical injection and soil stabilization (Unpriced line item).',
          'Council main sewer connection tariffs and utility deposit fees.',
        ],
        clarificationMessages: const [],
        submittedAt: now.subtract(const Duration(days: 2)),
      ),

      OwnerQuotation(
        id: 'quote_apex_v1',
        projectId: 'draft_colombo_villa_01',
        tenderId: 'tender_colombo_01',
        contractorId: 'contractor_apex_04',
        contractorName: 'Apex Urban Contractors',
        contractorLogo: 'assets/images/phase1/contractor_logo.png',
        contractorGrade: 'CIDA C3',
        version: 1,
        totalAmountMinorUnits: 1780000000, // LKR 17,800,000.00 (Lowest Headline Price)
        durationMonths: 11, // Shortest Duration
        proposedStartDate: now.add(const Duration(days: 10)),
        proposedEndDate: now.add(const Duration(days: 345)),
        validityDate: now.add(const Duration(days: 21)),
        status: QuotationStatus.submitted,
        lineItems: const [
          BoqLineItem(
            id: 'boq_ap_01',
            quotationId: 'quote_apex_v1',
            title: 'Substructure & Foundation Works',
            description: 'Excavation and reinforced column footings.',
            category: 'Substructure',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 390000000,
            amountMinorUnits: 390000000,
            orderIndex: 1,
          ),
          BoqLineItem(
            id: 'boq_ap_02',
            quotationId: 'quote_apex_v1',
            title: 'Superstructure Concrete & Brickwork',
            description: 'Framing, slabs and cement brick walls.',
            category: 'Superstructure',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 550000000,
            amountMinorUnits: 550000000,
            orderIndex: 2,
          ),
          BoqLineItem(
            id: 'boq_ap_03',
            quotationId: 'quote_apex_v1',
            title: 'Zinc-Aluminium Roofing System',
            description: 'Amano 0.47mm roofing sheets with polyurethane insulation.',
            category: 'Roofing',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 210000000,
            amountMinorUnits: 210000000,
            orderIndex: 3,
          ),
          BoqLineItem(
            id: 'boq_ap_04',
            quotationId: 'quote_apex_v1',
            title: 'Electrical Conduit & Wiring',
            description: 'Conduit laying and sub-board setup (fixtures excluded).',
            category: 'MEP / Electrical',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 130000000,
            amountMinorUnits: 130000000,
            orderIndex: 4,
          ),
          BoqLineItem(
            id: 'boq_ap_05',
            quotationId: 'quote_apex_v1',
            title: 'Plumbing & Drainage Works',
            description: 'Pipes, gullies, soakage pit and septic tank construction.',
            category: 'Plumbing',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 220000000,
            amountMinorUnits: 220000000,
            orderIndex: 5,
          ),
          BoqLineItem(
            id: 'boq_ap_06',
            quotationId: 'quote_apex_v1',
            title: 'Finishes, Skim Coat & Emulsion Paint',
            description: 'Cement skim coat and standard interior painting.',
            category: 'Finishes',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 280000000,
            amountMinorUnits: 280000000,
            orderIndex: 6,
          ),
        ],
        attachments: [
          QuotationAttachment(
            id: 'att_ap_01',
            name: 'Apex_BOQ_Schedule.pdf',
            type: 'pdf',
            sizeBytes: 1500000,
            uploadedAt: now.subtract(const Duration(days: 3)),
          ),
        ],
        inclusions: const [
          'Fast-track 11-month completion program with dual work crews.',
          'Structural guarantee conforming to CIDA Grade 3 regulations.',
        ],
        exclusions: const [
          'Temporary electricity generator fuel and hire costs during load shedding.',
          'Site CCTV security surveillance cameras.',
          'Municipal planning clearance fee settlements.',
        ],
        clarificationMessages: const [],
        submittedAt: now.subtract(const Duration(days: 3)),
      ),
    ];

    _quotesByProjectId['draft_colombo_villa_01'] = colomboQuotes;

    // 2. Direct Request project with 1 quote
    final directQuotes = [
      OwnerQuotation(
        id: 'quote_direct_kandy_01',
        projectId: 'draft_direct_kandy_01',
        tenderId: 'tender_direct_01',
        contractorId: 'contractor_primebuild_01',
        contractorName: 'PrimeBuild Construction Ltd',
        contractorLogo: 'assets/images/phase1/contractor_logo.png',
        contractorGrade: 'CIDA C1',
        version: 1,
        totalAmountMinorUnits: 2250000000, // LKR 22.5M
        durationMonths: 15,
        proposedStartDate: now.add(const Duration(days: 30)),
        proposedEndDate: now.add(const Duration(days: 485)),
        validityDate: now.add(const Duration(days: 60)),
        status: QuotationStatus.submitted,
        lineItems: const [
          BoqLineItem(
            id: 'boq_dir_01',
            quotationId: 'quote_direct_kandy_01',
            title: 'Hillside Earth Retaining Wall & Substructure',
            description: 'Reinforced concrete retaining wall for sloping terrain in Kandy.',
            category: 'Substructure',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 750000000,
            amountMinorUnits: 750000000,
            orderIndex: 1,
          ),
          BoqLineItem(
            id: 'boq_dir_02',
            quotationId: 'quote_direct_kandy_01',
            title: 'Superstructure & Roofing',
            description: 'Two-storey structural frame with timber ceiling and clay roof.',
            category: 'Superstructure',
            quantity: 1,
            unit: 'Item',
            unitPriceMinorUnits: 1500000000,
            amountMinorUnits: 1500000000,
            orderIndex: 2,
          ),
        ],
        attachments: [
          QuotationAttachment(
            id: 'att_dir_01',
            name: 'Kandy_Hillside_Retaining_Specs.pdf',
            type: 'pdf',
            sizeBytes: 3200000,
            uploadedAt: now.subtract(const Duration(days: 2)),
          ),
        ],
        inclusions: const [
          'Hillside geotechnical engineering monitoring and certified structural sign-off.',
        ],
        exclusions: const [
          'Access road reinforcement beyond property boundary.',
        ],
        clarificationMessages: const [],
        submittedAt: now.subtract(const Duration(days: 2)),
      ),
    ];
    _quotesByProjectId['draft_direct_kandy_01'] = directQuotes;

    // 3. Empty project for empty state testing
    _quotesByProjectId['draft_empty_01'] = [];
  }

  /// Synchronous getter for Riverpod initial state in dev/test modes
  List<OwnerQuotation> getQuotationsForProjectSync(String projectId) {
    return _quotesByProjectId[projectId] ?? [];
  }

  /// Synchronous getter for a single quotation by ID
  OwnerQuotation? getQuotationByIdSync(String quoteId) {
    for (final list in _quotesByProjectId.values) {
      for (final q in list) {
        if (q.id == quoteId) return q;
      }
    }
    return null;
  }

  @override
  Future<List<OwnerQuotation>> getQuotationsForProject(String projectId) async {
    return getQuotationsForProjectSync(projectId);
  }

  @override
  Future<OwnerQuotation?> getQuotationById(String quoteId) async {
    return getQuotationByIdSync(quoteId);
  }

  @override
  Future<AiQuotationComparisonSummary> compareQuotations({
    required String projectId,
    required List<OwnerQuotation> quotes,
    int? ownerBudgetMinorUnits,
  }) async {
    if (quotes.isEmpty) {
      return AiQuotationComparisonSummary.empty();
    }

    OwnerQuotation bestCandidate = quotes.first;
    int bestComposite = -999;
    OwnerQuotation lowestBid = quotes.first;
    OwnerQuotation highestBid = quotes.first;
    int unpricedQuoteCount = 0;

    for (final q in quotes) {
      if (q.totalAmountMinorUnits < lowestBid.totalAmountMinorUnits) {
        lowestBid = q;
      }
      if (q.totalAmountMinorUnits > highestBid.totalAmountMinorUnits) {
        highestBid = q;
      }
      if (q.hasUnpricedItems) {
        unpricedQuoteCount++;
      }

      int score = 80;
      if (!q.hasUnpricedItems) score += 15;
      if (q.attachments.isNotEmpty) score += 5;
      score -= q.exclusions.length * 3;

      if (ownerBudgetMinorUnits != null && ownerBudgetMinorUnits > 0) {
        if (q.totalAmountMinorUnits <= ownerBudgetMinorUnits) {
          score += 8;
        }
      }

      if (score > bestComposite) {
        bestComposite = score;
        bestCandidate = q;
      }
    }

    final highlights = <String>[
      'Lowest headline price: ${lowestBid.contractorName} (LKR ${(lowestBid.totalAmountMinorUnits / 100000000.0).toStringAsFixed(1)}M).',
      'Most complete & lowest-risk bid: ${bestCandidate.contractorName} (v${bestCandidate.version}, ${bestCandidate.attachments.length} attachments).',
      if (unpricedQuoteCount > 0)
        '$unpricedQuoteCount of ${quotes.length} bids have unpriced BOQ items — clarify before comparing totals.',
    ];

    final summary = bestCandidate.id == lowestBid.id
        ? '${bestCandidate.contractorName} currently offers both the lowest headline total and strongest BOQ completeness.'
        : '${lowestBid.contractorName} is lowest in headline price, but ${bestCandidate.contractorName} has fewer hidden pricing gaps. Inspect ${bestCandidate.contractorName} first.';

    return AiQuotationComparisonSummary(
      recommendedInspectFirstId: bestCandidate.id,
      recommendedInspectFirstName: bestCandidate.contractorName,
      summaryText: summary,
      comparisonHighlights: highlights,
      lowestBidQuoteId: lowestBid.id,
      highestBidQuoteId: highestBid.id,
      medianAmountMinorUnits: (lowestBid.totalAmountMinorUnits + highestBid.totalAmountMinorUnits) ~/ 2,
    );
  }

  @override
  Future<AiQuotationAnalysis> analyzeQuotation({
    required String quoteId,
    required OwnerQuotation quote,
    List<OwnerQuotation> peerQuotes = const [],
    int? ownerBudgetMinorUnits,
  }) async {
    final alerts = <String>[];
    final positives = <String>[];
    final questions = <String>[];
    int score = 100;

    final unpricedItems = quote.unpricedItemTitles;
    if (unpricedItems.isNotEmpty) {
      score -= (unpricedItems.length * 15).clamp(15, 35);
      alerts.add(
        '${unpricedItems.length} unpriced BOQ item(s): ${unpricedItems.join(', ')}. An unpriced item is NOT LKR 0.',
      );
      questions.add(
        'Please provide a fixed LKR allowance or unit rate for ${unpricedItems.first} before we finalize.',
      );
    } else {
      positives.add('All ${quote.lineItems.length} BOQ line items carry explicit LKR amounts.');
    }

    if (quote.exclusions.isNotEmpty) {
      score -= (quote.exclusions.length * 4).clamp(4, 16);
      alerts.add(
        '${quote.exclusions.length} explicit exclusion(s) noted (${quote.exclusions.take(2).join('; ')}).',
      );
      questions.add(
        'Can you clarify estimated client-side cost or optional add-on pricing for: ${quote.exclusions.first}?',
      );
    }

    if (ownerBudgetMinorUnits != null && ownerBudgetMinorUnits > 0) {
      final ratio = quote.totalAmountMinorUnits / ownerBudgetMinorUnits.toDouble();
      if (ratio < 0.80) {
        score -= 10;
        alerts.add('Bid is significantly below target budget band — verify material grades & specifications.');
        questions.add('Could you list the specific cement, steel, and tile brands included at this price point?');
      } else if (ratio > 1.15) {
        score -= 8;
        alerts.add('Bid exceeds target budget by ${((ratio - 1) * 100).round()}%.');
      } else {
        positives.add('Total bid sits well within your target budget band.');
      }
    }

    if (quote.attachments.isNotEmpty) {
      positives.add('Includes ${quote.attachments.length} supporting PDF/schedule document(s) for verification.');
    } else {
      score -= 8;
      alerts.add('No supporting BOQ spreadsheet or work schedule PDF attached.');
      questions.add('Please attach your detailed milestone payment schedule & material specification sheet.');
    }

    if (questions.length < 3) {
      questions.add(
        'Does your ${quote.durationMonths}-month schedule factor in rainy-season curing and municipal inspection buffers?',
      );
    }
    if (questions.length < 3) {
      questions.add('Confirm structural & waterproofing warranty duration (months) post handover.');
    }

    score = score.clamp(35, 99);
    final riskLevel = score >= 80
        ? AiRiskLevel.low
        : (score >= 60 ? AiRiskLevel.medium : AiRiskLevel.high);

    final summary = riskLevel == AiRiskLevel.low
        ? 'Well-structured bid with transparent pricing and ${quote.attachments.length} attachment(s). Safe to proceed after checking inclusions.'
        : riskLevel == AiRiskLevel.medium
            ? 'Competitive bid, but ${alerts.length} scope/pricing gap(s) should be clarified via BOQ Q&A before awarding.'
            : 'Caution: high uncertainty due to ${alerts.length} critical gaps or unpriced line items. Request clarification before selection.';

    return AiQuotationAnalysis(
      quotationId: quote.id,
      riskLevel: riskLevel,
      completenessScore: score,
      summaryText: summary,
      riskAlerts: alerts,
      positivePoints: positives,
      suggestedQuestions: questions,
      attachmentNotes: quote.attachments.isNotEmpty
          ? 'Reviewed ${quote.attachments.map((a) => a.name).join(', ')} — verify rates match BOQ.'
          : null,
    );
  }

  @override
  Future<QuotationClarificationMessage> addClarification({
    required String quoteId,
    required String messageText,
  }) async {
    final now = DateTime.now();
    final newMsg = QuotationClarificationMessage(
      id: 'clar_${now.millisecondsSinceEpoch}',
      quotationId: quoteId,
      authorName: 'Project Owner',
      authorRole: 'OWNER',
      isOwner: true,
      messageText: messageText,
      sentAt: now,
    );

    // Update in memory
    for (final entry in _quotesByProjectId.entries) {
      final updatedList = entry.value.map((q) {
        if (q.id == quoteId) {
          final updatedMsgs = List<QuotationClarificationMessage>.from(q.clarificationMessages)
            ..add(newMsg);
          return q.copyWith(clarificationMessages: updatedMsgs);
        }
        return q;
      }).toList();
      _quotesByProjectId[entry.key] = updatedList;
    }

    return newMsg;
  }

  @override
  Future<void> rejectQuotation({
    required String quoteId,
    required String reason,
  }) async {
    for (final entry in _quotesByProjectId.entries) {
      final updatedList = entry.value.map((q) {
        if (q.id == quoteId) {
          return q.copyWith(status: QuotationStatus.rejected);
        }
        return q;
      }).toList();
      _quotesByProjectId[entry.key] = updatedList;
    }
  }
}
