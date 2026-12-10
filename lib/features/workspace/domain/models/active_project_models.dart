library;

/// Domain models for Owner Active Project execution, milestones, tasks, and notices.
class ActiveProjectModel {
  final String id;
  final String? agreementId;
  final String title;
  final String siteLocation;
  final String contractorName;
  final String contractorGrade;
  final String status; // DRAFT, PLANNING, ACTIVE, SUSPENDED, COMPLETED, HANDOVER
  final bool isDirect;
  final String? coverPhotoUrl;
  final int contractAmountMinorUnits;
  final int claimedAmountMinorUnits;
  final int paidAmountMinorUnits;
  final double reportedProgress;
  final double acceptedProgress;
  final DateTime startDate;
  final DateTime targetCompletionDate;
  final List<ActiveMilestoneModel> milestones;
  final List<ActiveProjectNotice> notices;
  final int? totalMilestonesCount;
  final int? completedMilestonesCount;
  final bool? allMilestonesAccepted;

  const ActiveProjectModel({
    required this.id,
    this.agreementId,
    required this.title,
    required this.siteLocation,
    required this.contractorName,
    required this.contractorGrade,
    required this.status,
    this.isDirect = false,
    this.coverPhotoUrl,
    required this.contractAmountMinorUnits,
    required this.claimedAmountMinorUnits,
    required this.paidAmountMinorUnits,
    required this.reportedProgress,
    required this.acceptedProgress,
    required this.startDate,
    required this.targetCompletionDate,
    required this.milestones,
    this.notices = const [],
    this.totalMilestonesCount,
    this.completedMilestonesCount,
    this.allMilestonesAccepted,
  });

  int get resolvedTotalMilestonesCount =>
      totalMilestonesCount ?? milestones.length;

  int get resolvedCompletedMilestonesCount =>
      completedMilestonesCount ??
      milestones
          .where((m) =>
              m.status == 'Accepted' ||
              (m.displayTotalTasksCount > 0 &&
                  m.displayAcceptedTasksCount >= m.displayTotalTasksCount) ||
              m.acceptedProgress >= 1.0)
          .length;

  bool get isAllMilestonesCompleted =>
      allMilestonesAccepted ??
      (resolvedTotalMilestonesCount > 0 &&
          resolvedCompletedMilestonesCount == resolvedTotalMilestonesCount);

  ActiveMilestoneModel? get currentActiveMilestone {
    for (final ms in milestones) {
      if (ms.status == 'InProgress') {
        return ms;
      }
    }
    for (final ms in milestones) {
      if (ms.status != 'Accepted') {
        return ms;
      }
    }
    return milestones.isNotEmpty ? milestones.last : null;
  }

  int get remainingBalanceMinorUnits =>
      (contractAmountMinorUnits - paidAmountMinorUnits).clamp(0, contractAmountMinorUnits);

  ActiveProjectModel copyWith({
    String? id,
    String? agreementId,
    String? title,
    String? siteLocation,
    String? contractorName,
    String? contractorGrade,
    String? status,
    bool? isDirect,
    String? coverPhotoUrl,
    int? contractAmountMinorUnits,
    int? claimedAmountMinorUnits,
    int? paidAmountMinorUnits,
    double? reportedProgress,
    double? acceptedProgress,
    DateTime? startDate,
    DateTime? targetCompletionDate,
    List<ActiveMilestoneModel>? milestones,
    List<ActiveProjectNotice>? notices,
    int? totalMilestonesCount,
    int? completedMilestonesCount,
    bool? allMilestonesAccepted,
  }) {
    return ActiveProjectModel(
      id: id ?? this.id,
      agreementId: agreementId ?? this.agreementId,
      title: title ?? this.title,
      siteLocation: siteLocation ?? this.siteLocation,
      contractorName: contractorName ?? this.contractorName,
      contractorGrade: contractorGrade ?? this.contractorGrade,
      status: status ?? this.status,
      isDirect: isDirect ?? this.isDirect,
      coverPhotoUrl: coverPhotoUrl ?? this.coverPhotoUrl,
      contractAmountMinorUnits: contractAmountMinorUnits ?? this.contractAmountMinorUnits,
      claimedAmountMinorUnits: claimedAmountMinorUnits ?? this.claimedAmountMinorUnits,
      paidAmountMinorUnits: paidAmountMinorUnits ?? this.paidAmountMinorUnits,
      reportedProgress: reportedProgress ?? this.reportedProgress,
      acceptedProgress: acceptedProgress ?? this.acceptedProgress,
      startDate: startDate ?? this.startDate,
      targetCompletionDate: targetCompletionDate ?? this.targetCompletionDate,
      milestones: milestones ?? this.milestones,
      notices: notices ?? this.notices,
      totalMilestonesCount: totalMilestonesCount ?? this.totalMilestonesCount,
      completedMilestonesCount: completedMilestonesCount ?? this.completedMilestonesCount,
      allMilestonesAccepted: allMilestonesAccepted ?? this.allMilestonesAccepted,
    );
  }
}

