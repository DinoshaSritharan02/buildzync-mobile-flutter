import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/models/project_draft.dart';
import 'i_project_draft_repository.dart';

/// Real HTTP Implementation of Project Draft Repository aligned with `/v1/owner/projects` & `If-Match`.
class ProjectDraftRepositoryImpl implements IProjectDraftRepository {
  final Dio _dio;
  final Map<String, ProjectDraft> _clientDetailsById = {};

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
            .map((item) => _restoreClientDetails(
                ProjectDraft.fromJson(item as Map<String, dynamic>)))
            .toList();
      }
      if (data is List) {
        return data
            .map((item) => _restoreClientDetails(
                ProjectDraft.fromJson(item as Map<String, dynamic>)))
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
        final attachmentsResponse = await _dio.get(
          ApiEndpoints.ownerProjectAttachments(id),
        );
        final rawItems = (attachmentsResponse.data as Map<String, dynamic>)['items']
            as List<dynamic>? ?? const [];
        String? coverPhotoUrl;
        for (final raw in rawItems) {
          final item = raw as Map<String, dynamic>;
          if (item['category'] == 'CoverPhoto' && item['fileAssetId'] is String) {
            final grant = await _dio.get<Map<String, dynamic>>(
              '/v1/files/${item['fileAssetId']}/download-url',
            );
            coverPhotoUrl = Uri.parse(_dio.options.baseUrl)
                .resolve(grant.data!['downloadUrl'] as String)
                .toString();
            break;
          }
        }
        final attachments = rawItems.where((raw) {
          final item = raw as Map<String, dynamic>;
          final category = item['category']?.toString();
          final fileName = item['fileName']?.toString();
          return category != 'CoverPhoto' &&
              category != 'ScopeDescription' &&
              fileName != 'tender-description.txt';
        }).map((raw) {
          final item = raw as Map<String, dynamic>;
          final name = item['fileName'] as String;
          return ProjectAttachment(
            id: item['id'] as String,
            fileAssetId: item['fileAssetId'] as String?,
            name: name,
            fileType: name.split('.').last.toUpperCase(),
            sizeBytes: (item['fileSizeBytes'] as num).toInt(),
            uploadedAt: DateTime.parse(item['createdAt'] as String),
          );
        }).toList();
        return _restoreClientDetails(_mergeDraftMetadata(
          ProjectDraft.fromJson(response.data as Map<String, dynamic>)
              .copyWith(
                attachments: attachments,
                coverPhotoAsset: coverPhotoUrl,
              ),
          response,
        ));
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
      'projectType': _serverProjectType(draft.buildingType),
      'budgetMinorUnits': draft.budgetMinorUnits.toString(),
      'requestedHandoverMonths': draft.durationMonths,
      'scopeDescription': draft.scopeDescription.trim(),
      'estimatedAreaSqFt': draft.estimatedAreaSqFt,
      'finishTier': draft.finishTier,
      // Only server-issued asset IDs belong in the API payload. Local paths
      // and UI attachment IDs are not valid backend file references.
      'attachments': draft.attachments
          .map((attachment) => attachment.fileAssetId)
          .whereType<String>()
          .where((fileAssetId) => fileAssetId.isNotEmpty)
          .toList(),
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
        final saved = _mergeDraftMetadata(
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
        _clientDetailsById[saved.id] = saved;
        return saved;
      }
      return draft;
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  ProjectDraft _restoreClientDetails(ProjectDraft serverDraft) {
    final cached = _clientDetailsById[serverDraft.id];
    if (cached == null) return serverDraft;
    return serverDraft.copyWith(
      estimatedAreaSqFt: cached.estimatedAreaSqFt,
      finishTier: cached.finishTier,
      scopeDescription: cached.scopeDescription,
      budgetMinorUnits: cached.budgetMinorUnits,
      targetBudgetDisclosed: cached.targetBudgetDisclosed,
      durationMonths: cached.durationMonths,
      coverPhotoAsset: serverDraft.coverPhotoAsset ?? cached.coverPhotoAsset,
      attachments: serverDraft.attachments.isEmpty
          ? cached.attachments
          : serverDraft.attachments,
    );
  }

  // The intake UI uses descriptive building labels; the owner-project API
  // stores one of five broad project types.
  String _serverProjectType(String buildingType) {
    final value = buildingType.trim();
    if (value == 'Residential' || value == 'Commercial' ||
        value == 'Industrial' || value == 'Villa' || value == 'Renovation') {
      return value;
    }
    if (value.startsWith('Renovation')) return 'Renovation';
    if (value.startsWith('Commercial')) return 'Commercial';
    if (value.contains('Villa')) return 'Villa';
    return 'Residential';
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
      _clientDetailsById.remove(id);
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }
}
