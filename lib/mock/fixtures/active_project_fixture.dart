library;

/// Active Project Synthetic Models and Fixtures for Dev6.
/// Pure Dart fixture models supporting M0-14, M4-07 and M5-09.
/// These are synthetic test/demo data, not authoritative project records.


class ActiveProjectModel {
  final String id;
  final String title;
  final String siteLocation;
  final String contractorName;
  final String contractorGrade;
  final String status; // DRAFT, PLANNING, ACTIVE, SUSPENDED, COMPLETED, HANDOVER
  final int contractAmountMinorUnits;
  final int claimedAmountMinorUnits;
  final int paidAmountMinorUnits;
  final double reportedProgress;
  final double acceptedProgress;
  final DateTime startDate;
  final DateTime targetCompletionDate;
  final List<ActiveMilestoneModel> milestones;
  final List<ActiveProjectNotice> notices;

  const ActiveProjectModel({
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
    required this.milestones,
    this.notices = const [],
  });

  /// Helper returning the currently active/in-progress milestone if one exists.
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

  /// Remaining financial balance in LKR minor units (cents).
  int get remainingBalanceMinorUnits =>
      (contractAmountMinorUnits - paidAmountMinorUnits).clamp(0, contractAmountMinorUnits);
  ActiveProjectModel copyWith({
    String? id,
    String? title,
    String? siteLocation,
    String? contractorName,
    String? contractorGrade,
    String? status,
    int? contractAmountMinorUnits,
    int? claimedAmountMinorUnits,
    int? paidAmountMinorUnits,
    double? reportedProgress,
    double? acceptedProgress,
    DateTime? startDate,
    DateTime? targetCompletionDate,
    List<ActiveMilestoneModel>? milestones,
    List<ActiveProjectNotice>? notices,
  }) {
    return ActiveProjectModel(
      id: id ?? this.id,
      title: title ?? this.title,
      siteLocation: siteLocation ?? this.siteLocation,
      contractorName: contractorName ?? this.contractorName,
      contractorGrade: contractorGrade ?? this.contractorGrade,
      status: status ?? this.status,
      contractAmountMinorUnits: contractAmountMinorUnits ?? this.contractAmountMinorUnits,
      claimedAmountMinorUnits: claimedAmountMinorUnits ?? this.claimedAmountMinorUnits,
      paidAmountMinorUnits: paidAmountMinorUnits ?? this.paidAmountMinorUnits,
      reportedProgress: reportedProgress ?? this.reportedProgress,
      acceptedProgress: acceptedProgress ?? this.acceptedProgress,
      startDate: startDate ?? this.startDate,
      targetCompletionDate: targetCompletionDate ?? this.targetCompletionDate,
      milestones: milestones ?? this.milestones,
      notices: notices ?? this.notices,
    );
  }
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

