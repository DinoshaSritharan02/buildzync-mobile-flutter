import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/mock/fixtures/active_project_fixture.dart';

void main() {
  group('ActiveProjectFixture (Dev6 Data Seam) Tests', () {
    final project = ActiveProjectFixture.colomboVilla;

    test('verifies project status is ACTIVE and canonical ID exists', () {
      expect(project.id, 'proj-colombo-residence-01');
      expect(project.status, 'ACTIVE');
      expect(project.contractorGrade, 'CIDA C1');
    });

    test('verifies financial integer minor units (LKR cents)', () {
      // LKR 34,500,000.00
      expect(project.contractAmountMinorUnits, 3450000000);
      expect(project.claimedAmountMinorUnits, 1200000000);
      expect(project.paidAmountMinorUnits, 1200000000);
    });

    test('verifies progress separation between reported and accepted', () {
      expect(project.reportedProgress, 0.42);
      expect(project.acceptedProgress, 0.35);
      expect(project.reportedProgress >= project.acceptedProgress, isTrue);
    });

    test('verifies milestone and task defect hierarchy exists for Dev6 tests', () {
      expect(project.milestones.length, 5);

      final milestone3 = project.milestones[2];
      expect(milestone3.title, 'First Floor Superstructure');
      expect(milestone3.tasks.length, 4);
      expect(milestone3.publishedTasksCount, 3);

      final flaggedTask = milestone3.tasks.firstWhere((t) => t.status == 'FlaggedIssue');
      expect(flaggedTask.title, 'Brick Masonry & Conduit Layout');
      expect(flaggedTask.flaggedIssueReason, isNotNull);
    });
  });
}
