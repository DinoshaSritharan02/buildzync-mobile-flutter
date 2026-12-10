import '../../domain/models/active_project_models.dart';
import 'owner_workspace_overview_dto.dart';

/// Data Transfer Object representing the Project Progress response
/// from Dev2's endpoint: `GET /v1/owner/projects/{projectId}/workspace/progress`
/// or `GET /v1/projects/{projectId}/milestones`.
class OwnerWorkspaceProgressDto {
  final String projectId;
  final List<OwnerWorkspaceMilestoneDto> milestones;

  const OwnerWorkspaceProgressDto({
    required this.projectId,
    required this.milestones,
  });

  factory OwnerWorkspaceProgressDto.fromJson(Map<String, dynamic> json) {
    final projectId = json['projectId'] ?? json['project_id'] ?? '';
    final rawMilestones = json['milestones'] ?? json['items'] ?? json['milestoneItems'] ?? [];
    final List<OwnerWorkspaceMilestoneDto> list = [];
    if (rawMilestones is List) {
      for (final m in rawMilestones) {
        if (m is Map<String, dynamic>) {
          list.add(OwnerWorkspaceMilestoneDto.fromJson(m));
        }
      }
    }
    return OwnerWorkspaceProgressDto(
      projectId: projectId.toString(),
      milestones: list,
    );
  }

  List<ActiveMilestoneModel> toDomain() {
    return milestones.map((m) => m.toDomain()).toList();
  }
}

/// DTO representing an individual milestone.
class OwnerWorkspaceMilestoneDto {
  final String id;
  final String title;
  final int order;
  final double reportedProgress;
  final double acceptedProgress;
  final String status;
  final int targetAmountMinorUnits;
  final List<OwnerWorkspaceTaskDto> tasks;
  final DateTime? targetDate;
  final String? phase;
  final String? description;
  final List<String> photoUrls;
  final DateTime? reportedDate;
  final DateTime? acceptedDate;
  final OwnerAiPhotoCheckDto? aiCheck;

  const OwnerWorkspaceMilestoneDto({
    required this.id,
    required this.title,
    required this.order,
    required this.reportedProgress,
    required this.acceptedProgress,
    required this.status,
    required this.targetAmountMinorUnits,
    this.tasks = const [],
    this.targetDate,
    this.phase,
    this.description,
    this.photoUrls = const [],
    this.reportedDate,
    this.acceptedDate,
    this.aiCheck,
  });

