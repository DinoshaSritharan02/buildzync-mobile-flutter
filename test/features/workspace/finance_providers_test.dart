import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_claim.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  const projectId = 'proj-colombo-residence-01';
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

  group('Finance Riverpod Providers', () {
    test('workspaceFinanceSummaryProvider resolves financial summary', () async {
      final summary = await container.read(workspaceFinanceSummaryProvider(projectId).future);

      expect(summary.projectId, equals(projectId));
      expect(summary.baselineContractCents, equals(3450000000));
      expect(summary.verifiedPaidTotalCents, equals(1200000000));
      expect(summary.totalAuthorizedBudgetCents, equals(3600000000));
    });

    test('workspaceClaimsProvider resolves claims excluding drafts', () async {
      final claims = await container.read(workspaceClaimsProvider(projectId).future);

      expect(claims.length, equals(5));
      expect(claims.any((c) => c.claimNumber.contains('DRAFT')), isFalse);
    });

    test('workspaceClaimDetailProvider resolves granular claim detail', () async {
      final key = const ClaimQueryKey(projectId: projectId, claimId: 'claim-03');
      final claim = await container.read(workspaceClaimDetailProvider(key).future);

      expect(claim.id, equals('claim-03'));
      expect(claim.milestoneTitle, contains('First Floor'));
      expect(claim.status, equals(ClaimStatus.submitted));
    });

    test('workspacePaymentHistoryProvider resolves payment history', () async {
      final payments = await container.read(workspacePaymentHistoryProvider(projectId).future);

      expect(payments.length, equals(3));
      expect(payments.first.id, equals('pay-01'));
    });

    test('workspaceClaimFilterProvider toggles filter states', () {
      expect(container.read(workspaceClaimFilterProvider), equals(ClaimFilterOption.all));

      container.read(workspaceClaimFilterProvider.notifier).setFilter(ClaimFilterOption.paid);
      expect(container.read(workspaceClaimFilterProvider), equals(ClaimFilterOption.paid));

      container.read(workspaceClaimFilterProvider.notifier).setFilter(ClaimFilterOption.pending);
      expect(container.read(workspaceClaimFilterProvider), equals(ClaimFilterOption.pending));
    });

    test('WorkspaceFinanceActionNotifier executes approval and invalidates providers', () async {
      final notifier = container.read(workspaceFinanceActionNotifierProvider.notifier);

      final success = await notifier.approveClaim(
        projectId: projectId,
        claimId: 'claim-03',
        version: 1,
      );

      expect(success, isTrue);
      expect(container.read(workspaceFinanceActionNotifierProvider), isA<FinanceActionSuccess>());

      // Provider invalidation check: claim-03 should now be approved
      final key = const ClaimQueryKey(projectId: projectId, claimId: 'claim-03');
      final updatedClaim = await container.read(workspaceClaimDetailProvider(key).future);
      expect(updatedClaim.status, equals(ClaimStatus.approved));
      expect(updatedClaim.version, equals(2));
    });

    test('WorkspaceFinanceActionNotifier executes rejection and handles errors', () async {
      final notifier = container.read(workspaceFinanceActionNotifierProvider.notifier);

      // Rejection with empty reason fails
      final fail = await notifier.rejectClaim(
        projectId: projectId,
        claimId: 'claim-03',
        version: 1,
        reason: '',
      );
      expect(fail, isFalse);
      expect(container.read(workspaceFinanceActionNotifierProvider), isA<FinanceActionError>());

      // Valid rejection succeeds
      final success = await notifier.rejectClaim(
        projectId: projectId,
        claimId: 'claim-03',
        version: 1,
        reason: 'Discrepancy in beam depth.',
      );
      expect(success, isTrue);

      final key = const ClaimQueryKey(projectId: projectId, claimId: 'claim-03');
      final updatedClaim = await container.read(workspaceClaimDetailProvider(key).future);
      expect(updatedClaim.status, equals(ClaimStatus.rejected));
    });

    test('WorkspaceFinanceActionNotifier records payment sent and invalidates state', () async {
      final notifier = container.read(workspaceFinanceActionNotifierProvider.notifier);

      final success = await notifier.recordExternalPaymentSent(
        projectId: projectId,
        claimId: 'claim-04',
        amountSentCents: 320000000,
        paymentMethod: 'Bank Transfer (Commercial Bank)',
        referenceNumber: 'TXN-TEST-12345',
        receiptDocumentName: 'Receipt.pdf',
      );

      expect(success, isTrue);
      final key = const ClaimQueryKey(projectId: projectId, claimId: 'claim-04');
      final updatedClaim = await container.read(workspaceClaimDetailProvider(key).future);
      expect(updatedClaim.status, equals(ClaimStatus.paidSent));
    });
  });
}
