import '../../domain/models/active_project_models.dart';
import 'owner_workspace_progress_dto.dart';

/// Data Transfer Object representing the Owner Workspace Overview response
/// from Dev2's endpoint: `GET /v1/owner/projects/{projectId}/workspace/overview`.
///
/// Designed to handle both camelCase and snake_case backend JSON payloads,
/// normalized fractional progress (0.0 to 1.0), integer minor-unit finances,
/// ISO 8601 timestamps, and canonical status mapping.
class OwnerWorkspaceOverviewDto {
  final String id;
  final String title;
  final String siteLocation;
  final String contractorName;
  final String contractorGrade;
  final String status;
  final int contractAmountMinorUnits;
  final int claimedAmountMinorUnits;
  final int paidAmountMinorUnits;
  final double reportedProgress;
  final double acceptedProgress;
  final DateTime startDate;
  final DateTime targetCompletionDate;
  final List<OwnerWorkspaceMilestoneDto> milestones;
  final List<OwnerWorkspaceNoticeDto> notices;

  const OwnerWorkspaceOverviewDto({
    required this.id,
    required this.title,
    required this.siteLocation,
    required this.contractorName,
    required this.contractorGrade,
    required this.status,
    required this.contractAmountMinorUnits,
    required this.claimedAmountMinorUnits,
    required this.paidAmountMinorUnits,
    required this.reportedProgress,
    required this.acceptedProgress,
    required this.startDate,
    required this.targetCompletionDate,
    this.milestones = const [],
    this.notices = const [],
  });

  /// Normalizes progress numbers to a double fraction between 0.0 and 1.0.
  /// If explicit fraction field is supplied, clamps directly; otherwise converts percentage (>1.0) or fraction.
  static double normalizeProgress(dynamic value) {
    if (value == null) return 0.0;
    final numVal = value is num ? value.toDouble() : double.tryParse(value.toString()) ?? 0.0;
    if (numVal > 1.0) {
      return (numVal / 100.0).clamp(0.0, 1.0);
    }
    return numVal.clamp(0.0, 1.0);
  }

  static double normalizeProgressFromJson(
    Map<String, dynamic> json,
    String fractionKey,
    String fractionSnakeKey,
    String valueKey,
    String valueSnakeKey,
  ) {
    final frac = json[fractionKey] ?? json[fractionSnakeKey];
    if (frac != null) {
      final fracVal = frac is num ? frac.toDouble() : double.tryParse(frac.toString()) ?? 0.0;
      return fracVal.clamp(0.0, 1.0);
    }
    return normalizeProgress(json[valueKey] ?? json[valueSnakeKey]);
  }

