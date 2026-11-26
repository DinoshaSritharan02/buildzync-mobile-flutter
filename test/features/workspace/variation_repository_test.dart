import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_variation.dart';

void main() {
  late MockWorkspaceRepository repository;
  const testProjectId = 'proj-colombo-residence-01';

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  group('M6-14 Repository Contracts & Invariants', () {
    test('getProjectVariations strictly excludes contractor internal drafts from Owner results', () async {
      final variations = await repository.getProjectVariations(testProjectId);

      // Verify no drafts or internal study items are leaked
      for (final v in variations) {
        expect(v.id.startsWith('var-draft'), isFalse);
        expect(v.variationNumber, isNot('VAR-DRAFT'));
      }

      // Colombo Residence 01 has 6 published/submitted variations (var-01 through var-06)
      expect(variations.length, 6);
    });

    test('getProjectVariations filters correctly by VariationStatus', () async {
      final assessed = await repository.getProjectVariations(
        testProjectId,
        statusFilter: VariationStatus.assessed,
      );
      expect(assessed.length, 2); // var-02 (+450K) and var-03 (-200K)
      for (final v in assessed) {
        expect(v.status, VariationStatus.assessed);
      }

      final approved = await repository.getProjectVariations(
        testProjectId,
        statusFilter: VariationStatus.approved,
      );
      expect(approved.length, 1); // var-01
      expect(approved.first.id, 'var-01');
    });

    test('getVariationDetail returns item for valid id and denies access to contractor internal drafts', () async {
      final v = await repository.getVariationDetail(testProjectId, 'var-02');
      expect(v.id, 'var-02');
      expect(v.variationNumber, 'VAR-002');
      expect(v.assessedCostImpactCents, 45000000);

      // Attempting to access draft variation must throw ForbiddenException
      expect(
        () => repository.getVariationDetail(testProjectId, 'var-draft-07'),
        throwsA(isA<ForbiddenException>()),
      );

      // Non-existent variation throws NotFoundException
      expect(
        () => repository.getVariationDetail(testProjectId, 'non-existent-var'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('submitScopeChangeRequest creates proposed variation with version 1 and leaves baseline untouched', () async {
      final initialImpact = await repository.getContractImpactProjection(testProjectId);
      final initialApprovedBaseline = initialImpact.currentApprovedTotalCents;

      final created = await repository.submitScopeChangeRequest(
        projectId: testProjectId,
        title: 'Garden Patio Outdoor Drainage Trench',
        workItem: 'Plumbing & External Works',
        description: 'Install 15m ACO slotted linear drainage trench along rear patio.',
        reason: 'Prevent heavy monsoon runoff from entering sliding doors.',
        estimatedCostCents: 15000000,
        estimatedDays: 3,
      );

      expect(created.id, startsWith('var-'));
      expect(created.status, VariationStatus.proposed);
      expect(created.initiator, VariationInitiator.owner);
      expect(created.version, 1);
      expect(created.appliedToContract, isFalse);

      // Invariant: Proposal creation NEVER alters approved baseline
      final postImpact = await repository.getContractImpactProjection(testProjectId);
      expect(postImpact.currentApprovedTotalCents, initialApprovedBaseline);
    });

    test('submitScopeChangeRequest rejects empty mandatory fields with ArgumentError', () async {
      expect(
        () => repository.submitScopeChangeRequest(
          projectId: testProjectId,
          title: '',
          workItem: 'Electrical',
          description: 'Desc',
          reason: 'Reason',
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(
        () => repository.submitScopeChangeRequest(
          projectId: testProjectId,
          title: 'Title',
          workItem: '',
          description: 'Desc',
          reason: 'Reason',
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(
        () => repository.submitScopeChangeRequest(
          projectId: testProjectId,
          title: 'Title',
          workItem: 'Trade',
          description: ' ',
          reason: 'Reason',
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(
        () => repository.submitScopeChangeRequest(
          projectId: testProjectId,
          title: 'Title',
          workItem: 'Trade',
          description: 'Desc',
          reason: '',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('approveVariation enforces exact-version concurrency and increments version', () async {
      // var-02 is in assessed status with version 1
      final target = await repository.getVariationDetail(testProjectId, 'var-02');
      expect(target.version, 1);
      expect(target.appliedToContract, isFalse);

      // Attempting to approve with stale version 99 throws ConflictException
      expect(
        () => repository.approveVariation(
          projectId: testProjectId,
          variationId: 'var-02',
          version: 99,
        ),
        throwsA(isA<ConflictException>()),
      );

      // Approving with exact version 1 succeeds
      final approved = await repository.approveVariation(
        projectId: testProjectId,
        variationId: 'var-02',
        version: 1,
      );

      expect(approved.status, VariationStatus.approved);
      expect(approved.appliedToContract, isTrue);
      expect(approved.version, 2);
      expect(approved.decidedAt, isNotNull);

      // Replay approval on already approved variation throws StateError (at-most-once invariant)
      expect(
        () => repository.approveVariation(
          projectId: testProjectId,
          variationId: 'var-02',
          version: 2,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('approveVariation applies cost impact to project contract baseline exactly once', () async {
      final initialFinance = await repository.getFinanceSummary(testProjectId);
      final initialVariationsSum = initialFinance.approvedVariationsCents;

      // var-02 has cost impact of + LKR 450,000.00 (45,000,000 cents)
      await repository.approveVariation(
        projectId: testProjectId,
        variationId: 'var-02',
        version: 1,
      );

      final updatedFinance = await repository.getFinanceSummary(testProjectId);
      expect(
        updatedFinance.approvedVariationsCents,
        initialVariationsSum + 45000000,
      );
      expect(
        updatedFinance.totalAuthorizedBudgetCents,
        initialFinance.totalAuthorizedBudgetCents + 45000000,
      );
    });

    test('rejectVariation requires mandatory reason, checks version, and leaves baseline untouched', () async {
      final initialFinance = await repository.getFinanceSummary(testProjectId);

      // Empty reason throws ArgumentError
      expect(
        () => repository.rejectVariation(
          projectId: testProjectId,
          variationId: 'var-03',
          version: 1,
          reason: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Stale version throws ConflictException
      expect(
        () => repository.rejectVariation(
          projectId: testProjectId,
          variationId: 'var-03',
          version: 99,
          reason: 'Too expensive.',
        ),
        throwsA(isA<ConflictException>()),
      );

      // Valid rejection
      final rejected = await repository.rejectVariation(
        projectId: testProjectId,
        variationId: 'var-03',
        version: 1,
        reason: 'Prefer the original acoustic drywall partition spec.',
      );

      expect(rejected.status, VariationStatus.rejected);
      expect(rejected.rejectionReason, 'Prefer the original acoustic drywall partition spec.');
      expect(rejected.version, 2);
      expect(rejected.appliedToContract, isFalse);

      // Invariant: baseline unchanged
      final postFinance = await repository.getFinanceSummary(testProjectId);
      expect(postFinance.approvedVariationsCents, initialFinance.approvedVariationsCents);
    });

    test('requestVariationClarification updates status and note, enforces concurrency, leaves baseline untouched', () async {
      // Empty note throws ArgumentError
      expect(
        () => repository.requestVariationClarification(
          projectId: testProjectId,
          variationId: 'var-04',
          version: 1,
          clarificationNote: '',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Stale version throws ConflictException
      expect(
        () => repository.requestVariationClarification(
          projectId: testProjectId,
          variationId: 'var-04',
          version: 5,
          clarificationNote: 'Please clarify cable sizing.',
        ),
        throwsA(isA<ConflictException>()),
      );

      final clarified = await repository.requestVariationClarification(
        projectId: testProjectId,
        variationId: 'var-04',
        version: 1,
        clarificationNote: 'Please confirm whether recessed LED channels require separate step-down transformers.',
      );

      expect(clarified.status, VariationStatus.clarificationRequested);
      expect(
        clarified.ownerClarificationNotes,
        'Please confirm whether recessed LED channels require separate step-down transformers.',
      );
      expect(clarified.version, 2);
    });

    test('withdrawVariationRequest cancels open Owner request, denies withdrawal for contractor or approved items', () async {
      // var-04 is open Owner request (version 1)
      final withdrawn = await repository.withdrawVariationRequest(
        projectId: testProjectId,
        variationId: 'var-04',
        version: 1,
      );
      expect(withdrawn.status, VariationStatus.withdrawn);
      expect(withdrawn.version, 2);

      // Attempting to withdraw already approved var-01 throws StateError
      expect(
        () => repository.withdrawVariationRequest(
          projectId: testProjectId,
          variationId: 'var-01',
          version: 2,
        ),
        throwsA(isA<StateError>()),
      );

      // Attempting to withdraw contractor-initiated var-02 throws StateError
      expect(
        () => repository.withdrawVariationRequest(
          projectId: testProjectId,
          variationId: 'var-02',
          version: 1,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('simulatePmAssessVariation transitions proposed variation to assessed with cost and schedule impacts', () async {
      // var-05 is kitchen island plumbing (currently clarificationRequested)
      await repository.simulatePmAssessVariation(
        projectId: testProjectId,
        variationId: 'var-05',
        costImpactCents: 6500000, // + LKR 65,000.00
        scheduleDays: 1,
        contractorNotes: 'Additional PVC pipe runs and core drilling through slab.',
      );

      final assessed = await repository.getVariationDetail(testProjectId, 'var-05');
      expect(assessed.status, VariationStatus.assessed);
      expect(assessed.assessedCostImpactCents, 6500000);
      expect(assessed.assessedScheduleDays, 1);
      expect(assessed.contractorNotes, contains('Additional PVC pipe runs'));
      expect(assessed.version, 2);
    });
  });
}
