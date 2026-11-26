import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/models/contractor.dart';
import 'i_contractor_repository.dart';

/// Real HTTP implementation of IContractorRepository communicating with Dev1 backend.
class ContractorRepositoryImpl implements IContractorRepository {
  final Dio _dio;

  ContractorRepositoryImpl(this._dio);

  @override
  Future<List<Contractor>> getContractors({
    String? searchQuery,
    String? district,
    String? specialization,
    bool savedOnly = false,
  }) async {
    final queryParams = <String, dynamic>{};
    if (searchQuery != null && searchQuery.isNotEmpty) {
      queryParams['q'] = searchQuery;
    }
    if (district != null && district.isNotEmpty && district != 'All') {
      queryParams['district'] = district;
    }
    if (specialization != null &&
        specialization.isNotEmpty &&
        specialization != 'All') {
      queryParams['specialization'] = specialization;
    }
    if (savedOnly) {
      queryParams['savedOnly'] = true;
    }

    try {
      final response = await _dio.get(
        ApiEndpoints.contractorDirectory,
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data is List) {
        return data
            .map((item) => Contractor.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<Contractor?> getContractorById(String id) async {
    try {
      final response = await _dio.get(ApiEndpoints.contractorProfile(id));
      if (response.data != null && response.data is Map<String, dynamic>) {
        return Contractor.fromJson(response.data as Map<String, dynamic>);
      }
      return null;
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<bool> toggleSaveContractor(String id) async {
    try {
      final response = await _dio.post(ApiEndpoints.ownerSavedContractor(id));
      return response.data?['isSaved'] as bool? ?? true;
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<Set<String>> getSavedContractorIds() async {
    try {
      final response = await _dio.get(ApiEndpoints.ownerSavedContractors);
      if (response.data is List) {
        return (response.data as List).map((e) => e.toString()).toSet();
      }
      return {};
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }
}