  const ActiveMilestoneModel({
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

  /// Count of tasks that have flagged issues
  int get flaggedTasksCount =>
      tasks.where((t) => t.status == 'FlaggedIssue' || t.ownerIssueStatus == 'Open').length;

  /// Count of accepted tasks
  int get acceptedTasksCount =>
      tasks.where((t) => t.status == 'Accepted' || t.ownerAccepted).length;

  /// Count of published tasks visible to Owner
  int get publishedTasksCount =>
      tasks.where((t) => t.publishedToOwner).length;

  /// Count of tasks completed and published awaiting owner review (excluding open flagged issues)
  int get pendingOwnerReviewCount =>
      tasks.where((t) => t.publishedToOwner && t.isCompletedOnSite && !t.ownerAccepted && t.ownerIssueStatus != 'Open').length;

  /// Total count of site verification photos across tasks and milestone gallery
  int get totalPhotosCount =>
      tasks.fold<int>(0, (sum, t) => sum + (t.publishedToOwner ? t.verificationPhotos.length : 0)) +
      photoUrls.length;

  /// Milestone Quality Sign-Off Eligibility Gate:
  /// Enabled ONLY when milestone has applicable tasks, ALL published tasks are completed,
  /// Owner-accepted, and there are NO unresolved flagged issues.
  bool get isEligibleForQualitySignOff {
    final published = tasks.where((t) => t.publishedToOwner).toList();
    if (published.isEmpty) return false;
    return published.every((t) => t.isCompletedOnSite && t.ownerAccepted && t.ownerIssueStatus != 'Open');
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
    DateTime? targetDate,
    String? phase,
    String? description,
    List<String>? photoUrls,
    DateTime? reportedDate,
    DateTime? acceptedDate,
    AiPhotoCheckModel? aiCheck,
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
      targetDate: targetDate ?? this.targetDate,
      phase: phase ?? this.phase,
      description: description ?? this.description,
      photoUrls: photoUrls ?? this.photoUrls,
      reportedDate: reportedDate ?? this.reportedDate,
      acceptedDate: acceptedDate ?? this.acceptedDate,
      aiCheck: aiCheck ?? this.aiCheck,
    );
  }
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
  final bool publishedToOwner; // Security guard: only published tasks are visible to Owner
  final bool ownerAccepted;
  final DateTime? ownerAcceptedAt;
  final String? ownerIssueNote;
  final String? ownerIssueStatus; // Open, Resolved, null
  final DateTime? completedAt;
  final String? completionNote;
  final List<String> verificationPhotos;
  final int version; // For optimistic concurrency / stale version guards
  final String? parentTaskId; // For rectification sub-tasks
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
    this.version = 1,
    this.parentTaskId,
    this.isEligibleForDecision = true,
  });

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
      version: version ?? this.version,
      parentTaskId: parentTaskId ?? this.parentTaskId,
      isEligibleForDecision: isEligibleForDecision ?? this.isEligibleForDecision,
    );
  }
}

/// Advisory AI Visual Milestone Pre-Check Model (M5-12 / M5-09)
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

/// Notice model for Project Alerts and Activity Feed
class ActiveProjectNotice {
  final String id;
  final String title;
  final String message;
  final String category; // 'Quality', 'Milestone', 'Finance', 'General'
  final DateTime timestamp;
  final String severity; // 'info', 'warning', 'success', 'error'

  const ActiveProjectNotice({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.timestamp,
    this.severity = 'info',
  });
}