class WbsTaskStatusItem {
  final String id;
  final String title;
  final String status; // Pending, InProgress, PendingPMVerification, Published, ReinspectionRequired, FlaggedIssue, Accepted
  final int completionPct;
  final String assigneeName;
  final bool publishedToOwner;
  final bool ownerAccepted;
  final String? ownerIssueStatus;
  final int photoCount;

  const WbsTaskStatusItem({
    required this.id,
    required this.title,
    required this.status,
    this.completionPct = 0,
    this.assigneeName = 'Site Team',
    this.publishedToOwner = false,
    this.ownerAccepted = false,
    this.ownerIssueStatus,
    this.photoCount = 0,
  });

  bool get hasOpenIssue =>
      status == 'FlaggedIssue' ||
      ownerIssueStatus == 'Open' ||
      ownerIssueStatus == 'Flagged';
}

class MilestoneFinanceBreakdown {
  final int plannedBaseMinorUnits;
  final int baseSalaryMinorUnits;
  final int baseMaterialMinorUnits;
  final int acceptedClaimsBaseMinorUnits;
  final int extraVariationMinorUnits;
  final int extraUnforeseenMinorUnits;
  final int extraSalaryMinorUnits;
  final int extraMaterialMinorUnits;
  final int totalExtraMinorUnits;
  final int acceptedClaimsTotalMinorUnits;
  final int pendingExtraMinorUnits;

  const MilestoneFinanceBreakdown({
    this.plannedBaseMinorUnits = 0,
    this.baseSalaryMinorUnits = 0,
    this.baseMaterialMinorUnits = 0,
    this.acceptedClaimsBaseMinorUnits = 0,
    this.extraVariationMinorUnits = 0,
    this.extraUnforeseenMinorUnits = 0,
    this.extraSalaryMinorUnits = 0,
    this.extraMaterialMinorUnits = 0,
    this.totalExtraMinorUnits = 0,
    this.acceptedClaimsTotalMinorUnits = 0,
    this.pendingExtraMinorUnits = 0,
  });
}

class ActiveMilestoneModel {
  final String id;
  final String title;
  final int order;
  final double reportedProgress;
  final double acceptedProgress;
  final String status; // Pending, InProgress, Reported, Accepted, Blocked
  final int targetAmountMinorUnits;
  final List<ActiveTaskModel> tasks;
  final DateTime? targetDate;
  final String? phase;
  final String? description;
  final List<String> photoUrls;
  final DateTime? reportedDate;
  final DateTime? acceptedDate;
  final AiPhotoCheckModel? aiCheck;
  final MilestoneFinanceBreakdown? financeBreakdown;
  final List<WbsTaskStatusItem> wbsTasks;
  final int? serverTotalTasksCount;
  final int? serverAcceptedTasksCount;
  final int? serverPublishedTasksCount;

  const ActiveMilestoneModel({
    required this.id,
    required this.title,
    required this.order,
    required this.reportedProgress,
    required this.acceptedProgress,
    required this.status,
    required this.targetAmountMinorUnits,
    this.tasks = const [],
    this.wbsTasks = const [],
    this.serverTotalTasksCount,
    this.serverAcceptedTasksCount,
    this.serverPublishedTasksCount,
    this.targetDate,
    this.phase,
    this.description,
    this.photoUrls = const [],
    this.reportedDate,
    this.acceptedDate,
    this.aiCheck,
    this.financeBreakdown,
  });

  int get displayTotalTasksCount =>
      serverTotalTasksCount ?? (wbsTasks.isNotEmpty ? wbsTasks.length : tasks.length);

  int get displayAcceptedTasksCount =>
      serverAcceptedTasksCount ??
      (wbsTasks.isNotEmpty
          ? wbsTasks.where((t) => t.ownerAccepted || t.status == 'Accepted').length
          : acceptedTasksCount);

  int get displayPublishedTasksCount =>
      serverPublishedTasksCount ??
      (wbsTasks.isNotEmpty
          ? wbsTasks.where((t) => t.publishedToOwner).length
          : publishedTasksCount);

