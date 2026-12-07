import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/dto/owner_workspace_overview_dto.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/dto/owner_workspace_progress_dto.dart';

void main() {
  group('OwnerWorkspaceOverviewDto and ProgressDto Tests', () {
    test('parses sanitized workspace overview fixture JSON correctly', () {
      final file = File('test/features/workspace/fixtures/sanitized_workspace_overview_fixture.json');
      final jsonStr = file.readAsStringSync();
      final Map<String, dynamic> jsonMap = jsonDecode(jsonStr);

      final dto = OwnerWorkspaceOverviewDto.fromJson(jsonMap);

      expect(dto.id, 'proj-active-001');
      expect(dto.title, 'Colombo Villa Renovation');
      expect(dto.siteLocation, 'No. 42, Havelock Road, Colombo 05');
      expect(dto.contractorName, 'Apex Construction Pvt Ltd');
      expect(dto.contractorGrade, 'C1');
      expect(dto.status, 'ACTIVE');
      expect(dto.contractAmountMinorUnits, 1500000000);
      expect(dto.claimedAmountMinorUnits, 600000000);
      expect(dto.paidAmountMinorUnits, 450000000);
      expect(dto.reportedProgress, 0.42);
      expect(dto.acceptedProgress, 0.35);
      expect(dto.milestones.length, 2);
      expect(dto.notices.length, 1);

      // Verify domain mapping
      final domain = dto.toDomain();
      expect(domain.id, dto.id);
      expect(domain.title, dto.title);
      expect(domain.remainingBalanceMinorUnits, 1050000000);
      expect(domain.milestones.length, 2);
      expect(domain.notices.length, 1);
    });

    test('parses sanitized workspace progress fixture JSON with percentage normalization', () {
      final file = File('test/features/workspace/fixtures/sanitized_workspace_progress_fixture.json');
      final jsonStr = file.readAsStringSync();
      final Map<String, dynamic> jsonMap = jsonDecode(jsonStr);

      final progressDto = OwnerWorkspaceProgressDto.fromJson(jsonMap);
      expect(progressDto.projectId, 'proj-active-001');
      expect(progressDto.milestones.length, 2);

      final ms1 = progressDto.milestones[0];
      expect(ms1.id, 'ms-001');
      // 100.0 was normalized to 1.0 fraction
      expect(ms1.reportedProgress, 1.0);
      expect(ms1.acceptedProgress, 1.0);
      expect(ms1.tasks.length, 1);

      final ms2 = progressDto.milestones[1];
      expect(ms2.id, 'ms-002');
      // 65.0 normalized to 0.65, 45.0 normalized to 0.45
      expect(ms2.reportedProgress, 0.65);
      expect(ms2.acceptedProgress, 0.45);
      expect(ms2.tasks.length, 1);

      final domainMilestones = progressDto.toDomain();
      expect(domainMilestones.length, 2);
      expect(domainMilestones[0].tasks.length, 1);
      expect(domainMilestones[0].tasks[0].id, 'task-001');
    });

    test('normalizes progress correctly across fractions and percentages', () {
      expect(OwnerWorkspaceOverviewDto.normalizeProgress(0.75), 0.75);
      expect(OwnerWorkspaceOverviewDto.normalizeProgress(75), 0.75);
      expect(OwnerWorkspaceOverviewDto.normalizeProgress(100.0), 1.0);
      expect(OwnerWorkspaceOverviewDto.normalizeProgress(150), 1.0); // clamped to 1.0
      expect(OwnerWorkspaceOverviewDto.normalizeProgress(-5), 0.0); // clamped to 0.0
      expect(OwnerWorkspaceOverviewDto.normalizeProgress(null), 0.0);
      expect(OwnerWorkspaceOverviewDto.normalizeProgress('45.5'), 0.455);
      expect(OwnerWorkspaceOverviewDto.normalizeProgress('invalid'), 0.0);

      // Step 3: explicit reportedProgressFraction avoids 1.0% -> 100% ambiguity
      expect(
        OwnerWorkspaceOverviewDto.normalizeProgressFromJson(
          {'reportedProgress': 1.0, 'reportedProgressFraction': 0.01},
          'reportedProgressFraction',
          'reported_progress_fraction',
          'reportedProgress',
          'reported_progress',
        ),
        0.01,
      );
    });

    test('parses financial minor units accurately without floating point truncation', () {
      expect(OwnerWorkspaceOverviewDto.parseMinorUnits(1500000000), 1500000000);
      expect(OwnerWorkspaceOverviewDto.parseMinorUnits('1500000000'), 1500000000);
      expect(OwnerWorkspaceOverviewDto.parseMinorUnits('15000000.50'), 1500000050);
      expect(OwnerWorkspaceOverviewDto.parseMinorUnits(null), 0);
      expect(OwnerWorkspaceOverviewDto.parseMinorUnits('invalid'), 0);
    });

    test('normalizes status into canonical uppercase string', () {
      expect(OwnerWorkspaceOverviewDto.normalizeStatus('active'), 'ACTIVE');
      expect(OwnerWorkspaceOverviewDto.normalizeStatus('Completed'), 'COMPLETED');
      expect(OwnerWorkspaceOverviewDto.normalizeStatus('Handover'), 'HANDOVER');
      expect(OwnerWorkspaceOverviewDto.normalizeStatus(null), 'DRAFT');
    });

    test('handles snake_case backend keys gracefully', () {
      final snakeJson = {
        'project_id': 'proj-snake-001',
        'project_name': 'Kandy Hill Villa',
        'site_location': 'Peradeniya, Kandy',
        'contractor_name': 'Lanka Builders Ltd',
        'contractor_grade': 'C2',
        'project_status': 'PLANNING',
        'contract_amount_minor_units': 2500000000,
        'claimed_amount_minor_units': 0,
        'paid_amount_minor_units': 0,
        'reported_progress': 0.0,
        'accepted_progress': 0.0,
        'start_date': '2026-05-01T08:00:00.000Z',
        'target_completion_date': '2026-12-31T17:00:00.000Z',
      };

      final dto = OwnerWorkspaceOverviewDto.fromJson(snakeJson);
      expect(dto.id, 'proj-snake-001');
      expect(dto.title, 'Kandy Hill Villa');
      expect(dto.siteLocation, 'Peradeniya, Kandy');
      expect(dto.contractorName, 'Lanka Builders Ltd');
      expect(dto.contractorGrade, 'C2');
      expect(dto.status, 'PLANNING');
      expect(dto.contractAmountMinorUnits, 2500000000);
      expect(dto.reportedProgress, 0.0);
    });

    test('handles null and missing optional fields safely', () {
      final minimalJson = <String, dynamic>{
        'projectId': 'proj-min-001',
      };

      final dto = OwnerWorkspaceOverviewDto.fromJson(minimalJson);
      expect(dto.id, 'proj-min-001');
      expect(dto.title, '');
      expect(dto.status, 'DRAFT');
      expect(dto.contractAmountMinorUnits, 0);
      expect(dto.milestones, isEmpty);
      expect(dto.notices, isEmpty);

      final domain = dto.toDomain();
      expect(domain.id, 'proj-min-001');
      expect(domain.milestones, isEmpty);
    });

    test('parses AI photo check and notice DTOs correctly', () {
      final aiJson = {
        'readinessScore': 92,
        'summary': 'Reinforcement bars correctly tied and spaced.',
        'checkItems': [
          {
            'category': 'Structural',
            'observation': 'Spacing satisfies 150mm specification.',
            'passed': true,
          }
        ]
      };
      final aiDto = OwnerAiPhotoCheckDto.fromJson(aiJson);
      expect(aiDto.readinessScore, 92);
      expect(aiDto.checkItems.length, 1);
      final aiDomain = aiDto.toDomain();
      expect(aiDomain.readinessScore, 92);
      expect(aiDomain.checkItems.first.passed, isTrue);

      final noticeJson = {
        'noticeId': 'not-01',
        'title': 'Heavy Rain Alert',
        'message': 'Work suspended for today due to weather.',
        'category': 'General',
        'severity': 'warning',
      };
      final noticeDto = OwnerWorkspaceNoticeDto.fromJson(noticeJson);
      expect(noticeDto.id, 'not-01');
      expect(noticeDto.severity, 'warning');
      final noticeDomain = noticeDto.toDomain();
      expect(noticeDomain.id, 'not-01');
      expect(noticeDomain.severity, 'warning');
    });

    test('strictly excludes contractor-internal unpublished tasks (publishedToOwner: false)', () {
      final milestoneJson = {
        'milestoneId': 'ms-security-01',
        'milestoneName': 'Superstructure',
        'sequence': 2,
        'reported_progress': 50.0,
        'accepted_progress': 40.0,
        'status': 'InProgress',
        'target_amount_minor_units': 500000000,
        'tasks': [
          {
            'taskId': 't-pub-01',
            'title': 'Slab Concreting',
            'status': 'ReportedComplete',
            'published_to_owner': true,
          },
          {
            'taskId': 't-priv-02',
            'title': 'Internal Contractor Wage Reconciliation',
            'status': 'InProgress',
            'published_to_owner': false,
          },
          {
            'taskId': 't-priv-03',
            'title': 'Internal Subcontractor Dispute',
            'status': 'Blocked',
          },
        ],
      };

      final milestoneDto = OwnerWorkspaceMilestoneDto.fromJson(milestoneJson);
      expect(milestoneDto.tasks.length, 3);

      final domainMilestone = milestoneDto.toDomain();
      // Only the published task must be visible to the Owner
      expect(domainMilestone.tasks.length, 1);
      expect(domainMilestone.tasks.first.id, 't-pub-01');
      expect(domainMilestone.tasks.first.title, 'Slab Concreting');
    });
  });
}