  factory OwnerWorkspaceMilestoneDto.fromJson(Map<String, dynamic> json) {
    final id = json['milestoneId'] ?? json['milestone_id'] ?? json['id'] ?? '';
    final title = json['milestoneName'] ?? json['milestone_name'] ?? json['title'] ?? json['name'] ?? '';
    final order = json['order'] ?? json['sequence'] ?? json['milestoneSequence'] ?? 1;
    final reported = OwnerWorkspaceOverviewDto.normalizeProgressFromJson(
      json,
      'reportedProgressFraction',
      'reported_progress_fraction',
      'reportedProgress',
      'reported_progress',
    );
    final accepted = OwnerWorkspaceOverviewDto.normalizeProgressFromJson(
      json,
      'acceptedProgressFraction',
      'accepted_progress_fraction',
      'acceptedProgress',
      'accepted_progress',
    );
    final status = json['status'] ?? json['milestoneStatus'] ?? 'Pending';
    final targetAmount = OwnerWorkspaceOverviewDto.parseMinorUnits(
      json['targetAmountMinorUnits'] ??
          json['target_amount_minor_units'] ??
          json['amountMinorUnits'] ??
          json['amount'],
    );

    final rawTasks = json['tasks'] ?? json['taskItems'] ?? json['task_items'];
    final List<OwnerWorkspaceTaskDto> tasks = [];
    if (rawTasks is List) {
      for (final t in rawTasks) {
        if (t is Map<String, dynamic>) {
          tasks.add(OwnerWorkspaceTaskDto.fromJson(t));
        }
      }
    }

    final targetDateStr = json['targetDate'] ?? json['target_date'] ?? json['dueDate'] ?? json['due_date'];
    final targetDate = targetDateStr != null ? DateTime.tryParse(targetDateStr.toString()) : null;

    final reportedDateStr = json['reportedDate'] ?? json['reported_date'];
    final reportedDate = reportedDateStr != null ? DateTime.tryParse(reportedDateStr.toString()) : null;

    final acceptedDateStr = json['acceptedDate'] ?? json['accepted_date'];
    final acceptedDate = acceptedDateStr != null ? DateTime.tryParse(acceptedDateStr.toString()) : null;

    final rawPhotos = json['photoUrls'] ?? json['photo_urls'] ?? json['photos'];
    final List<String> photoUrls = [];
    if (rawPhotos is List) {
      for (final p in rawPhotos) {
        if (p != null) photoUrls.add(p.toString());
      }
    }

    OwnerAiPhotoCheckDto? aiCheck;
    final rawAi = json['aiCheck'] ?? json['ai_check'] ?? json['aiPhotoCheck'];
    if (rawAi is Map<String, dynamic>) {
      aiCheck = OwnerAiPhotoCheckDto.fromJson(rawAi);
    }

    return OwnerWorkspaceMilestoneDto(
      id: id.toString(),
      title: title.toString(),
      order: order is int ? order : int.tryParse(order.toString()) ?? 1,
      reportedProgress: reported,
      acceptedProgress: accepted,
      status: status.toString(),
      targetAmountMinorUnits: targetAmount,
      tasks: tasks,
      targetDate: targetDate,
      phase: json['phase']?.toString(),
      description: json['description']?.toString(),
      photoUrls: photoUrls,
      reportedDate: reportedDate,
      acceptedDate: acceptedDate,
      aiCheck: aiCheck,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'milestoneId': id,
      'title': title,
      'order': order,
      'reportedProgress': reportedProgress,
      'acceptedProgress': acceptedProgress,
      'status': status,
      'targetAmountMinorUnits': targetAmountMinorUnits,
      'tasks': tasks.map((t) => t.toJson()).toList(),
      if (targetDate != null) 'targetDate': targetDate!.toIso8601String(),
      if (phase != null) 'phase': phase,
      if (description != null) 'description': description,
      'photoUrls': photoUrls,
      if (reportedDate != null) 'reportedDate': reportedDate!.toIso8601String(),
      if (acceptedDate != null) 'acceptedDate': acceptedDate!.toIso8601String(),
    };
  }

  ActiveMilestoneModel toDomain() {
    return ActiveMilestoneModel(
      id: id,
      title: title,
      order: order,
      reportedProgress: reportedProgress,
      acceptedProgress: acceptedProgress,
      status: status,
      targetAmountMinorUnits: targetAmountMinorUnits,
      tasks: tasks.where((t) => t.publishedToOwner).map((t) => t.toDomain()).toList(),
      targetDate: targetDate,
      phase: phase,
      description: description,
      photoUrls: photoUrls,
      reportedDate: reportedDate,
      acceptedDate: acceptedDate,
      aiCheck: aiCheck?.toDomain(),
    );
  }
}

/// DTO representing an individual task under a milestone.
class OwnerWorkspaceTaskDto {
  final String id;
  final String title;
  final double reportedProgress;
  final double acceptedProgress;
  final String status;
  final String? flaggedIssueReason;
  final String? description;
  final String assigneeName;
  final bool isCompletedOnSite;
  final bool publishedToOwner;
  final bool ownerAccepted;
  final DateTime? ownerAcceptedAt;
  final String? ownerIssueNote;
  final String? ownerIssueStatus;
  final DateTime? completedAt;
  final String? completionNote;
  final List<String> verificationPhotos;
  final List<TaskEvidenceDocumentModel> evidenceDocuments;
  final int version;
  final String? parentTaskId;
  final bool isEligibleForDecision;

  const OwnerWorkspaceTaskDto({
    required this.id,
    required this.title,
    this.reportedProgress = 0.0,
    this.acceptedProgress = 0.0,
    required this.status,
    this.flaggedIssueReason,
    this.description,
    this.assigneeName = 'Lead Site Engineer',
    this.isCompletedOnSite = true,
    this.publishedToOwner = true,
    this.ownerAccepted = false,
    this.ownerAcceptedAt,
    this.ownerIssueNote,
    this.ownerIssueStatus,
    this.completedAt,
    this.completionNote,
    this.verificationPhotos = const [],
    this.evidenceDocuments = const [],
    this.version = 1,
    this.parentTaskId,
    this.isEligibleForDecision = true,
  });

