import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_variation.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  const testProjectId = 'proj-colombo-residence-01';
  late ProviderContainer container;
  late MockWorkspaceRepository repository;

  setUp(() {
    repository = MockWorkspaceRepository();
    container = ProviderContainer(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('M6-14 Variation Providers State Management', () {
    test('workspaceVariationsProvider loads published variations and excludes drafts', () async {
      final variations = await container.read(workspaceVariationsProvider(testProjectId).future);

      expect(variations.isNotEmpty, isTrue);
      expect(variations.length, 6);
      expect(variations.any((v) => v.id.startsWith('var-draft')), isFalse);
    });

    test('workspaceVariationFilterProvider updates and filters workspaceFilteredVariationsProvider', () async {
      // Default filter is all
      var filtered = await container.read(workspaceFilteredVariationsProvider(testProjectId).future);
      expect(filtered.length, 6);

      // Set filter to pending decision (assessed)
      container.read(workspaceVariationFilterProvider.notifier).setFilter(VariationFilterOption.pendingDecision);
      filtered = await container.read(workspaceFilteredVariationsProvider(testProjectId).future);
      expect(filtered.length, 2);
      expect(filtered.every((v) => v.status.isPendingDecision), isTrue);

      // Set filter to inReview
      container.read(workspaceVariationFilterProvider.notifier).setFilter(VariationFilterOption.inReview);
      filtered = await container.read(workspaceFilteredVariationsProvider(testProjectId).future);
      expect(filtered.length, 2); // var-04 (proposed) & var-05 (clarificationRequested)
      expect(filtered.every((v) => v.status.isInReview), isTrue);

      // Set filter to approved
      container.read(workspaceVariationFilterProvider.notifier).setFilter(VariationFilterOption.approved);
      filtered = await container.read(workspaceFilteredVariationsProvider(testProjectId).future);
      expect(filtered.length, 1);
      expect(filtered.first.id, 'var-01');

      // Set filter to rejected
      container.read(workspaceVariationFilterProvider.notifier).setFilter(VariationFilterOption.rejected);
      filtered = await container.read(workspaceFilteredVariationsProvider(testProjectId).future);
      expect(filtered.length, 1);
      expect(filtered.first.id, 'var-06');
    });

    test('workspaceVariationDetailProvider loads specific variation detail', () async {
      const key = VariationQueryKey(projectId: testProjectId, variationId: 'var-02');
      final detail = await container.read(workspaceVariationDetailProvider(key).future);

      expect(detail.id, 'var-02');
      expect(detail.variationNumber, 'VAR-002');
      expect(detail.status, VariationStatus.assessed);
      expect(detail.assessedCostImpactCents, 45000000);
      expect(detail.originalScope, isNotNull);
      expect(detail.proposedScope, isNotNull);
    });

    test('workspaceContractImpactProvider calculates current and projected contract sums', () async {
      const key = VariationQueryKey(projectId: testProjectId, variationId: 'var-02');
      final impact = await container.read(workspaceContractImpactProvider(key).future);

      expect(impact.originalContractCents, 3450000000);
      expect(impact.alreadyApprovedAdjustmentsCents, 50000000); // var-01 approved (+500K)
      expect(impact.currentApprovedTotalCents, 3500000000); // LKR 35.0M
      expect(impact.proposedCostImpactCents, 45000000); // var-02 (+450K)
      expect(impact.projectedTotalCents, 3545000000); // LKR 35.45M
    });

    test('WorkspaceVariationActionNotifier submits scope change request and updates state', () async {
      final notifier = container.read(workspaceVariationActionNotifierProvider.notifier);

      final success = await notifier.submitScopeChangeRequest(
        projectId: testProjectId,
        title: 'Master Bath Jacuzzi Provision',
        workItem: 'Plumbing & Electrical',
        description: 'Provide dedicated 32A power supply and twin waste outlet for jacuzzi bath.',
        reason: 'Client luxury bathroom upgrade.',
        estimatedCostCents: 12000000,
        estimatedDays: 2,
      );

      expect(success, isTrue);
      final state = container.read(workspaceVariationActionNotifierProvider);
      expect(state, isA<VariationActionSuccess>());
      expect((state as VariationActionSuccess).message, contains('submitted'));

      // Check variations list refreshed
      final list = await container.read(workspaceVariationsProvider(testProjectId).future);
      expect(list.any((v) => v.title == 'Master Bath Jacuzzi Provision'), isTrue);
    });

    test('WorkspaceVariationActionNotifier approves variation with exact version and mutates baseline', () async {
      final notifier = container.read(workspaceVariationActionNotifierProvider.notifier);

      final success = await notifier.approveVariation(
        projectId: testProjectId,
        variationId: 'var-02',
        version: 1,
      );

      expect(success, isTrue);
      final state = container.read(workspaceVariationActionNotifierProvider);
      expect(state, isA<VariationActionSuccess>());

      // Verify updated variation in provider
      const key = VariationQueryKey(projectId: testProjectId, variationId: 'var-02');
      final updated = await container.read(workspaceVariationDetailProvider(key).future);
      expect(updated.status, VariationStatus.approved);
      expect(updated.appliedToContract, isTrue);
      expect(updated.version, 2);
    });

    test('WorkspaceVariationActionNotifier catches stale version ConflictException and sets error state', () async {
      final notifier = container.read(workspaceVariationActionNotifierProvider.notifier);

      // Attempt approval with stale version 99
      final success = await notifier.approveVariation(
        projectId: testProjectId,
        variationId: 'var-02',
        version: 99,
      );

      expect(success, isFalse);
      final state = container.read(workspaceVariationActionNotifierProvider);
      expect(state, isA<VariationActionError>());
      expect((state as VariationActionError).error, contains('Stale variation version'));
    });

    test('WorkspaceVariationActionNotifier rejects variation proposal and records reason', () async {
      final notifier = container.read(workspaceVariationActionNotifierProvider.notifier);

      final success = await notifier.rejectVariation(
        projectId: testProjectId,
        variationId: 'var-03',
        version: 1,
        reason: 'Client decided to retain original acoustic drywall layout.',
      );

      expect(success, isTrue);
      const key = VariationQueryKey(projectId: testProjectId, variationId: 'var-03');
      final updated = await container.read(workspaceVariationDetailProvider(key).future);
      expect(updated.status, VariationStatus.rejected);
      expect(updated.rejectionReason, contains('retain original acoustic drywall'));
    });

    test('WorkspaceVariationActionNotifier sends clarification note and withdraws open request', () async {
      final notifier = container.read(workspaceVariationActionNotifierProvider.notifier);

      // Clarification note
      final clarifySuccess = await notifier.requestVariationClarification(
        projectId: testProjectId,
        variationId: 'var-04',
        version: 1,
        clarificationNote: 'Please supply lumen and Kelvin specs for the LED profile.',
      );
      expect(clarifySuccess, isTrue);

      const key = VariationQueryKey(projectId: testProjectId, variationId: 'var-04');
      var updated = await container.read(workspaceVariationDetailProvider(key).future);
      expect(updated.status, VariationStatus.clarificationRequested);
      expect(updated.ownerClarificationNotes, contains('lumen and Kelvin specs'));

      // Withdrawal of open request (version is now 2)
      final withdrawSuccess = await notifier.withdrawVariationRequest(
        projectId: testProjectId,
        variationId: 'var-04',
        version: 2,
      );
      expect(withdrawSuccess, isTrue);

      updated = await container.read(workspaceVariationDetailProvider(key).future);
      expect(updated.status, VariationStatus.withdrawn);
    });
  });
}
