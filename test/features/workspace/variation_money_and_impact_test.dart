import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_variation.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/utils/financial_utils.dart';

void main() {
  group('M6-14 Financial Precision & Variation Calculations', () {
    test('Signed minor units formatting handles positive, negative and zero amounts', () {
      // Positive cost addition
      expect(FinancialUtils.formatSignedLkr(45000000), '+ LKR 450,000.00');
      expect(FinancialUtils.formatSignedLkr(50000000), '+ LKR 500,000.00');
      expect(FinancialUtils.formatSignedLkr(50), '+ LKR 0.50');

      // Negative cost reduction (savings)
      expect(FinancialUtils.formatSignedLkr(-20000000), '- LKR 200,000.00');
      expect(FinancialUtils.formatSignedLkr(-15050), '- LKR 150.50');

      // Zero delta
      expect(FinancialUtils.formatSignedLkr(0), 'LKR 0.00');
    });

    test('Decimal string to minor units roundtrip handles positive and negative inputs without floating point error', () {
      // 450,000.00
      final posCents = FinancialUtils.decimalStringToMinorUnits('450000.00');
      expect(posCents, 45000000);
      expect(FinancialUtils.minorUnitsToDecimalString(posCents), '450000.00');

      // -200,000.00 savings
      final negCents = FinancialUtils.decimalStringToMinorUnits('-200000.00');
      expect(negCents, -20000000);
      expect(FinancialUtils.minorUnitsToDecimalString(negCents), '-200000.00');

      // Sub-cent fractional rounding
      expect(FinancialUtils.decimalStringToMinorUnits('12.345'), 1235);
      expect(FinancialUtils.decimalStringToMinorUnits('12.344'), 1234);
    });

    test('ContractImpactProjection calculates correct sums and timeline extensions without floating point drift', () {
      // Colombo Residence 01: Baseline LKR 34.5M (3,450,000,000 cents)
      const baselineCents = 3450000000;
      const priorApprovedCents = 150000000; // Prior approved LKR 1.5M
      const currentApprovedCents = baselineCents + priorApprovedCents; // LKR 36.0M
      const proposedCostCents = 45000000; // + LKR 450,000.00
      const projectedTotalCents = currentApprovedCents + proposedCostCents; // LKR 36,450,000.00

      const currentDuration = 180;
      const proposedDays = 5;
      const projectedDuration = currentDuration + proposedDays; // 185 days

      final projection = ContractImpactProjection(
        originalContractCents: baselineCents,
        alreadyApprovedAdjustmentsCents: priorApprovedCents,
        currentApprovedTotalCents: currentApprovedCents,
        proposedCostImpactCents: proposedCostCents,
        projectedTotalCents: projectedTotalCents,
        currentDurationDays: currentDuration,
        proposedScheduleDays: proposedDays,
        projectedDurationDays: projectedDuration,
      );

      expect(projection.originalContractCents, 3450000000);
      expect(projection.formattedOriginalContract, 'LKR 34,500,000.00');
      expect(projection.formattedApprovedAdjustments, '+ LKR 1,500,000.00');
      expect(projection.formattedCurrentApprovedTotal, 'LKR 36,000,000.00');
      expect(projection.formattedProposedCostImpact, '+ LKR 450,000.00');
      expect(projection.formattedProjectedTotal, 'LKR 36,450,000.00');

      expect(projection.netVarianceFromBaselineCents, 195000000); // LKR 1.95M net variance
      expect(projection.formattedNetVarianceFromBaseline, '+ LKR 1,950,000.00');

      expect(projection.currentDurationDays, 180);
      expect(projection.proposedScheduleDays, 5);
      expect(projection.projectedDurationDays, 185);
    });

    test('ContractImpactProjection handles negative cost variation (client savings scenario)', () {
      const baselineCents = 3450000000; // LKR 34.5M
      const priorApprovedCents = 50000000; // Prior approved LKR 500K
      const currentApprovedCents = baselineCents + priorApprovedCents; // LKR 35.0M
      const savingsCostCents = -20000000; // - LKR 200,000.00 savings
      const projectedTotalCents = currentApprovedCents + savingsCostCents; // LKR 34,800,000.00

      final projection = ContractImpactProjection(
        originalContractCents: baselineCents,
        alreadyApprovedAdjustmentsCents: priorApprovedCents,
        currentApprovedTotalCents: currentApprovedCents,
        proposedCostImpactCents: savingsCostCents,
        projectedTotalCents: projectedTotalCents,
        currentDurationDays: 184,
        proposedScheduleDays: -2,
        projectedDurationDays: 182,
      );

      expect(projection.formattedProposedCostImpact, '- LKR 200,000.00');
      expect(projection.formattedProjectedTotal, 'LKR 34,800,000.00');
      expect(projection.netVarianceFromBaselineCents, 30000000); // Net + LKR 300K over original baseline
      expect(projection.formattedNetVarianceFromBaseline, '+ LKR 300,000.00');
      expect(projection.projectedDurationDays, 182);
    });

    test('ProjectVariation entity helper getters enforce decision and withdrawal rules', () {
      final assessedVariation = ProjectVariation(
        id: 'var-test-01',
        projectId: 'proj-01',
        variationNumber: 'VAR-001',
        title: 'Test',
        workItem: 'Plumbing',
        description: 'Test desc',
        reason: 'Test reason',
        initiator: VariationInitiator.contractor,
        status: VariationStatus.assessed,
        version: 1,
        createdAt: DateTime.now(),
        assessedCostImpactCents: 10000000,
        assessedScheduleDays: 3,
      );

      expect(assessedVariation.isEligibleForOwnerDecision, isTrue);
      expect(assessedVariation.isOwnerWithdrawable, isFalse); // Contractor initiated
      expect(assessedVariation.formattedCostImpact, '+ LKR 100,000.00');
      expect(assessedVariation.formattedScheduleImpact, '+3 calendar days');

      final ownerProposed = ProjectVariation(
        id: 'var-test-02',
        projectId: 'proj-01',
        variationNumber: 'VAR-002',
        title: 'Test Proposed',
        workItem: 'Electrical',
        description: 'Test desc',
        reason: 'Test reason',
        initiator: VariationInitiator.owner,
        status: VariationStatus.proposed,
        version: 1,
        createdAt: DateTime.now(),
        assessedCostImpactCents: null,
        assessedScheduleDays: null,
      );

      expect(ownerProposed.isEligibleForOwnerDecision, isFalse);
      expect(ownerProposed.isOwnerWithdrawable, isTrue);
      expect(ownerProposed.formattedCostImpact, 'Pending Assessment');
      expect(ownerProposed.formattedScheduleImpact, 'Pending Assessment');

      final approvedVariation = assessedVariation.copyWith(
        status: VariationStatus.approved,
        appliedToContract: true,
      );

      expect(approvedVariation.isEligibleForOwnerDecision, isFalse);
      expect(approvedVariation.isOwnerWithdrawable, isFalse);
      expect(approvedVariation.appliedToContract, isTrue);
    });
  });
}