  /// Parses monetary amounts into integer minor units (cents).
  static int parseMinorUnits(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) {
      final intVal = int.tryParse(value);
      if (intVal != null) return intVal;
      final doubleVal = double.tryParse(value);
      if (doubleVal != null) return (doubleVal * 100).round();
    }
    return 0;
  }

  /// Normalizes project status into canonical uppercase string.
  static String normalizeStatus(dynamic value) {
    if (value == null) return 'DRAFT';
    final s = value.toString().toUpperCase().trim();
    const valid = {'DRAFT', 'PLANNING', 'ACTIVE', 'SUSPENDED', 'COMPLETED', 'HANDOVER'};
    if (valid.contains(s)) return s;
    return s;
  }

  factory OwnerWorkspaceOverviewDto.fromJson(Map<String, dynamic> json) {
    final id = json['projectId'] ?? json['project_id'] ?? json['id'] ?? '';
    final title = json['projectName'] ?? json['project_name'] ?? json['title'] ?? json['name'] ?? '';
    final siteLocation = json['siteLocation'] ?? json['site_location'] ?? json['location'] ?? '';
    final contractorName = json['contractorName'] ?? json['contractor_name'] ?? json['contractor'] ?? '';
    final contractorGrade = json['contractorGrade'] ?? json['contractor_grade'] ?? 'C1';
    final status = normalizeStatus(json['status'] ?? json['projectStatus'] ?? json['project_status']);

    final contractAmount = parseMinorUnits(
      json['contractAmountMinorUnits'] ??
          json['contract_amount_minor_units'] ??
          json['contractAmount'] ??
          json['contract_amount'],
    );
    final claimedAmount = parseMinorUnits(
      json['claimedAmountMinorUnits'] ??
          json['claimed_amount_minor_units'] ??
          json['claimedAmount'] ??
          json['claimed_amount'],
    );
    final paidAmount = parseMinorUnits(
      json['paidAmountMinorUnits'] ??
          json['paid_amount_minor_units'] ??
          json['paidAmount'] ??
          json['paid_amount'],
    );

    final reportedFrac = json['reportedProgressFraction'] ?? json['reported_progress_fraction'];
    final acceptedFrac = json['acceptedProgressFraction'] ?? json['accepted_progress_fraction'];
    final reportedProgress = reportedFrac != null
        ? (reportedFrac is num ? reportedFrac.toDouble() : double.tryParse(reportedFrac.toString()) ?? 0.0).clamp(0.0, 1.0)
        : normalizeProgress(json['reportedProgress'] ?? json['reported_progress']);
    final acceptedProgress = acceptedFrac != null
        ? (acceptedFrac is num ? acceptedFrac.toDouble() : double.tryParse(acceptedFrac.toString()) ?? 0.0).clamp(0.0, 1.0)
        : normalizeProgress(json['acceptedProgress'] ?? json['accepted_progress']);

    final startDateStr = json['startDate'] ?? json['start_date'];
    final startDate = startDateStr != null ? DateTime.tryParse(startDateStr.toString()) ?? DateTime.now() : DateTime.now();

    final targetDateStr = json['targetCompletionDate'] ?? json['target_completion_date'] ?? json['targetDate'] ?? json['target_date'];
    final targetCompletionDate = targetDateStr != null
        ? DateTime.tryParse(targetDateStr.toString()) ?? DateTime.now().add(const Duration(days: 180))
        : DateTime.now().add(const Duration(days: 180));

    final rawMilestones = json['milestones'] ?? json['milestoneItems'] ?? json['milestone_items'];
    final List<OwnerWorkspaceMilestoneDto> milestones = [];
    if (rawMilestones is List) {
      for (final item in rawMilestones) {
        if (item is Map<String, dynamic>) {
          milestones.add(OwnerWorkspaceMilestoneDto.fromJson(item));
        }
      }
    }

    final rawNotices = json['notices'] ?? json['projectNotices'] ?? json['project_notices'];
    final List<OwnerWorkspaceNoticeDto> notices = [];
    if (rawNotices is List) {
      for (final item in rawNotices) {
        if (item is Map<String, dynamic>) {
          notices.add(OwnerWorkspaceNoticeDto.fromJson(item));
        }
      }
    }

    return OwnerWorkspaceOverviewDto(
      id: id.toString(),
      title: title.toString(),
      siteLocation: siteLocation.toString(),
      contractorName: contractorName.toString(),
      contractorGrade: contractorGrade.toString(),
      status: status,
      contractAmountMinorUnits: contractAmount,
      claimedAmountMinorUnits: claimedAmount,
      paidAmountMinorUnits: paidAmount,
      reportedProgress: reportedProgress,
      acceptedProgress: acceptedProgress,
      startDate: startDate,
      targetCompletionDate: targetCompletionDate,
      milestones: milestones,
      notices: notices,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'projectId': id,
      'projectName': title,
      'siteLocation': siteLocation,
      'contractorName': contractorName,
      'contractorGrade': contractorGrade,
      'status': status,
      'contractAmountMinorUnits': contractAmountMinorUnits,
      'claimedAmountMinorUnits': claimedAmountMinorUnits,
      'paidAmountMinorUnits': paidAmountMinorUnits,
      'reportedProgress': reportedProgress,
      'acceptedProgress': acceptedProgress,
      'startDate': startDate.toIso8601String(),
      'targetCompletionDate': targetCompletionDate.toIso8601String(),
      'milestones': milestones.map((m) => m.toJson()).toList(),
      'notices': notices.map((n) => n.toJson()).toList(),
    };
  }

  /// Converts this DTO into the domain [ActiveProjectModel].
  ActiveProjectModel toDomain() {
    return ActiveProjectModel(
      id: id,
      title: title,
      siteLocation: siteLocation,
      contractorName: contractorName,
      contractorGrade: contractorGrade,
      status: status,
      contractAmountMinorUnits: contractAmountMinorUnits,
      claimedAmountMinorUnits: claimedAmountMinorUnits,
      paidAmountMinorUnits: paidAmountMinorUnits,
      reportedProgress: reportedProgress,
      acceptedProgress: acceptedProgress,
      startDate: startDate,
      targetCompletionDate: targetCompletionDate,
      milestones: milestones.map((m) => m.toDomain()).toList(),
      notices: notices.map((n) => n.toDomain()).toList(),
    );
  }
}
