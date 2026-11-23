
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../models/published_evidence_revision.dart';
import '../models/published_revision_notification.dart';
import '../models/rectification_history_entry.dart';

/// Contract for Owner Active Project workspace data and inspection operations.
abstract class IWorkspaceRepository {
  Future<ActiveProjectModel> getActiveProject(String projectId);

  Future<List<ActiveMilestoneModel>> getMilestones(String projectId);

  Future<ActiveTaskModel> getTaskDetail(String projectId, String taskId);

  Future<List<ActiveProjectNotice>> getProjectNotices(String projectId);

  /// Owner can inspect published milestone tasks only.
  Future<ActiveMilestoneModel> getMilestoneDetail(
    String projectId,
    String milestoneId,
  );

  /// Version guarded Owner acceptance of a published task.
  Future<ActiveTaskModel> acceptTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  });

  /// Version guarded task-linked issue flagging.
  Future<ActiveTaskModel> flagTaskIssue({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required String issueNote,
    required String issueTitle,
  });

  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  });

  Future<ActiveMilestoneModel> rejectMilestoneQuality({
    required String projectId,
    required String milestoneId,
    required String reason,
  });

  /// M5-10: Retrieve task-linked rectification history timeline entries.
  Future<List<RectificationHistoryEntry>> getTaskRectificationHistory({
    required String projectId,
    required String milestoneId,
    required String taskId,
  });

  /// M5-10: Retrieve published evidence revision snapshots for photo comparison.
  Future<List<PublishedEvidenceRevision>> getTaskEvidenceRevisions({
    required String projectId,
    required String milestoneId,
    required String taskId,
  });

  /// M5-10: Retrieve published revision notifications for a project.
  Future<List<PublishedRevisionNotification>> getRevisionNotifications(
    String projectId,
  );

  /// M5-10: Mark a published revision notification as read.
  Future<PublishedRevisionNotification> markNotificationAsRead({
    required String projectId,
    required String notificationId,
  });

  /// M5-10: Reinspect a newly published task evidence revision.
  /// If accept == true, marks task accepted and closes defect.
  /// If accept == false, flags a further issue with mandatory note.
  Future<ActiveTaskModel> reinspectTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required bool accept,
    String? furtherIssueNote,
  });

  /// M5-10 Test / Simulation Helper:
  /// Simulate PM publishing a new evidence revision.
  Future<void> simulatePmRepublishRevision({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required List<String> newPhotoUrls,
    required String rectificationSummary,
  });

  /// M5-10 Test / Simulation Helper:
  /// Simulate PM returning correction to supervisor for rework.
  Future<void> simulatePmReturnedCorrection({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required String returnReason,
  });
}