  factory OwnerWorkspaceTaskDto.fromJson(Map<String, dynamic> json) {
    final id = json['taskId'] ?? json['task_id'] ?? json['id'] ?? '';
    final title = json['title'] ?? json['taskName'] ?? json['name'] ?? '';
    final reported = OwnerWorkspaceOverviewDto.normalizeProgressFromJson(
      json,
      'reportedProgressFraction',
      'reported_progress_fraction',
      'reportedProgress',
      'reported_progress',
    );
    final accepted = OwnerWorkspaceOverviewDto.normalizeProgressFromJson(
      json,
      'acceptedProgressFraction',
      'accepted_progress_fraction',
      'acceptedProgress',
      'accepted_progress',
    );
    final status = json['status'] ?? 'NotStarted';
    final flaggedIssueReason = json['flaggedIssueReason'] ?? json['flagged_issue_reason'];
    final description = json['description'];
    final assigneeName = json['assigneeName'] ?? json['assignee_name'] ?? 'Lead Site Engineer';
    final isCompleted = json['isCompletedOnSite'] ?? json['is_completed_on_site'] ?? (status == 'ReportedComplete');
    final published = json['publishedToOwner'] ?? json['published_to_owner'] ?? false;
    final ownerAccepted = json['ownerAccepted'] ?? json['owner_accepted'] ?? (status == 'Accepted');
    final ownerIssueNote = json['ownerIssueNote'] ?? json['owner_issue_note'] ?? json['issueNote'];
    final ownerIssueStatus = json['ownerIssueStatus'] ?? json['owner_issue_status'];
    final version = json['version'] ?? 1;
    final parentTaskId = json['parentTaskId'] ?? json['parent_task_id'];
    final eligible = json['isEligibleForDecision'] ?? json['is_eligible_for_decision'] ?? true;

    final rawPhotos = json['verificationPhotos'] ?? json['verification_photos'] ?? json['photoUrls'] ?? json['photo_urls'];
    final List<String> photos = [];
    if (rawPhotos is List) {
      for (final p in rawPhotos) {
        if (p != null) photos.add(p.toString());
      }
    }

    final rawDocs = json['evidenceDocuments'] ?? json['evidence_documents'];
    final List<TaskEvidenceDocumentModel> docs = [];
    if (rawDocs is List) {
      for (final d in rawDocs) {
        if (d is Map) {
          docs.add(TaskEvidenceDocumentModel(
            url: d['url']?.toString() ?? '',
            fileName: d['fileName']?.toString() ?? d['name']?.toString() ?? 'document.pdf',
            mimeType: d['mimeType']?.toString() ?? 'application/pdf',
            fileAssetId: d['fileAssetId']?.toString(),
          ));
        }
      }
    }

    return OwnerWorkspaceTaskDto(
      id: id.toString(),
      title: title.toString(),
      reportedProgress: reported,
      acceptedProgress: accepted,
      status: status.toString(),
      flaggedIssueReason: flaggedIssueReason?.toString(),
      description: description?.toString(),
      assigneeName: assigneeName.toString(),
      isCompletedOnSite: isCompleted == true,
      publishedToOwner: published == true,
      ownerAccepted: ownerAccepted == true,
      ownerIssueNote: ownerIssueNote?.toString(),
      ownerIssueStatus: ownerIssueStatus?.toString(),
      verificationPhotos: photos,
      evidenceDocuments: docs,
      version: version is int ? version : int.tryParse(version.toString()) ?? 1,
      parentTaskId: parentTaskId?.toString(),
      isEligibleForDecision: eligible == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'taskId': id,
      'title': title,
      'reportedProgress': reportedProgress,
      'acceptedProgress': acceptedProgress,
      'status': status,
      if (flaggedIssueReason != null) 'flaggedIssueReason': flaggedIssueReason,
      if (description != null) 'description': description,
      'assigneeName': assigneeName,
      'isCompletedOnSite': isCompletedOnSite,
      'publishedToOwner': publishedToOwner,
      'ownerAccepted': ownerAccepted,
      if (ownerIssueNote != null) 'ownerIssueNote': ownerIssueNote,
      if (ownerIssueStatus != null) 'ownerIssueStatus': ownerIssueStatus,
      'verificationPhotos': verificationPhotos,
      'version': version,
      if (parentTaskId != null) 'parentTaskId': parentTaskId,
      'isEligibleForDecision': isEligibleForDecision,
    };
  }

