/// Synthetic ACTIVE Project Models and Fixtures for Dev6
/// Allows Dev6 to immediately develop and test Active Project screens
/// (OWN-SCR-017 to OWN-SCR-033) without depending on live backend APIs or Google Auth.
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
  });
}

class ActiveMilestoneModel {
  final String id;
  final String title;
  final int order;
  final double reportedProgress;
  final double acceptedProgress;
  final String status; // Pending, InProgress, Accepted
  final int targetAmountMinorUnits;
  final List<ActiveTaskModel> tasks;

  const ActiveMilestoneModel({
    required this.id,
    required this.title,
    required this.order,
    required this.reportedProgress,
    required this.acceptedProgress,
    required this.status,
    required this.targetAmountMinorUnits,
    this.tasks = const [],
  });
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
    milestones: [
      ActiveMilestoneModel(
        id: 'ms-01',
        title: 'Foundation & Substructure',
        order: 1,
        reportedProgress: 1.0,
        acceptedProgress: 1.0,
        status: 'Accepted',
        targetAmountMinorUnits: 650000000,
      ),
      ActiveMilestoneModel(
        id: 'ms-02',
        title: 'Ground Floor Superstructure',
        order: 2,
        reportedProgress: 1.0,
        acceptedProgress: 1.0,
        status: 'Accepted',
        targetAmountMinorUnits: 750000000,
      ),
      ActiveMilestoneModel(
        id: 'ms-03',
        title: 'First Floor Superstructure',
        order: 3,
        reportedProgress: 0.75,
        acceptedProgress: 0.40,
        status: 'InProgress',
        targetAmountMinorUnits: 800000000,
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
      ),
      ActiveMilestoneModel(
        id: 'ms-05',
        title: 'Finishes, Fixtures & External',
        order: 5,
        reportedProgress: 0.0,
        acceptedProgress: 0.0,
        status: 'Pending',
        targetAmountMinorUnits: 600000000,
      ),
    ],
  );
}
