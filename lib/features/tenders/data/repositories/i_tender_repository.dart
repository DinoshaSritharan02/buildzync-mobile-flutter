import '../../domain/models/project_tender.dart';

/// Contract interface for Project Tender and Invitation tracking operations.
abstract class ITenderRepository {
  Future<ProjectTender> createTender(ProjectTender tender);

  Future<ProjectTender?> getTenderByProjectId(String projectId);

  Future<List<ProjectTender>> getTenders();

  Future<ProjectTender> issueAddendum({
    required String tenderId,
    required String notes,
  });

  Future<ProjectTender> cancelInvitation({
    required String tenderId,
    required String invitationId,
    required String reason,
  });

  Future<ProjectTender> cancelTender({
    required String tenderId,
    required String reason,
  });
}
