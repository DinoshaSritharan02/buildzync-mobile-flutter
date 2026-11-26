import '../../domain/models/contractor.dart';

/// Contract interface for Contractor Directory and Profile operations.
abstract class IContractorRepository {
  Future<List<Contractor>> getContractors({
    String? searchQuery,
    String? district,
    String? specialization,
    bool savedOnly = false,
  });

  Future<Contractor?> getContractorById(String id);

  Future<bool> toggleSaveContractor(String id);

  Future<Set<String>> getSavedContractorIds();
}

