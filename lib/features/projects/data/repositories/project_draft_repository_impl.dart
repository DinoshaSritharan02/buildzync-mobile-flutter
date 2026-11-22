import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../domain/models/project_draft.dart';
import 'i_project_draft_repository.dart';

/// Real HTTP Implementation of Project Draft Repository (Dev1 Backend Seam).
class ProjectDraftRepositoryImpl implements IProjectDraftRepository {
  final Dio _dio;

  ProjectDraftRepositoryImpl(this._dio);

  @override
  Future<List<ProjectDraft>> getDrafts() async {
    final response = await _dio.get(
      ApiEndpoints.ownerProjects,
      queryParameters: {'status': 'DRAFT'},
    );
    final data = response.data;
    if (data is Map<String, dynamic> && data['items'] is List) {
      return (data['items'] as List)
          .map((item) => ProjectDraft.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    if (data is List) {
      return data
          .map((item) => ProjectDraft.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<ProjectDraft?> getDraftById(String id) async {
    final response = await _dio.get(ApiEndpoints.ownerProject(id));
    if (response.data is Map<String, dynamic>) {
      return ProjectDraft.fromJson(response.data as Map<String, dynamic>);
    }
    return null;
  }

  @override
  Future<ProjectDraft> saveDraft(ProjectDraft draft) async {
    Response response;
    // If draft already exists on server, use PATCH/PUT, otherwise POST
    try {
      response = await _dio.patch(
        ApiEndpoints.ownerProject(draft.id),
        data: draft.toJson(),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        response = await _dio.post(
          ApiEndpoints.ownerProjects,
          data: draft.toJson(),
        );
      } else {
        rethrow;
      }
    }

    if (response.data is Map<String, dynamic>) {
      return ProjectDraft.fromJson(response.data as Map<String, dynamic>);
    }
    return draft;
  }

  @override
  Future<void> deleteDraft(String id) async {
    await _dio.delete(ApiEndpoints.ownerProject(id));
  }
}