/// Ready-to-use Synthetic Fixtures for Dev6
abstract final class ActiveProjectFixture {
  static final ActiveProjectModel colomboVilla = ActiveProjectModel(
    id: 'proj-colombo-residence-01',
    title: 'Modern 3-Story Luxury Residence',
    siteLocation: 'Havelock Road, Colombo 05',
    contractorName: 'PrimeBuild Construction Ltd',
    contractorGrade: 'CIDA C1',
    status: 'ACTIVE',
    contractAmountMinorUnits: 3450000000, // LKR 34,500,000.00
    claimedAmountMinorUnits: 1200000000,  // LKR 12,000,000.00
    paidAmountMinorUnits: 1200000000,     // LKR 12,000,000.00
    reportedProgress: 0.42,
    acceptedProgress: 0.35,
    startDate: DateTime(2026, 6, 1),
    targetCompletionDate: DateTime(2027, 8, 30),
    notices: [
      ActiveProjectNotice(
        id: 'not-01',
        title: 'Quality Rework Notice: Milestone 3',
        message: 'Site Supervisor flagged conduit alignment near DB panel on Task 03. Contractor rework in progress.',
        category: 'Quality',
        timestamp: DateTime(2026, 11, 20, 10, 30),
        severity: 'warning',
      ),
      ActiveProjectNotice(
        id: 'not-02',
        title: 'Upcoming Milestone Target Date',
        message: 'First Floor Superstructure planned completion target: 30 Nov 2026.',
        category: 'Milestone',
        timestamp: DateTime(2026, 11, 19, 14, 0),
        severity: 'info',
      ),
      ActiveProjectNotice(
        id: 'not-03',
        title: 'Payment Acknowledged & Reconciled',
        message: 'Milestone 2 payment of LKR 7,500,000.00 has been verified by contractor and official receipt issued.',
        category: 'Finance',
        timestamp: DateTime(2026, 11, 12, 16, 45),
        severity: 'success',
      ),
    ],
    milestones: [
      ActiveMilestoneModel(
        id: 'ms-01',
        title: 'Foundation & Substructure',
        order: 1,
        reportedProgress: 1.0,
        acceptedProgress: 1.0,
        status: 'Accepted',
        targetAmountMinorUnits: 650000000,
        targetDate: DateTime(2026, 7, 31),
        reportedDate: DateTime(2026, 7, 28),
        acceptedDate: DateTime(2026, 7, 31),
        phase: 'PHASE 01',
        description: 'Complete excavation, column footings, tie beams, and plinth slab.',
        photoUrls: [
          'assets/images/site_photo_1.jpg',
          'assets/images/site_photo_2.jpg',
        ],
        tasks: [
          ActiveTaskModel(
            id: 'task-01-01',
            title: 'Site Clearing & Bulk Excavation',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
            isCompletedOnSite: true,
            publishedToOwner: true,
            ownerAccepted: true,
            ownerAcceptedAt: DateTime(2026, 7, 15),
            verificationPhotos: ['assets/images/site_photo_1.jpg'],
            completionNote: 'Excavation to hard stratum completed with setting out verified by municipal surveyor.',
          ),
          ActiveTaskModel(
            id: 'task-01-02',
            title: 'Reinforced Concrete Footings',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
            isCompletedOnSite: true,
            publishedToOwner: true,
            ownerAccepted: true,
            ownerAcceptedAt: DateTime(2026, 7, 25),
            verificationPhotos: ['assets/images/site_photo_2.jpg'],
            completionNote: 'Footing pads poured with C25 mix. Cube test reports verified.',
          ),
          ActiveTaskModel(
            id: 'task-01-03',
            title: 'Damp Proof Course & Plinth Wall',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
            isCompletedOnSite: true,
            publishedToOwner: true,
            ownerAccepted: true,
            ownerAcceptedAt: DateTime(2026, 7, 31),
            verificationPhotos: ['assets/images/site_photo_1.jpg'],
            completionNote: 'DPC membrane laid continuous across all plinth walls without puncture.',
          ),
        ],
      ),
      ActiveMilestoneModel(
        id: 'ms-02',
        title: 'Ground Floor Superstructure',
        order: 2,
        reportedProgress: 1.0,
        acceptedProgress: 1.0,
        status: 'Accepted',
        targetAmountMinorUnits: 750000000,
        targetDate: DateTime(2026, 9, 30),
        reportedDate: DateTime(2026, 9, 26),
        acceptedDate: DateTime(2026, 9, 30),
        phase: 'PHASE 02',
        description: 'Ground floor reinforced columns, lintels, and ground floor ceiling beam work.',
        photoUrls: [
          'assets/images/site_photo_3.jpg',
          'assets/images/site_photo_4.jpg',
        ],
        tasks: [
          ActiveTaskModel(
            id: 'task-02-01',
            title: 'Ground Floor Column Concreting',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
            isCompletedOnSite: true,
            publishedToOwner: true,
            ownerAccepted: true,
            ownerAcceptedAt: DateTime(2026, 9, 20),
            verificationPhotos: ['assets/images/site_photo_3.jpg'],
            completionNote: 'Vertical columns cast using metal formwork with honeycombing-free finish.',
          ),
          ActiveTaskModel(
            id: 'task-02-02',
            title: 'Ground Floor Brick Masonry',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
            isCompletedOnSite: true,
            publishedToOwner: true,
            ownerAccepted: true,
            ownerAcceptedAt: DateTime(2026, 9, 28),
            verificationPhotos: ['assets/images/site_photo_4.jpg'],
            completionNote: 'Perimeter and interior partition walls built to lintel height.',
          ),
          ActiveTaskModel(
            id: 'task-02-03',
            title: 'Electrical & Plumbing Sleeves Rough-in',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
            isCompletedOnSite: true,
            publishedToOwner: true,
            ownerAccepted: true,
            ownerAcceptedAt: DateTime(2026, 9, 30),
            verificationPhotos: ['assets/images/site_photo_3.jpg'],
            completionNote: 'MEP wall box and conduit chasing aligned per architectural schedule.',
          ),
        ],
      ),
      ActiveMilestoneModel(
        id: 'ms-03',
        title: 'First Floor Superstructure',
        order: 3,
        reportedProgress: 0.75,
        acceptedProgress: 0.40,
        status: 'InProgress',
        targetAmountMinorUnits: 800000000,
        targetDate: DateTime(2026, 11, 30),
        reportedDate: DateTime(2026, 11, 18),
        phase: 'PHASE 03',
        description: 'First floor structural slab, perimeter columns, and partition brick walls.',
        photoUrls: [
          'assets/images/site_photo_1.jpg',
          'assets/images/site_photo_2.jpg',
          'assets/images/site_photo_3.jpg',
          'assets/images/site_photo_4.jpg',
        ],
        aiCheck: AiPhotoCheckModel(
          readinessScore: 88,
          summary: 'Visual evidence correlates with structural slab and column reinforcement. Eastern grid tie spacing requires field review.',
          checkItems: [
            AiInspectionItem(
              category: 'Rebar Spacing & Cover',
              observation: 'Slab reinforcement spacing matches 150mm c/c on Grid A-C. Column tie spacing verified.',
              passed: true,
            ),
            AiInspectionItem(
              category: 'Formwork & Shuttering',
              observation: 'Prop spacing and timber bracing verified intact with zero visible deflection.',
              passed: true,
            ),
            AiInspectionItem(
              category: 'Conduit & Sleeves Layout',
              observation: 'Distribution board rough-in sleeve detected near partition junction.',
              passed: false,
            ),
            AiInspectionItem(
              category: 'Site Safety & Clearances',
              observation: 'Perimeter edge protection railings and warning barriers detected in place.',
              passed: true,
            ),
          ],
        ),
        tasks: [
          ActiveTaskModel(
            id: 'task-01',
            title: 'First Floor Slab Concreting',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
            assigneeName: 'K. Perera (Site Eng)',
            isCompletedOnSite: true,
            publishedToOwner: true,
            ownerAccepted: true,
            ownerAcceptedAt: DateTime(2026, 11, 15),
            verificationPhotos: [
              'assets/images/site_photo_1.jpg',
              'assets/images/site_photo_2.jpg',
            ],
            completionNote: 'C30 concrete poured and cured for 14 days. 7-day cube test strength exceeded 22.4 N/mm².',
          ),
          ActiveTaskModel(
            id: 'task-02',
            title: 'Column Reinforcement & Shuttering',
            reportedProgress: 1.0,
            acceptedProgress: 0.0,
            status: 'InProgress',
            assigneeName: 'M. Fernando (Supervisor)',
            isCompletedOnSite: true,
            publishedToOwner: true,
            ownerAccepted: false,
            verificationPhotos: [
              'assets/images/site_photo_3.jpg',
              'assets/images/site_photo_4.jpg',
            ],
            completionNote: 'Rebar cages positioned and vertical alignment checked with laser plumb. Ready for Owner photo verification.',
          ),
          ActiveTaskModel(
            id: 'task-03',
            title: 'Brick Masonry & Conduit Layout',
            reportedProgress: 0.45,
            acceptedProgress: 0.0,
            status: 'FlaggedIssue',
            assigneeName: 'S. Bandara (Masonry Lead)',
            isCompletedOnSite: true,
            publishedToOwner: true,
            ownerAccepted: false,
            flaggedIssueReason: 'Discrepancy in conduit alignment near DB panel. Rework requested.',
            ownerIssueNote: 'Discrepancy in conduit alignment near DB panel. Rework requested.',
            ownerIssueStatus: 'Open',
            verificationPhotos: ['assets/images/site_photo_2.jpg'],
            completionNote: 'Partition masonry laid up to lintel level with conduits placed.',
          ),
          // UNPUBLISHED SUPERVISOR DRAFT TASK (Security guard test seam):
          ActiveTaskModel(
            id: 'task-04-unpublished-draft',
            title: 'Plumbing Waste Line Sleeves',
            reportedProgress: 1.0,
            acceptedProgress: 0.0,
            status: 'InProgress',
            assigneeName: 'M. Fernando (Supervisor)',
            isCompletedOnSite: true,
            publishedToOwner: false, // Internal draft awaiting PM review!
            verificationPhotos: ['assets/images/site_survey.jpg'],
            completionNote: 'Internal draft: Sleeves cast in slab. Awaiting PM sign-off before publishing to client.',
          ),
        ],
      ),
      ActiveMilestoneModel(
        id: 'ms-04',
        title: 'Roofing & MEP Rough-in',
        order: 4,
        reportedProgress: 0.0,
        acceptedProgress: 0.0,
        status: 'Pending',
        targetAmountMinorUnits: 650000000,
        targetDate: DateTime(2027, 2, 28),
        phase: 'PHASE 04',
        description: 'Structural steel roof trusses, rainwater gutters, and MEP wall chasing.',
        tasks: [
          ActiveTaskModel(
            id: 'task-04-01',
            title: 'Steel Roof Truss Installation',
            reportedProgress: 0.0,
            acceptedProgress: 0.0,
            status: 'NotStarted',
            isCompletedOnSite: false,
            publishedToOwner: true,
          ),
          ActiveTaskModel(
            id: 'task-04-02',
            title: 'Roof Covering & Waterproofing',
            reportedProgress: 0.0,
            acceptedProgress: 0.0,
            status: 'NotStarted',
            isCompletedOnSite: false,
            publishedToOwner: true,
          ),
          ActiveTaskModel(
            id: 'task-04-03',
            title: 'Internal Electrical & Drainage Piping',
            reportedProgress: 0.0,
            acceptedProgress: 0.0,
            status: 'NotStarted',
            isCompletedOnSite: false,
            publishedToOwner: true,
          ),
        ],
      ),
      ActiveMilestoneModel(
        id: 'ms-05',
        title: 'Finishes, Fixtures & External',
        order: 5,
        reportedProgress: 0.0,
        acceptedProgress: 0.0,
        status: 'Pending',
        targetAmountMinorUnits: 650000000,
        targetDate: DateTime(2027, 4, 30),
        phase: 'PHASE 05',
        description: 'Internal plastering, floor finishes, joinery installation, external painting and final handover inspection.',
        tasks: [
          ActiveTaskModel(
            id: 'task-05-01',
            title: 'Internal Wall Plastering & Ceiling Skim Coat',
            reportedProgress: 0.0,
            acceptedProgress: 0.0,
            status: 'NotStarted',
            isCompletedOnSite: false,
            publishedToOwner: true,
          ),
          ActiveTaskModel(
            id: 'task-05-02',
            title: 'Porcelain Tile Flooring & Bath Ware Fitting',
            reportedProgress: 0.0,
            acceptedProgress: 0.0,
            status: 'NotStarted',
            isCompletedOnSite: false,
            publishedToOwner: true,
          ),
        ],
      ),
    ],
  );

