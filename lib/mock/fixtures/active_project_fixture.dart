library;

/// Synthetic ACTIVE Project Models and Fixtures for Dev6
/// Allows Dev6 to immediately develop and test Active Project screens
/// (OWN-SCR-017 to OWN-SCR-033) without depending on live backend APIs or Google Auth.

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

class ActiveProjectModel {
  final String id;
  final String title;
  final String siteLocation;
  final String contractorName;
  final String contractorGrade;
  final String status;
  final int contractAmountMinorUnits; // LKR cents
  final int claimedAmountMinorUnits;
  final int paidAmountMinorUnits;
  final double reportedProgress; // 0.0 - 1.0
  final double acceptedProgress; // 0.0 - 1.0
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
}

class ActiveMilestoneModel {
  final String id;
  final String title;
  final int order;
  final double reportedProgress;
  final double acceptedProgress;
  final String status; // Pending, InProgress, Accepted, Blocked
  final int targetAmountMinorUnits;
  final List<ActiveTaskModel> tasks;
  final DateTime? targetDate;
  final String? phase;
  final String? description;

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
  });

  /// Count of tasks that have flagged issues
  int get flaggedTasksCount =>
      tasks.where((t) => t.status == 'FlaggedIssue').length;

  /// Count of accepted tasks
  int get acceptedTasksCount =>
      tasks.where((t) => t.status == 'Accepted').length;
}

class ActiveTaskModel {
  final String id;
  final String title;
  final double reportedProgress;
  final double acceptedProgress;
  final String status; // NotStarted, InProgress, Accepted, FlaggedIssue
  final String? flaggedIssueReason;

  const ActiveTaskModel({
    required this.id,
    required this.title,
    required this.reportedProgress,
    required this.acceptedProgress,
    required this.status,
    this.flaggedIssueReason,
  });
}

/// Ready-to-use Synthetic Fixture for Dev6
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
        phase: 'PHASE 01',
        description: 'Complete excavation, column footings, tie beams, and plinth slab.',
        tasks: [
          ActiveTaskModel(
            id: 'task-01-01',
            title: 'Site Clearing & Bulk Excavation',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
          ),
          ActiveTaskModel(
            id: 'task-01-02',
            title: 'Reinforced Concrete Footings',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
          ),
          ActiveTaskModel(
            id: 'task-01-03',
            title: 'Damp Proof Course & Plinth Wall',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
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
        phase: 'PHASE 02',
        description: 'Ground floor reinforced columns, lintels, and ground floor ceiling beam work.',
        tasks: [
          ActiveTaskModel(
            id: 'task-02-01',
            title: 'Ground Floor Column Concreting',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
          ),
          ActiveTaskModel(
            id: 'task-02-02',
            title: 'Ground Floor Brick Masonry',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
          ),
          ActiveTaskModel(
            id: 'task-02-03',
            title: 'Electrical & Plumbing Sleeves Rough-in',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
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
        phase: 'PHASE 03',
        description: 'First floor structural slab, perimeter columns, and partition brick walls.',
        tasks: [
          ActiveTaskModel(
            id: 'task-01',
            title: 'First Floor Slab Concreting',
            reportedProgress: 1.0,
            acceptedProgress: 1.0,
            status: 'Accepted',
          ),
          ActiveTaskModel(
            id: 'task-02',
            title: 'Column Reinforcement & Shuttering',
            reportedProgress: 0.60,
            acceptedProgress: 0.40,
            status: 'InProgress',
          ),
          ActiveTaskModel(
            id: 'task-03',
            title: 'Brick Masonry & Conduit Layout',
            reportedProgress: 0.45,
            acceptedProgress: 0.0,
            status: 'FlaggedIssue',
            flaggedIssueReason: 'Discrepancy in conduit alignment near DB panel. Rework requested.',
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
          ),
          ActiveTaskModel(
            id: 'task-04-02',
            title: 'Internal Electrical & Drainage Piping',
            reportedProgress: 0.0,
            acceptedProgress: 0.0,
            status: 'NotStarted',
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
        targetAmountMinorUnits: 600000000,
        targetDate: DateTime(2027, 8, 30),
        phase: 'PHASE 05',
        description: 'Plastering, tile flooring, bathroom fixtures, paint, and boundary wall.',
        tasks: [
          ActiveTaskModel(
            id: 'task-05-01',
            title: 'Internal Wall Plastering',
            reportedProgress: 0.0,
            acceptedProgress: 0.0,
            status: 'NotStarted',
          ),
          ActiveTaskModel(
            id: 'task-05-02',
            title: 'Floor Tiling & Sanitaryware Installation',
            reportedProgress: 0.0,
            acceptedProgress: 0.0,
            status: 'NotStarted',
          ),
        ],
      ),
    ],
  );
}
