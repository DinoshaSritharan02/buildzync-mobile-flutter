import '../../domain/models/project_draft.dart';

/// Abstract contract for Project Draft persistence operations (M2-06, API v2.4).
abstract class IProjectDraftRepository {
  /// Fetches all drafts owned by current user.
  Future<List<ProjectDraft>> getDrafts();

  /// Fetches a specific draft by ID.
  Future<ProjectDraft?> getDraftById(String id);

  /// Saves or updates a project draft.
  Future<ProjectDraft> saveDraft(ProjectDraft draft);

  /// Deletes a project draft.
  Future<void> deleteDraft(String id);
}