  /// Milestone with all published tasks accepted (Eligible for milestone quality sign-off)
  static ActiveMilestoneModel eligibleMilestoneForSignOff = ActiveMilestoneModel(
    id: 'ms-signoff-ready',
    title: 'Finishing & Joinery First Fix',
    order: 5,
    reportedProgress: 1.0,
    acceptedProgress: 0.8,
    status: 'Reported',
    targetAmountMinorUnits: 600000000,
    targetDate: DateTime(2026, 11, 25),
    reportedDate: DateTime(2026, 11, 20),
    phase: 'PHASE 05',
    description: 'All internal joinery, door frames, and plastering completed and verified.',
    photoUrls: ['assets/images/site_photo_1.jpg', 'assets/images/site_photo_3.jpg'],
    tasks: [
      ActiveTaskModel(
        id: 'task-signoff-01',
        title: 'Hardwood Door Frames Installation',
        reportedProgress: 1.0,
        acceptedProgress: 1.0,
        status: 'Accepted',
        isCompletedOnSite: true,
        publishedToOwner: true,
        ownerAccepted: true,
        ownerAcceptedAt: DateTime(2026, 11, 21),
        verificationPhotos: ['assets/images/site_photo_1.jpg'],
        completionNote: 'Teak wood frames anchored with zinc-plated holdfasts.',
      ),
      ActiveTaskModel(
        id: 'task-signoff-02',
        title: 'Internal Wall Plastering',
        reportedProgress: 1.0,
        acceptedProgress: 1.0,
        status: 'Accepted',
        isCompletedOnSite: true,
        publishedToOwner: true,
        ownerAccepted: true,
        ownerAcceptedAt: DateTime(2026, 11, 21),
        verificationPhotos: ['assets/images/site_photo_3.jpg'],
        completionNote: 'Smooth lime plaster finish completed with zero surface cracks.',
      ),
    ],
  );
}
