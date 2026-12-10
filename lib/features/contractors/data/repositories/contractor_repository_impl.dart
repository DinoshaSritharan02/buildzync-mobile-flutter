import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../domain/models/contractor.dart';
import 'i_contractor_repository.dart';

/// Real HTTP implementation of IContractorRepository communicating with `/v1/public/contractors`
/// and `/v1/owner/saved-contractors`.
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
    if (district != null && district.isNotEmpty && district != 'All') {
      queryParams['district'] = district;
    }
    if (specialization != null &&
        specialization.isNotEmpty &&
        specialization != 'All') {
      queryParams['category'] = specialization;
    }

    try {
      final response = await _dio.get(
        ApiEndpoints.contractorDirectory,
        queryParameters: queryParams,
      );

      final rawItems = _extractList(response.data);
      final savedIds = savedOnly ? await getSavedContractorIds() : <String>{};
      var items = rawItems
          .map((item) => _mapContractorCard(item as Map<String, dynamic>, savedIds))
          .toList();

      if (savedOnly) {
        items = items.where((c) => c.isSaved).toList();
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        items = items
            .where((c) =>
                c.companyName.toLowerCase().contains(q) ||
                c.district.toLowerCase().contains(q) ||
                c.cidaGrade.toLowerCase().contains(q))
            .toList();
      }
      return items;
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<Contractor?> getContractorById(String id) async {
    try {
      final response = await _dio.get(ApiEndpoints.contractorProfile(id));
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data['contractor'] is Map<String, dynamic>) {
          final contractor = _mapContractorCard(
            data['contractor'] as Map<String, dynamic>,
            const {},
          );
          final portfolio = (data['portfolio'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(_mapPortfolioItem)
              .toList();
          return contractor.copyWith(portfolio: portfolio);
        }
        return _mapContractorCard(data, const {});
      }
      return null;
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<bool> toggleSaveContractor(String id) async {
    try {
      final saved = await getSavedContractorIds();
      if (saved.contains(id)) {
        await _dio.delete(ApiEndpoints.ownerSavedContractor(id));
        return false;
      }
      await _dio.post(
        ApiEndpoints.ownerSavedContractors,
        data: {'organisationId': id},
      );
      return true;
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  @override
  Future<Set<String>> getSavedContractorIds() async {
    try {
      final response = await _dio.get(ApiEndpoints.ownerSavedContractors);
      final rawItems = _extractList(response.data);
      return rawItems
          .map((e) => e is Map<String, dynamic> ? (e['orgId'] ?? e['organisationId'] ?? '').toString() : e.toString())
          .where((id) => id.isNotEmpty)
          .toSet();
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        return {};
      }
      throw unwrapBuildZyncError(e);
    }
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is Map<String, dynamic> && data['items'] is List) {
      return data['items'] as List;
    }
    if (data is List) {
      return data;
    }
    return const [];
  }

  Contractor _mapContractorCard(Map<String, dynamic> json, Set<String> savedIds) {
    final id = (json['organisationId'] ?? json['id'] ?? '').toString();
    if (json.containsKey('companyName')) {
      return Contractor.fromJson(json).copyWith(
        isSaved: json['isSaved'] as bool? ?? savedIds.contains(id),
      );
    }

    final verState = (json['verificationState'] ?? 'Verified').toString();
    final verTier = (json['verificationTier'] ?? 'None').toString();
    final isCidaActive = json['isCidaActive'] as bool? ?? (verTier == 'CidaVerified');
    final rawGrade = (json['cidaGrade'] ?? '').toString().trim();

    return Contractor(
      id: id,
      companyName: (json['tradingName'] ?? json['legalName'] ?? '').toString(),
      logoAsset: ((json['thumbnailUrl'] as String?)?.trim().isNotEmpty == true
              ? json['thumbnailUrl']
              : json['coverImageUrl'] ?? '')
          .toString(),
      coverAsset: (json['coverImageUrl'] ?? 'assets/images/phase1/contractor_cover.png').toString(),
      cidaGrade: isCidaActive || verTier == 'None' ? rawGrade : '',
      isVerified: verState == 'Verified' || verTier != 'None',
      verificationTier: verTier,
      verifiedScopeLabel: (json['verifiedScopeLabel'] ?? '').toString(),
      cidaSpecialty: json['cidaSpecialty'] as String?,
      cidaExpiresAt: json['cidaExpiresAt'] as String?,
      isCidaActive: isCidaActive,
      yearsInBusiness: (json['experienceYears'] as num?)?.toInt() ?? 0,
      district: (json['locationSummary'] ?? '').toString(),
      serviceDistricts: (json['serviceDistricts'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList() ??
          const [],
      province: 'Sri Lanka',
      completedProjectsCount: (json['completedBuildsCount'] as num?)?.toInt() ?? 0,
      rating: (json['ratingAvg'] as num?)?.toDouble() ?? 0,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      specializations: (json['serviceCategories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      bio: (json['bio'] ?? '').toString(),
      isSaved: savedIds.contains(id),
    );
  }

  ContractorProject _mapPortfolioItem(Map<String, dynamic> json) {
    final size = (json['sizeDescription'] ?? json['size'] ?? '').toString();
    final digits = RegExp(r'[\d,.]+').firstMatch(size)?.group(0)?.replaceAll(',', '');
    return ContractorProject(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      completionYear: int.tryParse(
            (json['completionYear'] ?? json['year'] ?? '').toString(),
          ) ?? 0,
      sizeSqFt: double.tryParse(digits ?? '') ?? 0,
      photoAsset: (json['imageUrl'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
    );
  }
}
