import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/models/project_draft.dart';
import 'i_project_draft_repository.dart';

/// Real HTTP Implementation of Project Draft Repository aligned with `/v1/owner/projects` & `If-Match`.
class ProjectDraftRepositoryImpl implements IProjectDraftRepository {
  final Dio _dio;

  ProjectDraftRepositoryImpl(this._dio);

  @override
  Future<List<ProjectDraft>> getDrafts() async {
    try {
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
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<ProjectDraft?> getDraftById(String id) async {
    if (id.isEmpty || id == 'new' || id.startsWith('draft_')) {
      return null;
    }
    try {
      final response = await _dio.get(ApiEndpoints.ownerProject(id));
      if (response.data is Map<String, dynamic>) {
        return _mergeDraftMetadata(
          ProjectDraft.fromJson(response.data as Map<String, dynamic>),
          response,
        );
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<ProjectDraft> saveDraft(ProjectDraft draft) async {
    final payload = {
      'title': draft.title.trim(),
      'district': draft.district.trim(),
      'location': draft.detailedLocation.trim().isNotEmpty
          ? draft.detailedLocation.trim()
          : draft.district.trim(),
      'projectType': draft.buildingType.trim(),
    };

    try {
      Response response;
      final isUnsavedLocal =
          draft.id.isEmpty || draft.id == 'new' || draft.id.startsWith('draft_');
      if (isUnsavedLocal) {
        response = await _dio.post(ApiEndpoints.ownerProjects, data: payload);
      } else {
        try {
          response = await _dio.patch(
            ApiEndpoints.ownerProject(draft.id),
            data: payload,
            options: Options(
              headers: {'If-Match': '"${draft.rowVersion ?? '1'}"'},
            ),
          );
        } on DioException catch (e) {
          if (e.response?.statusCode == 404) {
            response = await _dio.post(ApiEndpoints.ownerProjects, data: payload);
          } else {
            rethrow;
          }
        }
      }

      if (response.data is Map<String, dynamic>) {
        final serverDraft = ProjectDraft.fromJson(response.data as Map<String, dynamic>);
        return _mergeDraftMetadata(
          serverDraft.copyWith(
            estimatedAreaSqFt: draft.estimatedAreaSqFt,
            finishTier: draft.finishTier,
            scopeDescription: draft.scopeDescription,
            budgetMinorUnits: draft.budgetMinorUnits,
            targetBudgetDisclosed: draft.targetBudgetDisclosed,
            durationMonths: draft.durationMonths,
            coverPhotoAsset: draft.coverPhotoAsset,
            attachments: draft.attachments,
          ),
          response,
        );
      }
      return draft;
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  ProjectDraft _mergeDraftMetadata(ProjectDraft draft, Response response) {
    final etag = response.headers.value('etag');
    if (etag != null && etag.isNotEmpty) {
      final cleanVersion = etag.replaceAll('"', '').trim();
      if (cleanVersion.isNotEmpty) {
        return draft.copyWith(rowVersion: cleanVersion);
      }
    }
    return draft;
  }

  @override
  Future<void> deleteDraft(String id) async {
    try {
      await _dio.delete(ApiEndpoints.ownerProject(id));
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }
}
