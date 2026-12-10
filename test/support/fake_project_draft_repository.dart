import 'package:buildzync_mobile_flutter/features/projects/domain/models/project_draft.dart';
import 'package:buildzync_mobile_flutter/features/projects/data/repositories/i_project_draft_repository.dart';

/// Development-only Fake Project Draft Repository (M2-06).
/// Provides reactive in-memory storage for Project Drafts during local UI testing.
class FakeProjectDraftRepository implements IProjectDraftRepository {
  final Map<String, ProjectDraft> _draftStore = {};

  FakeProjectDraftRepository({bool seedInitialData = true}) {
    if (seedInitialData) {
      _seedSampleDrafts();
    }
  }

  void _seedSampleDrafts() {
    final now = DateTime.now();

    final draft1 = ProjectDraft(
      id: 'draft_colombo_villa_01',
      title: 'Modern 2-Storey Residence Colombo 07',
      district: 'Colombo',
      detailedLocation: 'No. 42 Ward Place, Colombo 07',
      estimatedAreaSqFt: 3200,
      buildingType: 'Residential (Two-Storey Villa)',
      finishTier: 'Semi-Luxury',
      scopeDescription:
          'Complete construction of a modern 2-storey contemporary residential villa including reinforced concrete foundation, brick masonry superstructure, titanium cement and porcelain tiled floors, teak timber doors, tempered glass balconies, aluminum powder-coated window frames, three-phase electrical wiring, modern plumbing fixtures, and solar panel roof provisions.',
      budgetMinorUnits: 2450000000, // LKR 24,500,000.00
      targetBudgetDisclosed: true,
      durationMonths: 14,
      coverPhotoAsset: 'assets/images/phase1/hero_villa.png',
      attachments: [
        ProjectAttachment(
          id: 'att_01',
          name: 'Architectural_Floor_Plan_v2.pdf',
          fileType: 'PDF',
          sizeBytes: 4250000,
          uploadedAt: now.subtract(const Duration(days: 3)),
        ),
        ProjectAttachment(
          id: 'att_02',
          name: 'Structural_Reinforcement_Specs.dwg',
          fileType: 'DWG',
          sizeBytes: 8120000,
          uploadedAt: now.subtract(const Duration(days: 2)),
        ),
      ],
      status: 'DRAFT',
      isDirect: false,
      createdAt: now.subtract(const Duration(days: 5)),
      updatedAt: now.subtract(const Duration(hours: 4)),
    );

    final draft2 = ProjectDraft(
      id: 'draft_kandy_retreat_02',
      title: 'Hillside Eco Bungalow Kandy',
      district: 'Kandy',
      detailedLocation: 'Hanthana Road, Kandy',
      estimatedAreaSqFt: 2100,
      buildingType: 'Residential (Single-Storey)',
      finishTier: 'Standard Economy',
      scopeDescription:
          'Single-storey hillside residence with stepped retaining walls, rubble foundation, exposed timber roof structure, clay tile roofing, rainwater harvesting tank, and eco-friendly natural stone finishes.',
      budgetMinorUnits: 1580000000, // LKR 15,800,000.00
      targetBudgetDisclosed: false,
      durationMonths: 10,
      coverPhotoAsset: 'assets/images/phase1/primebuild_thumb.png',
      attachments: [
        ProjectAttachment(
          id: 'att_03',
          name: 'Topographical_Site_Survey.pdf',
          fileType: 'PDF',
          sizeBytes: 3100000,
          uploadedAt: now.subtract(const Duration(days: 7)),
        ),
      ],
      status: 'DRAFT',
      isDirect: false,
      createdAt: now.subtract(const Duration(days: 8)),
      updatedAt: now.subtract(const Duration(days: 1)),
    );

    _draftStore[draft1.id] = draft1;
    _draftStore[draft2.id] = draft2;
  }

  @override
  Future<List<ProjectDraft>> getDrafts() async {
    // Simulate brief asynchronous delay
    await Future.delayed(const Duration(milliseconds: 150));
    final list = _draftStore.values.toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List.unmodifiable(list);
  }

  @override
  Future<ProjectDraft?> getDraftById(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _draftStore[id];
  }

  @override
  Future<ProjectDraft> saveDraft(ProjectDraft draft) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final updated = draft.copyWith(updatedAt: DateTime.now());
    _draftStore[draft.id] = updated;
    return updated;
  }

  @override
  Future<void> deleteDraft(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _draftStore.remove(id);
  }

  /// Helper for unit tests to clear store.
  void clear() {
    _draftStore.clear();
  }
}