  ActiveTaskModel toDomain() {
    return ActiveTaskModel(
      id: id,
      title: title,
      reportedProgress: reportedProgress,
      acceptedProgress: acceptedProgress,
      status: status,
      flaggedIssueReason: flaggedIssueReason,
      description: description,
      assigneeName: assigneeName,
      isCompletedOnSite: isCompletedOnSite,
      publishedToOwner: publishedToOwner,
      ownerAccepted: ownerAccepted,
      ownerAcceptedAt: ownerAcceptedAt,
      ownerIssueNote: ownerIssueNote,
      ownerIssueStatus: ownerIssueStatus,
      completedAt: completedAt,
      completionNote: completionNote,
      verificationPhotos: verificationPhotos,
      evidenceDocuments: evidenceDocuments,
      version: version,
      parentTaskId: parentTaskId,
      isEligibleForDecision: isEligibleForDecision,
    );
  }
}

/// DTO representing an AI visual pre-check advisory report.
class OwnerAiPhotoCheckDto {
  final int readinessScore;
  final String summary;
  final List<OwnerAiInspectionItemDto> checkItems;
  final String disclaimer;

  const OwnerAiPhotoCheckDto({
    required this.readinessScore,
    required this.summary,
    required this.checkItems,
    this.disclaimer =
        'Visual photo aid only — not structural certification. Final acceptance remains with Project Owner.',
  });

  factory OwnerAiPhotoCheckDto.fromJson(Map<String, dynamic> json) {
    final score = json['readinessScore'] ?? json['readiness_score'] ?? 85;
    final summary = json['summary'] ?? json['commentary'] ?? '';
    final rawItems = json['checkItems'] ?? json['check_items'];
    final List<OwnerAiInspectionItemDto> items = [];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          items.add(OwnerAiInspectionItemDto.fromJson(item));
        }
      }
    }
    return OwnerAiPhotoCheckDto(
      readinessScore: score is int ? score : int.tryParse(score.toString()) ?? 85,
      summary: summary.toString(),
      checkItems: items,
      disclaimer: json['disclaimer']?.toString() ??
          'Visual photo aid only — not structural certification. Final acceptance remains with Project Owner.',
    );
  }

  AiPhotoCheckModel toDomain() {
    return AiPhotoCheckModel(
      readinessScore: readinessScore,
      summary: summary,
      checkItems: checkItems.map((i) => i.toDomain()).toList(),
      disclaimer: disclaimer,
    );
  }
}

/// DTO representing an individual AI inspection item.
class OwnerAiInspectionItemDto {
  final String category;
  final String observation;
  final bool passed;

  const OwnerAiInspectionItemDto({
    required this.category,
    required this.observation,
    required this.passed,
  });

  factory OwnerAiInspectionItemDto.fromJson(Map<String, dynamic> json) {
    return OwnerAiInspectionItemDto(
      category: (json['category'] ?? 'General').toString(),
      observation: (json['observation'] ?? '').toString(),
      passed: json['passed'] == true,
    );
  }

  AiInspectionItem toDomain() {
    return AiInspectionItem(
      category: category,
      observation: observation,
      passed: passed,
    );
  }
}

/// DTO representing project notices or alerts on the overview.
class OwnerWorkspaceNoticeDto {
  final String id;
  final String title;
  final String message;
  final String category;
  final DateTime timestamp;
  final String severity;

  const OwnerWorkspaceNoticeDto({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.timestamp,
    this.severity = 'info',
  });

  factory OwnerWorkspaceNoticeDto.fromJson(Map<String, dynamic> json) {
    final id = json['id'] ?? json['noticeId'] ?? '';
    final title = json['title'] ?? '';
    final message = json['message'] ?? json['content'] ?? json['detail'] ?? '';
    final category = json['category'] ?? 'General';
    final dateStr = json['timestamp'] ?? json['date'] ?? json['createdAt'] ?? json['created_at'];
    final timestamp = dateStr != null ? DateTime.tryParse(dateStr.toString()) ?? DateTime.now() : DateTime.now();
    final severity = json['severity'] ?? json['type'] ?? 'info';

    return OwnerWorkspaceNoticeDto(
      id: id.toString(),
      title: title.toString(),
      message: message.toString(),
      category: category.toString(),
      timestamp: timestamp,
      severity: severity.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'category': category,
      'timestamp': timestamp.toIso8601String(),
      'severity': severity,
    };
  }

  ActiveProjectNotice toDomain() {
    return ActiveProjectNotice(
      id: id,
      title: title,
      message: message,
      category: category,
      timestamp: timestamp,
      severity: severity,
    );
  }
}
