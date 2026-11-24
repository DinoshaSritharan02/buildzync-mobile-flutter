import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_claim.dart';

void main() {
  const projectId = 'proj-colombo-residence-01';
  late MockWorkspaceRepository repository;

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  group('MockWorkspaceRepository — Financial Summary', () {
    test('retrieves accurate financial summary with dynamic balance calculations', () async {
      final summary = await repository.getFinanceSummary(projectId);

      expect(summary.projectId, equals(projectId));
      expect(summary.baselineContractCents, equals(3450000000)); // LKR 34.5M
      expect(summary.approvedVariationsCents, equals(150000000)); // LKR 1.5M
      expect(summary.approvedUnforeseenCents, equals(50000000));  // LKR 500K
      expect(summary.totalAuthorizedBudgetCents, equals(3600000000)); // LKR 36M

      // Verified paid from pay-01 (6.5M) and pay-02 (5.5M) = 12M
      expect(summary.verifiedPaidTotalCents, equals(1200000000));
      // In transit from pay-03 (2.5M)
      expect(summary.paymentSentPendingCents, equals(250000000));
      // Remaining = 36M - 12M = 24M (does NOT deduct in-transit!)
      expect(summary.remainingBalanceCents, equals(2400000000));
      expect(summary.disbursementPercent, closeTo(33.33, 0.05));
    });

    test('throws NetworkException on simulated network failure', () async {
      expect(
        () => repository.getFinanceSummary('network-error-project'),
        throwsA(isA<NetworkException>()),
      );
    });

    test('throws ForbiddenException on unauthorized 403 project', () async {
      expect(
        () => repository.getFinanceSummary('unauthorized-project-403'),
        throwsA(isA<ForbiddenException>()),
      );
    });
  });

  group('MockWorkspaceRepository — Claims Retrieval', () {
    test('retrieves all eligible claims while strictly excluding contractor drafts', () async {
      final claims = await repository.getProjectClaims(projectId);

      // Seeded with claim-01, claim-02, claim-03, claim-04, claim-05 (claim-draft-06 is hidden)
      expect(claims.length, equals(5));
      expect(claims.any((c) => c.id == 'claim-draft-06'), isFalse);
      expect(claims.any((c) => c.claimNumber.contains('DRAFT')), isFalse);
    });

    test('filters claims by status', () async {
      final submitted = await repository.getProjectClaims(
        projectId,
        statusFilter: ClaimStatus.submitted,
      );
      expect(submitted.length, equals(1));
      expect(submitted.first.id, equals('claim-03'));

      final approved = await repository.getProjectClaims(
        projectId,
        statusFilter: ClaimStatus.approved,
      );
      expect(approved.length, equals(1));
      expect(approved.first.id, equals('claim-04'));

      final reconciled = await repository.getProjectClaims(
        projectId,
        statusFilter: ClaimStatus.paidAcknowledged,
      );
      expect(reconciled.length, equals(2));
    });

    test('retrieves granular claim detail with 3-category cost breakdown', () async {
      final claim = await repository.getClaimDetail(projectId, 'claim-03');

      expect(claim.id, equals('claim-03'));
      expect(claim.claimAmountCents, equals(480000000));
      expect(claim.plannedAmountCents, equals(400000000));
      expect(claim.variationAmountCents, equals(50000000));
      expect(claim.unforeseenAmountCents, equals(30000000));
      expect(claim.extraAmountCents, equals(80000000));
      expect(claim.extraCostReason, isNotNull);
      expect(claim.status, equals(ClaimStatus.submitted));
      expect(claim.version, equals(1));
    });

    test('throws NotFoundException on non-existent or draft claim', () async {
      expect(
        () => repository.getClaimDetail(projectId, 'non-existent-claim'),
        throwsA(isA<NotFoundException>()),
      );
      expect(
        () => repository.getClaimDetail(projectId, 'claim-draft-06'),
        throwsA(isA<NotFoundException>()),
      );
    });
  });

  group('MockWorkspaceRepository — Claim Decisions (Approve / Reject)', () {
    test('approves submitted claim and increments version', () async {
      final approved = await repository.approveClaim(
        projectId: projectId,
        claimId: 'claim-03',
        version: 1,
      );

      expect(approved.status, equals(ClaimStatus.approved));
      expect(approved.version, equals(2));
      expect(approved.decidedAt, isNotNull);

      // Verify persistence
      final refreshed = await repository.getClaimDetail(projectId, 'claim-03');
      expect(refreshed.status, equals(ClaimStatus.approved));
      expect(refreshed.version, equals(2));
    });

    test('throws ConflictException on stale version mismatch during approval', () async {
      expect(
        () => repository.approveClaim(
          projectId: projectId,
          claimId: 'claim-03',
          version: 99, // Stale version
        ),
        throwsA(isA<ConflictException>()),
      );
    });

    test('throws StateError when attempting to approve a claim not in submitted status', () async {
      expect(
        () => repository.approveClaim(
          projectId: projectId,
          claimId: 'claim-01', // Already paidAcknowledged
          version: 3,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects submitted claim with mandatory reason and increments version', () async {
      final rejected = await repository.rejectClaim(
        projectId: projectId,
        claimId: 'claim-03',
        version: 1,
        reason: 'Concrete test certificate cubes failed 28-day strength threshold.',
      );

      expect(rejected.status, equals(ClaimStatus.rejected));
      expect(rejected.rejectionReason, contains('strength threshold'));
      expect(rejected.version, equals(2));
      expect(rejected.decidedAt, isNotNull);
    });

    test('throws ArgumentError if rejection reason is empty or whitespace', () async {
      expect(
        () => repository.rejectClaim(
          projectId: projectId,
          claimId: 'claim-03',
          version: 1,
          reason: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('throws ConflictException on stale version mismatch during rejection', () async {
      expect(
        () => repository.rejectClaim(
          projectId: projectId,
          claimId: 'claim-03',
          version: 42,
          reason: 'Valid reason',
        ),
        throwsA(isA<ConflictException>()),
      );
    });
  });

  group('MockWorkspaceRepository — External Remittance & PM Verification', () {
    test('records external payment sent without incrementing verified paid total', () async {
      final initialSummary = await repository.getFinanceSummary(projectId);
      final initialPaid = initialSummary.verifiedPaidTotalCents;
      final initialPending = initialSummary.paymentSentPendingCents;

      final payment = await repository.recordExternalPaymentSent(
        projectId: projectId,
        claimId: 'claim-04',
        amountSentCents: 320000000,
        paymentMethod: 'Bank Transfer (Commercial Bank)',
        referenceNumber: 'TXN-NEW-998811',
        receiptDocumentName: 'Transfer-Slip-TXN-NEW-998811.pdf',
      );

      expect(payment.referenceNumber, equals('TXN-NEW-998811'));
      expect(payment.contractorAcknowledged, isFalse); // Invariant!

      // Claim moves to paidSent
      final claim = await repository.getClaimDetail(projectId, 'claim-04');
      expect(claim.status, equals(ClaimStatus.paidSent));

      // Financial summary invariant: verified paid MUST NOT change!
      final updatedSummary = await repository.getFinanceSummary(projectId);
      expect(updatedSummary.verifiedPaidTotalCents, equals(initialPaid));
      expect(updatedSummary.paymentSentPendingCents, equals(initialPending + 320000000));
    });

    test('prevents duplicate payment recording with the same reference number', () async {
      // pay-01 already has reference TXN-9018241
      expect(
        () => repository.recordExternalPaymentSent(
          projectId: projectId,
          claimId: 'claim-04',
          amountSentCents: 100000,
          paymentMethod: 'Bank Transfer (Commercial Bank)',
          referenceNumber: 'TXN-9018241', // Duplicate reference
        ),
        throwsA(isA<ConflictException>()),
      );
    });

    test('rejects non-positive payment amount or empty reference', () async {
      expect(
        () => repository.recordExternalPaymentSent(
          projectId: projectId,
          claimId: 'claim-04',
          amountSentCents: 0,
          paymentMethod: 'Bank Transfer',
          referenceNumber: 'TXN-1122',
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => repository.recordExternalPaymentSent(
          projectId: projectId,
          claimId: 'claim-04',
          amountSentCents: 1000,
          paymentMethod: 'Bank Transfer',
          referenceNumber: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('simulates PM verifying bank payment, updating paid total and reconciling claim', () async {
      // pay-03 is currently awaiting verification for claim-05 (amount: 2.5M)
      final summaryBefore = await repository.getFinanceSummary(projectId);
      final paidBefore = summaryBefore.verifiedPaidTotalCents;
      final pendingBefore = summaryBefore.paymentSentPendingCents;

      await repository.simulatePmVerifyBankPayment(
        projectId: projectId,
        paymentRecordId: 'pay-03',
        verifiedAmountCents: 250000000,
        receiptNumber: 'REC-2026-999',
      );

      // Linked claim moves to paidAcknowledged (Reconciled)
      final claim = await repository.getClaimDetail(projectId, 'claim-05');
      expect(claim.status, equals(ClaimStatus.paidAcknowledged));

      // Financial summary now reflects verified payment!
      final summaryAfter = await repository.getFinanceSummary(projectId);
      expect(summaryAfter.verifiedPaidTotalCents, equals(paidBefore + 250000000));
      expect(summaryAfter.paymentSentPendingCents, equals(pendingBefore - 250000000));
      expect(summaryAfter.remainingBalanceCents, equals(summaryBefore.remainingBalanceCents - 250000000));
    });
  });
}
