import 'package:buildzync_mobile_flutter/core/utils/formatters.dart';
import '../../support/fake_ai_preaward_service.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/ai_budget_sanity.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/project_draft.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProjectDraft Domain Unit Tests (M2-06 / API v2.4)', () {
    test('createEmpty initializes an unbudgeted DRAFT with neutral defaults', () {
      final draft = ProjectDraft.createEmpty('draft_test_123');

      expect(draft.id, 'draft_test_123');
      expect(draft.status, 'DRAFT');
      expect(draft.district, 'Colombo');
      expect(draft.targetBudgetDisclosed, isFalse);
      expect(draft.durationMonths, 12);
      expect(draft.budgetMinorUnits, isNull);
      expect(draft.budgetLkr, isNull);
      expect(draft.attachments, isEmpty);
    });

    test('Step 1 validation enforces Title, District and min 10-char Scope', () {
      var draft = ProjectDraft.createEmpty('draft_val');

      // Initially title and scope are empty
      expect(draft.isValidStep1, isFalse);

      draft = draft.copyWith(title: 'Modern House');
      expect(draft.isValidStep1, isFalse); // Scope still empty

      draft = draft.copyWith(scopeDescription: 'Too short');
      expect(draft.isValidStep1, isFalse); // Length < 10

      draft = draft.copyWith(
          scopeDescription: 'Complete 2-storey residential construction');
      expect(draft.isValidStep1, isTrue);

      draft = draft.copyWith(district: '');
      expect(draft.isValidStep1, isFalse); // Empty district
    });

    test('Step 2 validation enforces positive Budget and valid Duration (3..36)', () {
      var draft = ProjectDraft.createEmpty('draft_fin');

      expect(draft.isValidStep2, isFalse); // Owner must enter a budget before proceeding.

      draft = draft.copyWith(budgetMinorUnits: 1850000000);
      expect(draft.isValidStep2, isTrue); // 18.5M LKR, 12 mo

      draft = draft.copyWith(budgetMinorUnits: 0);
      expect(draft.isValidStep2, isFalse);

      draft = draft.copyWith(budgetMinorUnits: -5000);
      expect(draft.isValidStep2, isFalse);

      draft = draft.copyWith(budgetMinorUnits: 1500000000, durationMonths: 2);
      expect(draft.isValidStep2, isFalse); // Duration < 3 mo

      draft = draft.copyWith(durationMonths: 40);
      expect(draft.isValidStep2, isFalse); // Duration > 36 mo

      draft = draft.copyWith(durationMonths: 18);
      expect(draft.isValidStep2, isTrue);
    });

    test('Full readiness requires both Step 1 and Step 2 to be valid', () {
      final readyDraft = ProjectDraft(
        id: 'ready_01',
        title: 'Luxury Villa Colombo',
        district: 'Colombo',
        detailedLocation: 'Ward Place',
        estimatedAreaSqFt: 3000,
        scopeDescription: 'Complete residential build conforming to CIDA standards',
        budgetMinorUnits: 2500000000,
        durationMonths: 14,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(readyDraft.isValidStep1, isTrue);
      expect(readyDraft.isValidStep2, isTrue);
      expect(readyDraft.isReadyForTender, isTrue);
    });

    test('Monetary formatting conforms to Sri Lankan Rupee standard', () {
      const minorUnits = 2450000000; // LKR 24,500,000.00
      final formatted = Formatters.formatLkr(minorUnits);
      expect(formatted, contains('24,500,000'));
      expect(formatted, contains('LKR'));
    });

    test('Target handover date calculates accurately from durationMonths', () {
      final created = DateTime(2026, 1, 1);
      final draft = ProjectDraft.createEmpty('draft_date').copyWith(
        createdAt: created,
        durationMonths: 10,
      );

      final handover = draft.targetHandoverDate;
      expect(handover.isAfter(created), isTrue);
      expect(handover.difference(created).inDays, equals(300));
    });

    test('JSON serialization round-trip preserves all fields', () {
      final original = ProjectDraft(
        id: 'json_test',
        title: 'Kandy Bungalow',
        district: 'Kandy',
        detailedLocation: 'Hanthana',
        estimatedAreaSqFt: 2200,
        buildingType: 'Residential (Single-Storey)',
        finishTier: 'Standard Economy',
        scopeDescription: 'Single-storey eco build',
        budgetMinorUnits: 1600000000,
        targetBudgetDisclosed: false,
        durationMonths: 9,
        coverPhotoAsset: 'assets/images/phase1/hero_villa.png',
        attachments: [
          ProjectAttachment(
            id: 'att_01',
            name: 'Floor_Plan.pdf',
            fileType: 'PDF',
            sizeBytes: 1500000,
            uploadedAt: DateTime.now(),
          ),
        ],
        status: 'DRAFT',
        isDirect: true,
        createdAt: DateTime(2026, 3, 1),
        updatedAt: DateTime(2026, 3, 2),
      );

      final json = original.toJson();
      final restored = ProjectDraft.fromJson(json);

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.district, original.district);
      expect(restored.budgetMinorUnits, original.budgetMinorUnits);
      expect(restored.targetBudgetDisclosed, original.targetBudgetDisclosed);
      expect(restored.attachments.length, 1);
      expect(restored.attachments.first.name, 'Floor_Plan.pdf');
    });
  });

  group('Pre-Award AI Services Unit Tests (AI 02 & AI 03)', () {
    late FakeAiPreAwardService aiService;

    setUp(() {
      aiService = FakeAiPreAwardService();
    });

    test('AI 02 Trilingual Scope Writer generates structured CIDA scope', () async {
      final scopeDraft = await aiService.generateScopeDraft(
        prompt: '2-storey house with teak timber doors and solar provision',
        locale: 'en',
        finishTier: 'Semi-Luxury',
        buildingType: 'Residential (Two-Storey Villa)',
      );

      expect(scopeDraft.generatedScope, contains('Substructure & Earthworks'));
      expect(scopeDraft.generatedScope, contains('Superstructure & Masonry'));
      expect(scopeDraft.generatedScope, contains('Finishes & Joinery'));
      expect(scopeDraft.generatedScope, contains('MEP'));
      expect(scopeDraft.keyItems, isNotEmpty);
      expect(scopeDraft.detectedLanguage, 'en');
    });

    test('AI 02 detects Sinhala and Tamil Unicode inputs correctly', () async {
      final sinhalaDraft = await aiService.generateScopeDraft(
        prompt: 'දෙමහල් නිවසක් කාමර 4',
        locale: 'en',
      );
      expect(sinhalaDraft.detectedLanguage, 'si');

      final tamilDraft = await aiService.generateScopeDraft(
        prompt: '2 அடுக்கு மாடி வீடு',
        locale: 'en',
      );
      expect(tamilDraft.detectedLanguage, 'ta');
    });

    test('AI 03 Budget Sanity identifies within-market budget in Colombo', () async {
      // 2500 sq ft in Colombo at ~LKR 8,000/sq ft = LKR 20,000,000
      final sanity = await aiService.checkBudgetSanity(
        district: 'Colombo',
        areaSqFt: 2500,
        buildingType: 'Residential (Two-Storey Villa)',
        plannedBudgetMinorUnits: 2000000000, // LKR 20M
      );

      expect(sanity.status, equals(BudgetSanityStatus.withinMarket));
      expect(sanity.advisoryMessage, contains('Target budget aligns well'));
      expect(sanity.benchmarkMinPerSqFtLkr, equals(7200.0));
      expect(sanity.benchmarkMaxPerSqFtLkr, equals(9200.0));
    });

    test('AI 03 Budget Sanity identifies below-market budget with warning', () async {
      // 3000 sq ft in Colombo with only LKR 10M (approx LKR 3,333/sq ft)
      final sanity = await aiService.checkBudgetSanity(
        district: 'Colombo',
        areaSqFt: 3000,
        buildingType: 'Residential (Two-Storey Villa)',
        plannedBudgetMinorUnits: 1000000000, // LKR 10M
      );

      expect(sanity.status, equals(BudgetSanityStatus.belowMarket));
      expect(sanity.variancePercentage, greaterThan(0));
      expect(sanity.advisoryMessage, contains('below the regional baseline'));
    });
  });
}
