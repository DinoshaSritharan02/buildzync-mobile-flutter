import '../../support/fake_project_draft_repository.dart';
import '../../support/fake_ai_preaward_service.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/ai_budget_sanity.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/project_draft.dart';
import 'package:buildzync_mobile_flutter/features/projects/presentation/providers/project_draft_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer(
      overrides: [
        projectDraftRepositoryProvider.overrideWith((_) => FakeProjectDraftRepository(seedInitialData: true)),
        aiPreAwardServiceProvider.overrideWith((_) => FakeAiPreAwardService()),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('Project Draft Riverpod Provider Tests (M2-06)', () {
    test('ownerDraftsListProvider loads seeded sample drafts in mock mode',
        () async {
      final drafts = await container.read(ownerDraftsListProvider.future);

      expect(drafts, isNotEmpty);
      expect(drafts.length, greaterThanOrEqualTo(2));
      expect(drafts.any((d) => d.id == 'draft_colombo_villa_01'), isTrue);
      expect(drafts.any((d) => d.id == 'draft_kandy_retreat_02'), isTrue);
    });

    test('successful delete removes the draft from the visible list', () async {
      final drafts = await container.read(ownerDraftsListProvider.future);
      final deletedId = drafts.first.id;

      await container.read(ownerDraftsListProvider.notifier).deleteDraft(deletedId);

      expect(
        container.read(ownerDraftsListProvider).value!
            .any((draft) => draft.id == deletedId),
        isFalse,
      );
    });

    test('currentDraftNotifierProvider initializes empty draft for new ID',
        () async {
      const newDraftId = 'draft_fresh_999';
      final draftState =
          container.read(currentDraftNotifierProvider(newDraftId));

      expect(draftState.draft.id, newDraftId);
      expect(draftState.draft.status, 'DRAFT');
      expect(draftState.hasUnsavedChanges, isFalse);

      await Future.delayed(const Duration(milliseconds: 150));
    });

    test('CurrentDraftNotifier updates fields and tracks hasUnsavedChanges',
        () async {
      const draftId = 'draft_edit_test';
      final notifier =
          container.read(currentDraftNotifierProvider(draftId).notifier);
      await Future.delayed(const Duration(milliseconds: 150));

      notifier.updateTitle('Mount Lavinia Beachfront Residence');
      notifier.updateDistrict('Colombo');
      notifier.updateScope('Constructing ground plus one beach house');
      notifier.updateBudget(2200000000); // LKR 22M

      final state = container.read(currentDraftNotifierProvider(draftId));
      expect(state.draft.title, 'Mount Lavinia Beachfront Residence');
      expect(state.draft.district, 'Colombo');
      expect(state.draft.budgetMinorUnits, 2200000000);
      expect(state.hasUnsavedChanges, isTrue);
    });

    test('saveDraft persists data and resets hasUnsavedChanges flag', () async {
      const draftId = 'draft_save_test';
      final notifier =
          container.read(currentDraftNotifierProvider(draftId).notifier);
      await Future.delayed(const Duration(milliseconds: 150));

      notifier.updateTitle('Galle Fort Boutique Villa');
      notifier.updateDistrict('Galle');
      notifier.updateScope(
          'Restoration and luxury renovation of historic residence');
      notifier.updateBudget(3500000000); // LKR 35M

      final success = await notifier.saveDraft();
      expect(success, isTrue);

      final state = container.read(currentDraftNotifierProvider(draftId));
      expect(state.hasUnsavedChanges, isFalse);
      expect(state.successMessage, isNotNull);

      // Verify the saved draft is now present in the repository
      final repo = container.read(projectDraftRepositoryProvider);
      final retrieved = await repo.getDraftById(draftId);
      expect(retrieved, isNotNull);
      expect(retrieved!.title, 'Galle Fort Boutique Villa');
      expect(retrieved.district, 'Galle');
    });

    test('Reopening saved draft restores all previously persisted values',
        () async {
      const draftId = 'draft_reopen_test';
      final repo = container.read(projectDraftRepositoryProvider);

      final initialDraft = ProjectDraft(
        id: draftId,
        title: 'Negombo Lagoon Villa',
        district: 'Gampaha',
        detailedLocation: 'Pamunugama Road',
        estimatedAreaSqFt: 2800,
        scopeDescription:
            'Turnkey construction with pile foundation and lagoon view deck',
        budgetMinorUnits: 2800000000,
        durationMonths: 16,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await repo.saveDraft(initialDraft);

      // Create new container simulating navigating away and reopening
      final newContainer = ProviderContainer(
        overrides: [          projectDraftRepositoryProvider.overrideWithValue(repo),
        ],
      );

      // Read current draft provider for the same ID and wait for async load
      newContainer.read(currentDraftNotifierProvider(draftId));
      await Future.delayed(const Duration(milliseconds: 150));

      final state = newContainer.read(currentDraftNotifierProvider(draftId));
      expect(state.draft.title, 'Negombo Lagoon Villa');
      expect(state.draft.district, 'Gampaha');
      expect(state.draft.budgetMinorUnits, 2800000000);
      expect(state.draft.durationMonths, 16);

      newContainer.dispose();
    });

    test('Family provider maintains strict state isolation between different draft IDs',
        () async {
      const draftA = 'draft_isolate_A';
      const draftB = 'draft_isolate_B';

      final notifierA =
          container.read(currentDraftNotifierProvider(draftA).notifier);
      final notifierB =
          container.read(currentDraftNotifierProvider(draftB).notifier);
      await Future.delayed(const Duration(milliseconds: 150));

      notifierA.updateTitle('Project Alpha');
      notifierB.updateTitle('Project Beta');

      final stateA = container.read(currentDraftNotifierProvider(draftA));
      final stateB = container.read(currentDraftNotifierProvider(draftB));

      expect(stateA.draft.title, 'Project Alpha');
      expect(stateB.draft.title, 'Project Beta');
      expect(stateA.draft.title, isNot(equals(stateB.draft.title)));
    });

    test('aiScopeGeneratorProvider generates scope and updates state',
        () async {
      final notifier = container.read(aiScopeGeneratorProvider.notifier);

      final result = await notifier.generateScope(
        prompt: 'Modern bungalow with 3 bedrooms and solar roof',
        locale: 'en',
        finishTier: 'Semi-Luxury',
      );

      expect(result, isNotNull);
      expect(result!.generatedScope, contains('Substructure'));

      final state = container.read(aiScopeGeneratorProvider);
      expect(state.value, isNotNull);
      expect(state.value!.generatedScope, equals(result.generatedScope));
    });

    test('aiBudgetSanityNotifierProvider executes sanity check and produces advisory',
        () async {
      final notifier = container.read(aiBudgetSanityNotifierProvider.notifier);

      final result = await notifier.checkSanity(
        district: 'Colombo',
        areaSqFt: 2500,
        buildingType: 'Residential (Two-Storey Villa)',
        plannedBudgetMinorUnits: 1900000000,
      );

      expect(result, isNotNull);
      expect(result!.status, equals(BudgetSanityStatus.withinMarket));
      expect(result.advisoryMessage, isNotEmpty);

      final state = container.read(aiBudgetSanityNotifierProvider);
      expect(state.value, isNotNull);
      expect(state.value!.status, equals(BudgetSanityStatus.withinMarket));
    });
  });
}
