import 'package:buildzync_mobile_flutter/features/quotations/data/repositories/fake_quotation_repository.dart';
import 'package:buildzync_mobile_flutter/features/quotations/domain/models/boq_line_item.dart';
import 'package:buildzync_mobile_flutter/features/quotations/domain/models/owner_quotation.dart';
import 'package:buildzync_mobile_flutter/features/quotations/domain/models/quotation_attachment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BoqLineItem Domain Tests', () {
    test('Correctly identifies unpriced items when amountMinorUnits is null', () {
      const pricedItem = BoqLineItem(
        id: 'boq_01',
        quotationId: 'q_01',
        title: 'Concrete Slabs',
        amountMinorUnits: 580000000,
        unitPriceMinorUnits: 580000000,
      );

      const unpricedItem = BoqLineItem(
        id: 'boq_02',
        quotationId: 'q_01',
        title: 'Soil Stabilization',
        amountMinorUnits: null,
        unitPriceMinorUnits: null,
        scopeNotes: 'Pending soil test',
      );

      expect(pricedItem.isUnpriced, isFalse);
      expect(pricedItem.amountLkr, equals(5800000.0));

      expect(unpricedItem.isUnpriced, isTrue);
      expect(unpricedItem.amountLkr, isNull);
      expect(unpricedItem.scopeNotes, equals('Pending soil test'));
    });

    test('BoqLineItem JSON serialization preserves null amount and properties', () {
      const item = BoqLineItem(
        id: 'boq_test',
        quotationId: 'q_test',
        title: 'Electrical Sub-panel',
        description: '3-phase distribution box',
        category: 'MEP / Electrical',
        quantity: 2,
        unit: 'Units',
        unitPriceMinorUnits: null,
        amountMinorUnits: null,
        scopeNotes: 'Provisional sum',
      );

      final json = item.toJson();
      expect(json['amountMinorUnits'], isNull);
      expect(json['title'], equals('Electrical Sub-panel'));

      final parsed = BoqLineItem.fromJson(json);
      expect(parsed.isUnpriced, isTrue);
      expect(parsed.amountMinorUnits, isNull);
      expect(parsed.category, equals('MEP / Electrical'));
    });
  });

  group('OwnerQuotation Domain Tests', () {
    test('Calculates unpriced items count and titles correctly', () {
      final now = DateTime.now();
      final quote = OwnerQuotation(
        id: 'q_audit',
        projectId: 'p_01',
        tenderId: 't_01',
        contractorId: 'c_01',
        contractorName: 'Test Builders',
        contractorGrade: 'CIDA C1',
        version: 1,
        totalAmountMinorUnits: 1500000000,
        durationMonths: 12,
        proposedStartDate: now,
        proposedEndDate: now.add(const Duration(days: 365)),
        validityDate: now.add(const Duration(days: 30)),
        lineItems: const [
          BoqLineItem(
            id: 'b1',
            quotationId: 'q_audit',
            title: 'Earth Retaining Wall',
            amountMinorUnits: null, // UNPRICED
          ),
          BoqLineItem(
            id: 'b2',
            quotationId: 'q_audit',
            title: 'Roof Structure',
            amountMinorUnits: 400000000, // PRICED
          ),
          BoqLineItem(
            id: 'b3',
            quotationId: 'q_audit',
            title: 'Anti-Termite Treatment',
            amountMinorUnits: null, // UNPRICED
          ),
        ],
        submittedAt: now,
      );

      expect(quote.hasUnpricedItems, isTrue);
      expect(quote.unpricedLineItemsCount, equals(2));
      expect(
        quote.unpricedItemTitles,
        containsAll(['Earth Retaining Wall', 'Anti-Termite Treatment']),
      );
      expect(quote.totalAmountLkr, equals(15000000.0));
    });

    test('OwnerQuotation JSON roundtrip preserves status and attachments', () {
      final now = DateTime.now();
      final quote = OwnerQuotation(
        id: 'q_roundtrip',
        projectId: 'p_roundtrip',
        tenderId: 't_roundtrip',
        contractorId: 'c_01',
        contractorName: 'Prime Builders',
        version: 2,
        totalAmountMinorUnits: 2000000000,
        durationMonths: 10,
        proposedStartDate: now,
        proposedEndDate: now.add(const Duration(days: 300)),
        validityDate: now.add(const Duration(days: 45)),
        status: QuotationStatus.underReview,
        attachments: [
          QuotationAttachment(
            id: 'att_01',
            name: 'BOQ_Schedule.pdf',
            type: 'pdf',
            sizeBytes: 1500000,
          ),
        ],
        inclusions: const ['Full structural guarantee'],
        exclusions: const ['Municipal approval fee'],
        submittedAt: now,
      );

      final json = quote.toJson();
      final parsed = OwnerQuotation.fromJson(json);

      expect(parsed.id, equals('q_roundtrip'));
      expect(parsed.version, equals(2));
      expect(parsed.status, equals(QuotationStatus.underReview));
      expect(parsed.attachments.length, equals(1));
      expect(parsed.attachments.first.name, equals('BOQ_Schedule.pdf'));
      expect(parsed.inclusions.length, equals(1));
      expect(parsed.exclusions.length, equals(1));
    });
  });

  group('FakeQuotationRepository Domain & AI Advisory Tests', () {
    late FakeQuotationRepository repo;

    setUp(() {
      repo = FakeQuotationRepository(seedInitialData: true);
    });

    test('Seeds 3 competitive bids for draft_colombo_villa_01', () async {
      final quotes =
          await repo.getQuotationsForProject('draft_colombo_villa_01');

      expect(quotes.length, equals(3));

      final pb = quotes.firstWhere((q) => q.contractorName.contains('PrimeBuild'));
      final lh = quotes.firstWhere((q) => q.contractorName.contains('Lanka Heritage'));
      final ap = quotes.firstWhere((q) => q.contractorName.contains('Apex'));

      expect(pb.hasUnpricedItems, isFalse);
      expect(pb.attachments.length, equals(2));

      expect(lh.hasUnpricedItems, isTrue);
      expect(lh.unpricedLineItemsCount, equals(1));
      expect(lh.unpricedItemTitles, contains('Soil Stabilization & Anti-Termite Treatment'));

      expect(ap.durationMonths, equals(11));
      expect(ap.totalAmountMinorUnits, equals(1780000000));
    });

    test('Returns empty list for draft_empty_01 project', () async {
      final quotes = await repo.getQuotationsForProject('draft_empty_01');
      expect(quotes, isEmpty);
    });

    test('AI Comparator synthesizes multi-bid spread accurately', () async {
      final quotes =
          await repo.getQuotationsForProject('draft_colombo_villa_01');
      final comp = await repo.compareQuotations(
        projectId: 'draft_colombo_villa_01',
        quotes: quotes,
        ownerBudgetMinorUnits: 1900000000,
      );

      expect(comp.recommendedInspectFirstId, isNotEmpty);
      expect(comp.comparisonHighlights.length, greaterThanOrEqualTo(2));
      expect(
        comp.comparisonHighlights.any((h) => h.contains('Lowest headline price: Apex')),
        isTrue,
      );
      expect(
        comp.comparisonHighlights.any((h) => h.contains('unpriced BOQ items')),
        isTrue,
      );
    });

    test('AI BOQ Risk Detector penalizes unpriced items with critical alerts', () async {
      final quotes =
          await repo.getQuotationsForProject('draft_colombo_villa_01');
      final unpricedQuote =
          quotes.firstWhere((q) => q.contractorName.contains('Lanka Heritage'));

      final analysis = await repo.analyzeQuotation(
        quoteId: unpricedQuote.id,
        quote: unpricedQuote,
        peerQuotes: quotes,
      );

      expect(analysis.riskAlerts.length, greaterThanOrEqualTo(1));
      expect(
        analysis.riskAlerts.any((a) => a.contains('An unpriced item is NOT LKR 0')),
        isTrue,
      );
      expect(analysis.suggestedQuestions.length, greaterThanOrEqualTo(1));
    });

    test('addClarification persists new message into quotation thread', () async {
      final quote =
          await repo.getQuotationById('quote_primebuild_v1');
      expect(quote, isNotNull);
      final initialCount = quote!.clarificationMessages.length;

      final newMsg = await repo.addClarification(
        quoteId: 'quote_primebuild_v1',
        messageText: 'Please verify if site access for 10-wheeler trucks is included.',
      );

      expect(newMsg.messageText, contains('10-wheeler'));
      expect(newMsg.isOwner, isTrue);

      final updatedQuote =
          await repo.getQuotationById('quote_primebuild_v1');
      expect(updatedQuote!.clarificationMessages.length, equals(initialCount + 1));
    });

    test('rejectQuotation marks quotation status as rejected', () async {
      await repo.rejectQuotation(
        quoteId: 'quote_apex_v1',
        reason: 'Duration exceeds preferred milestones',
      );

      final updatedQuote = await repo.getQuotationById('quote_apex_v1');
      expect(updatedQuote!.status, equals(QuotationStatus.rejected));
    });
  });
}