  List<WbsTaskStatusItem> get displayAllTasks {
    if (wbsTasks.isNotEmpty) return wbsTasks;
    return tasks
        .map((t) => WbsTaskStatusItem(
              id: t.id,
              title: t.title,
              status: t.ownerAccepted
                  ? 'Accepted'
                  : t.hasOpenIssue
                      ? 'FlaggedIssue'
                      : (t.status == 'ReinspectionRequired' || t.ownerIssueStatus == 'Rectified')
                          ? 'ReinspectionRequired'
                          : t.publishedToOwner
                              ? 'Published'
                              : (t.isCompletedOnSite ? 'PendingPMVerification' : 'Pending'),
              completionPct: (t.reportedProgress * 100).round(),
              assigneeName: t.assigneeName,
              publishedToOwner: t.publishedToOwner,
              ownerAccepted: t.ownerAccepted,
              ownerIssueStatus: t.ownerIssueStatus,
              photoCount: t.verificationPhotos.length,
            ))
        .toList();
  }

  int get flaggedTasksCount =>
      tasks.where((t) => t.hasOpenIssue).length;

  int get acceptedTasksCount =>
      tasks.where((t) => t.status == 'Accepted' || t.ownerAccepted).length;

  int get publishedTasksCount =>
      tasks.where((t) => t.publishedToOwner).length;

  int get pendingOwnerReviewCount =>
      tasks.where((t) => t.publishedToOwner && t.isCompletedOnSite && !t.ownerAccepted && !t.hasOpenIssue).length;

  int get totalPhotosCount =>
      tasks.fold<int>(0, (sum, t) => sum + (t.publishedToOwner ? t.verificationPhotos.length : 0)) +
      photoUrls.length;

  bool get isEligibleForQualitySignOff {
    final published = tasks.where((t) => t.publishedToOwner).toList();
    if (published.isEmpty) return false;
    final allPublishedAccepted = published.every((t) => t.isCompletedOnSite && t.ownerAccepted && !t.hasOpenIssue);
    if (!allPublishedAccepted) return false;
    if (displayTotalTasksCount > 0 && displayAcceptedTasksCount < displayTotalTasksCount) {
      return false;
    }
    return true;
  }

  ActiveMilestoneModel copyWith({
    String? id,
    String? title,
    int? order,
    double? reportedProgress,
    double? acceptedProgress,
    String? status,
    int? targetAmountMinorUnits,
    List<ActiveTaskModel>? tasks,
    List<WbsTaskStatusItem>? wbsTasks,
    int? serverTotalTasksCount,
    int? serverAcceptedTasksCount,
    int? serverPublishedTasksCount,
    DateTime? targetDate,
    String? phase,
    String? description,
    List<String>? photoUrls,
    DateTime? reportedDate,
    DateTime? acceptedDate,
    AiPhotoCheckModel? aiCheck,
    MilestoneFinanceBreakdown? financeBreakdown,
  }) {
    return ActiveMilestoneModel(
      id: id ?? this.id,
      title: title ?? this.title,
      order: order ?? this.order,
      reportedProgress: reportedProgress ?? this.reportedProgress,
      acceptedProgress: acceptedProgress ?? this.acceptedProgress,
      status: status ?? this.status,
      targetAmountMinorUnits: targetAmountMinorUnits ?? this.targetAmountMinorUnits,
      tasks: tasks ?? this.tasks,
      wbsTasks: wbsTasks ?? this.wbsTasks,
      serverTotalTasksCount: serverTotalTasksCount ?? this.serverTotalTasksCount,
      serverAcceptedTasksCount: serverAcceptedTasksCount ?? this.serverAcceptedTasksCount,
      serverPublishedTasksCount: serverPublishedTasksCount ?? this.serverPublishedTasksCount,
      targetDate: targetDate ?? this.targetDate,
      phase: phase ?? this.phase,
      description: description ?? this.description,
      photoUrls: photoUrls ?? this.photoUrls,
      reportedDate: reportedDate ?? this.reportedDate,
      acceptedDate: acceptedDate ?? this.acceptedDate,
      aiCheck: aiCheck ?? this.aiCheck,
      financeBreakdown: financeBreakdown ?? this.financeBreakdown,
    );
  }
}

class TaskEvidenceDocumentModel {
  final String url;
  final String fileName;
  final String mimeType;
  final String? fileAssetId;

  const TaskEvidenceDocumentModel({
    required this.url,
    required this.fileName,
    required this.mimeType,
    this.fileAssetId,
  });
}

class ActiveTaskModel {
  final String id;
  final String title;
  final double reportedProgress;
  final double acceptedProgress;
  final String status; // NotStarted, InProgress, Accepted, FlaggedIssue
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

