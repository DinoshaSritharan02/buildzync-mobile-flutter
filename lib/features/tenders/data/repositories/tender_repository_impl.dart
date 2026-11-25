import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../domain/models/project_tender.dart';
import 'i_tender_repository.dart';

/// Real HTTP implementation of ITenderRepository communicating with Dev1 backend.
class TenderRepositoryImpl implements ITenderRepository {
  final Dio _dio;

  TenderRepositoryImpl(this._dio);

  @override
  Future<ProjectTender> createTender(ProjectTender tender) async {
    final response = await _dio.post(
      ApiEndpoints.ownerProjectTenders(tender.projectId),
      data: tender.toJson(),
    );
    return ProjectTender.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<ProjectTender?> getTenderByProjectId(String projectId) async {
    final response = await _dio.get(ApiEndpoints.ownerProjectTenders(projectId));
    if (response.data != null && response.data is Map<String, dynamic>) {
      return ProjectTender.fromJson(response.data as Map<String, dynamic>);
    }
    return null;
  }

  @override
  Future<List<ProjectTender>> getTenders() async {
    // API endpoint for listing all owner tenders
    final response = await _dio.get('${ApiEndpoints.apiVersion}/owner/tenders');
    if (response.data is List) {
      return (response.data as List)
          .map((item) => ProjectTender.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  @override
  Future<ProjectTender> issueAddendum({
    required String tenderId,
    required String notes,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.ownerTenderAddenda(tenderId),
      data: {'notes': notes},
    );
    return ProjectTender.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<ProjectTender> cancelInvitation({
    required String tenderId,
    required String invitationId,
    required String reason,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.ownerInvitationCancel(tenderId, invitationId),
      data: {'reason': reason},
    );
    return ProjectTender.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<ProjectTender> cancelTender({
    required String tenderId,
    required String reason,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.ownerTenderCancel(tenderId),
      data: {'reason': reason},
    );
    return ProjectTender.fromJson(response.data as Map<String, dynamic>);
  }
}
