import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/owner_decision_item.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  late MockWorkspaceRepository repository;
  const testProjectId = 'colombo-villa-active';

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  group('M6-18 Decision Repository Contracts & Security', () {
    test('getProjectDecisions returns published decisions for authorized project', () async {
      final decisions = await repository.getProjectDecisions(testProjectId);
      expect(decisions.isNotEmpty, isTrue);
      expect(decisions.length, 6);

      // Verify dec-01 is curated finish package
      final dec01 = decisions.firstWhere((d) => d.id == 'dec-01');
      expect(dec01.decisionType, DecisionType.curatedFinishPackage);
      expect(dec01.options.length, 4);
      expect(dec01.status, DecisionStatus.pending);
    });

    test('getProjectDecisions filters correctly by DecisionStatus', () async {
      final pending = await repository.getProjectDecisions(
        testProjectId,
        statusFilter: DecisionStatus.pending,
      );
      expect(pending.length, 3); // dec-01, dec-02, dec-03

      final approved = await repository.getProjectDecisions(
        testProjectId,
        statusFilter: DecisionStatus.approved,
      );
      expect(approved.length, 2); // dec-04, dec-05
    });

    test('getProjectDecisions throws ForbiddenException for unauthorized wrong project', () async {
      expect(
        () => repository.getProjectDecisions('project-beta-restricted'),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('getDecisionDetail returns item and throws NotFoundException for invalid id', () async {
      final item = await repository.getDecisionDetail(testProjectId, 'dec-01');
      expect(item.id, 'dec-01');
      expect(item.category, 'Tiles');

      expect(
        () => repository.getDecisionDetail(testProjectId, 'dec-non-existent'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('selectDecisionOption enforces exact version concurrency', () async {
      // Stale version throws ConflictException
      expect(
        () => repository.selectDecisionOption(
          projectId: testProjectId,
          decisionId: 'dec-01',
          version: 99, // Stale
          optionId: 'opt-01',
        ),
        throwsA(isA<ConflictException>()),
      );

      // Invalid option throws ArgumentError
      expect(
        () => repository.selectDecisionOption(
          projectId: testProjectId,
          decisionId: 'dec-01',
          version: 1,
          optionId: 'invalid-opt-id',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Valid selection succeeds and increments version
      final updated = await repository.selectDecisionOption(
        projectId: testProjectId,
        decisionId: 'dec-01',
        version: 1,
        optionId: 'opt-01',
        notes: 'Confirming Italian statuario finish.',
      );

      expect(updated.status, DecisionStatus.approved);
      expect(updated.selectedOptionId, 'opt-01');
      expect(updated.ownerSelectionNotes, 'Confirming Italian statuario finish.');
      expect(updated.version, 2);
    });

    test('rejectDecisionOptions enforces non-empty reason and version check', () async {
      // Empty reason throws ArgumentError
      expect(
        () => repository.rejectDecisionOptions(
          projectId: testProjectId,
          decisionId: 'dec-02',
          version: 1,
          reason: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Stale version throws ConflictException
      expect(
        () => repository.rejectDecisionOptions(
          projectId: testProjectId,
          decisionId: 'dec-02',
          version: 5,
          reason: 'Options exceed our revised allowance.',
        ),
        throwsA(isA<ConflictException>()),
      );

      final rejected = await repository.rejectDecisionOptions(
        projectId: testProjectId,
        decisionId: 'dec-02',
        version: 1,
        reason: 'Options exceed our revised allowance.',
      );

      expect(rejected.status, DecisionStatus.rejected);
      expect(rejected.rejectionReason, 'Options exceed our revised allowance.');
      expect(rejected.version, 2);
    });

    test('decideStandardMaterial approves or rejects standard spec', () async {
      // Rejection requires reason
      expect(
        () => repository.decideStandardMaterial(
          projectId: testProjectId,
          decisionId: 'dec-03',
          version: 1,
          approve: false,
          rejectionReason: '',
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Valid approval
      final approved = await repository.decideStandardMaterial(
        projectId: testProjectId,
        decisionId: 'dec-03',
        version: 1,
        approve: true,
        notes: 'Concrete grade approved per structural engineer recommendation.',
      );

      expect(approved.status, DecisionStatus.approved);
      expect(approved.ownerSelectionNotes, contains('structural engineer'));
      expect(approved.version, 2);
    });

    test('recordMaterialAdvancePaymentSent validates positive amount and ref number', () async {
      expect(
        () => repository.recordMaterialAdvancePaymentSent(
          projectId: testProjectId,
          decisionId: 'dec-04',
          version: 1,
          amountCents: 0,
          referenceNumber: 'TXN-123',
          dateSent: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(
        () => repository.recordMaterialAdvancePaymentSent(
          projectId: testProjectId,
          decisionId: 'dec-04',
          version: 1,
          amountCents: 50000000,
          referenceNumber: '   ',
          dateSent: DateTime.now(),
        ),
        throwsA(isA<ArgumentError>()),
      );

      final updated = await repository.recordMaterialAdvancePaymentSent(
        projectId: testProjectId,
        decisionId: 'dec-04',
        version: 1,
        amountCents: 75000000,
        referenceNumber: 'TXN-SLIP-4491',
        dateSent: DateTime.now(),
        receiptName: 'Slip.pdf',
      );

      expect(updated.status, DecisionStatus.paymentSent);
      expect(updated.advanceReferenceNumber, 'TXN-SLIP-4491');
      expect(updated.contractorBankVerified, isFalse);
    });

    test('simulatePmVerifyMaterialAdvancePayment updates status to paidAcknowledged', () async {
      await repository.simulatePmVerifyMaterialAdvancePayment(
        projectId: testProjectId,
        decisionId: 'dec-04',
        verifiedAmountCents: 75000000,
        receiptNumber: 'RCPT-MELWA-VERIFIED',
      );

      final verified = await repository.getDecisionDetail(testProjectId, 'dec-04');
      expect(verified.status, DecisionStatus.paidAcknowledged);
      expect(verified.contractorBankVerified, isTrue);
      expect(verified.contractorReceiptNumber, 'RCPT-MELWA-VERIFIED');
    });

    test('simulatePmPublishRevisedDecision publishes new options and resets status to pending', () async {
      await repository.simulatePmPublishRevisedDecision(
        projectId: testProjectId,
        decisionId: 'dec-06',
        newOptions: const [
          DecisionOption(
            id: 'opt-alum-01',
            name: 'Powder Coated Aluminum Slat Gate',
            brand: 'Alumex Sri Lanka',
            details: 'Heavy gauge anodized aluminum louvers with stainless steel hinges.',
            unitPriceCents: 28000000,
            costVarianceCents: -2000000,
            isRecommended: true,
          ),
        ],
        newVersion: 2,
      );

      final revised = await repository.getDecisionDetail(testProjectId, 'dec-06');
      expect(revised.version, 2);
      expect(revised.status, DecisionStatus.pending);
      expect(revised.options.first.id, 'opt-alum-01');
      expect(revised.rejectionReason, isNull);
    });
  });

  group('M6-18 Decision Riverpod Providers', () {
    test('workspacePendingDecisionsCountProvider accurately counts pending decisions', () async {
      final container = ProviderContainer(
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final count = await container.read(workspacePendingDecisionsCountProvider(testProjectId).future);
      expect(count, 3);
    });

    test('workspaceDecisionFilterProvider updates filtered decisions list', () async {
      final container = ProviderContainer(
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      // Initially all (6)
      var list = await container.read(workspaceFilteredDecisionsProvider(testProjectId).future);
      expect(list.length, 6);

      // Filter: Approved
      container.read(workspaceDecisionFilterProvider.notifier).setFilter(DecisionFilterOption.approved);
      list = await container.read(workspaceFilteredDecisionsProvider(testProjectId).future);
      expect(list.length, 2);
      for (final d in list) {
        expect(d.status, DecisionStatus.approved);
      }
    });

    test('WorkspaceDecisionActionNotifier handles successful option confirmation', () async {
      final container = ProviderContainer(
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);

      final success = await container
          .read(workspaceDecisionActionNotifierProvider.notifier)
          .selectOption(
            projectId: testProjectId,
            decisionId: 'dec-02',
            version: 1,
            optionId: 'opt-san-01',
            notes: 'Proceed with Kohler mixer.',
          );

      expect(success, isTrue);
      expect(
        container.read(workspaceDecisionActionNotifierProvider),
        isA<DecisionActionSuccess>(),
      );

      final updated = await repository.getDecisionDetail(testProjectId, 'dec-02');
      expect(updated.status, DecisionStatus.approved);
      expect(updated.selectedOptionId, 'opt-san-01');
    });
  });
}