  const ActiveTaskModel({
    required this.id,
    required this.title,
    required this.reportedProgress,
    required this.acceptedProgress,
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

  bool get hasOpenIssue =>
      status == 'FlaggedIssue' ||
      ownerIssueStatus == 'Open' ||
      ownerIssueStatus == 'Flagged';

  ActiveTaskModel copyWith({
    String? id,
    String? title,
    double? reportedProgress,
    double? acceptedProgress,
    String? status,
    String? flaggedIssueReason,
    String? description,
    String? assigneeName,
    bool? isCompletedOnSite,
    bool? publishedToOwner,
    bool? ownerAccepted,
    DateTime? ownerAcceptedAt,
    String? ownerIssueNote,
    String? ownerIssueStatus,
    DateTime? completedAt,
    String? completionNote,
    List<String>? verificationPhotos,
    List<TaskEvidenceDocumentModel>? evidenceDocuments,
    int? version,
    String? parentTaskId,
    bool? isEligibleForDecision,
  }) {
    return ActiveTaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      reportedProgress: reportedProgress ?? this.reportedProgress,
      acceptedProgress: acceptedProgress ?? this.acceptedProgress,
      status: status ?? this.status,
      flaggedIssueReason: flaggedIssueReason ?? this.flaggedIssueReason,
      description: description ?? this.description,
      assigneeName: assigneeName ?? this.assigneeName,
      isCompletedOnSite: isCompletedOnSite ?? this.isCompletedOnSite,
      publishedToOwner: publishedToOwner ?? this.publishedToOwner,
      ownerAccepted: ownerAccepted ?? this.ownerAccepted,
      ownerAcceptedAt: ownerAcceptedAt ?? this.ownerAcceptedAt,
      ownerIssueNote: ownerIssueNote ?? this.ownerIssueNote,
      ownerIssueStatus: ownerIssueStatus ?? this.ownerIssueStatus,
      completedAt: completedAt ?? this.completedAt,
      completionNote: completionNote ?? this.completionNote,
      verificationPhotos: verificationPhotos ?? this.verificationPhotos,
      evidenceDocuments: evidenceDocuments ?? this.evidenceDocuments,
      version: version ?? this.version,
      parentTaskId: parentTaskId ?? this.parentTaskId,
      isEligibleForDecision: isEligibleForDecision ?? this.isEligibleForDecision,
    );
  }
}

class AiPhotoCheckModel {
  final int readinessScore;
  final String summary;
  final List<AiInspectionItem> checkItems;
  final String disclaimer;

  const AiPhotoCheckModel({
    required this.readinessScore,
    required this.summary,
    required this.checkItems,
    this.disclaimer =
        'Visual photo aid only — not structural certification. Final acceptance remains with Project Owner.',
  });
}

class AiInspectionItem {
  final String category;
  final String observation;
  final bool passed;

  const AiInspectionItem({
    required this.category,
    required this.observation,
    required this.passed,
  });
}

class ActiveProjectNotice {
  final String id;
  final String title;
  final String message;
  final String category;
  final DateTime timestamp;
  final String severity;

  const ActiveProjectNotice({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.timestamp,
    this.severity = 'info',
  });
}

class OwnerProjectInviteMilestonePreview {
  final String title;
  final int plannedAmountMinorUnits;
  final String targetDate;

  const OwnerProjectInviteMilestonePreview({
    required this.title,
    required this.plannedAmountMinorUnits,
    required this.targetDate,
  });
}

class OwnerProjectInviteModel {
  final String id;
  final String projectId;
  final String projectCode;
  final String title;
  final String projectType;
  final String location;
  final String district;
  final String contractorName;
  final String contractorGrade;
  final String inviteCode;
  final String? invitedOwnerEmail;
  final int approvedContractMinorUnits;
  final double retentionPct;
  final int defectLiabilityMonths;
  final String? paymentTermsText;
  final String startDate;
  final String expectedCompletionDate;
  final int milestonesCount;
  final List<OwnerProjectInviteMilestonePreview> milestonesPreview;
  final String status;

  const OwnerProjectInviteModel({
    required this.id,
    required this.projectId,
    required this.projectCode,
    required this.title,
    required this.projectType,
    required this.location,
    required this.district,
    required this.contractorName,
    required this.contractorGrade,
    required this.inviteCode,
    this.invitedOwnerEmail,
    required this.approvedContractMinorUnits,
    required this.retentionPct,
    required this.defectLiabilityMonths,
    this.paymentTermsText,
    required this.startDate,
    required this.expectedCompletionDate,
    required this.milestonesCount,
    this.milestonesPreview = const [],
    required this.status,
  });
}
