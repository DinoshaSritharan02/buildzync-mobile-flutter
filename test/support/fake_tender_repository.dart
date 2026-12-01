import 'package:buildzync_mobile_flutter/features/tenders/domain/models/project_tender.dart';
import 'package:buildzync_mobile_flutter/features/tenders/domain/models/tender_invitation.dart';
import 'package:buildzync_mobile_flutter/features/tenders/data/repositories/i_tender_repository.dart';

/// Seeded in-memory fake repository for Project Tenders & Invitations in development mode.
class FakeTenderRepository implements ITenderRepository {
  final Map<String, ProjectTender> _tendersByProjectId = {};

  FakeTenderRepository({
    bool seedInitialData = true,
    Iterable<ProjectTender> initialTenders = const [],
  }) {
    for (final tender in initialTenders) {
      _tendersByProjectId[tender.projectId] = tender;
    }
    if (seedInitialData) {
      _seedSampleData();
    }
  }

  void _seedSampleData() {
    final now = DateTime.now();

    // Seeded multi-contractor competitive tender for draft_colombo_villa_01
    // Demonstrating the 3 distinct recipient states: QuoteSubmitted, Accepted, and Invited
    final colomboTender = ProjectTender(
      id: 'tender_colombo_01',
      projectId: 'draft_colombo_villa_01',
      projectTitle: 'Modern Two-Storey Residence Colombo 07',
      projectDistrict: 'Colombo',
      isDirect: false,
      roundReference: 'Round 1 — Private Competitive Tender',
      status: 'INVITATIONS_SENT',
      addendumVersion: 1,
      targetBudgetDisclosed: true,
      sharedAttachmentIds: const ['att_01', 'att_02'],
      sharedAttachmentNames: const [
        'Architectural_Drawings_Rev2.pdf',
        'Structural_Reinforcement_Specs.pdf'
      ],
      createdAt: now.subtract(const Duration(days: 4)),
      updatedAt: now.subtract(const Duration(hours: 3)),
      invitations: [
        TenderInvitation(
          id: 'inv_01',
          tenderId: 'tender_colombo_01',
          projectId: 'draft_colombo_villa_01',
          contractorId: 'contractor_primebuild_01',
          contractorName: 'PrimeBuild Construction Ltd',
          contractorLogo: 'assets/images/phase1/contractor_logo.png',
          contractorGrade: 'CIDA C1',
          status: TenderInvitationStatus.quoteSubmitted,
          invitedAt: now.subtract(const Duration(days: 4)),
          respondedAt: now.subtract(const Duration(days: 3)),
          quoteSubmittedAt: now.subtract(const Duration(days: 1)),
          quotedAmountMinorUnits: 1820000000, // LKR 18.2M
          attachedQuoteDocsCount: 2,
          quotationId: 'quote_primebuild_v1',
          addendumVersionAcknowledged: 1,
        ),
        TenderInvitation(
          id: 'inv_02',
          tenderId: 'tender_colombo_01',
          projectId: 'draft_colombo_villa_01',
          contractorId: 'contractor_lankaheritage_02',
          contractorName: 'Lanka Heritage Builders',
          contractorLogo: 'assets/images/phase1/contractor_logo.png',
          contractorGrade: 'CIDA C2',
          status: TenderInvitationStatus.accepted,
          invitedAt: now.subtract(const Duration(days: 4)),
          respondedAt: now.subtract(const Duration(days: 2)),
          addendumVersionAcknowledged: 1,
        ),
        TenderInvitation(
          id: 'inv_03',
          tenderId: 'tender_colombo_01',
          projectId: 'draft_colombo_villa_01',
          contractorId: 'contractor_apex_04',
          contractorName: 'Apex Urban Contractors',
          contractorLogo: 'assets/images/phase1/contractor_logo.png',
          contractorGrade: 'CIDA C3',
          status: TenderInvitationStatus.invited,
          invitedAt: now.subtract(const Duration(days: 4)),
          addendumVersionAcknowledged: 1,
        ),
      ],
    );

    _tendersByProjectId[colomboTender.projectId] = colomboTender;
  }

  @override
  Future<ProjectTender> createTender(ProjectTender tender) async {
    _tendersByProjectId[tender.projectId] = tender;
    return tender;
  }

  ProjectTender? getTenderByProjectIdSync(String projectId) {
    return _tendersByProjectId[projectId];
  }

  @override
  Future<ProjectTender?> getTenderByProjectId(String projectId) async {
    return getTenderByProjectIdSync(projectId);
  }

  @override
  Future<List<ProjectTender>> getTenders() async {
    return _tendersByProjectId.values.toList();
  }

  @override
  Future<ProjectTender> issueAddendum({
    required String tenderId,
    required String notes,
  }) async {
    final existingEntry = _tendersByProjectId.entries.firstWhere(
      (entry) => entry.value.id == tenderId,
      orElse: () => throw Exception('Tender $tenderId not found'),
    );

    final tender = existingEntry.value;
    final newVersion = tender.addendumVersion + 1;
    final now = DateTime.now();

    final newAddendum = TenderAddendum(
      id: 'add_${now.millisecondsSinceEpoch}',
      tenderId: tenderId,
      version: newVersion,
      notes: notes,
      issuedAt: now,
    );

    final updatedAddenda = List<TenderAddendum>.from(tender.addenda)
      ..add(newAddendum);

    final updatedTender = tender.copyWith(
      addendumVersion: newVersion,
      addenda: updatedAddenda,
      updatedAt: now,
    );

    _tendersByProjectId[tender.projectId] = updatedTender;
    return updatedTender;
  }

  @override
  Future<ProjectTender> cancelInvitation({
    required String tenderId,
    required String invitationId,
    required String reason,
  }) async {
    final existingEntry = _tendersByProjectId.entries.firstWhere(
      (entry) => entry.value.id == tenderId,
      orElse: () => throw Exception('Tender $tenderId not found'),
    );

    final tender = existingEntry.value;
    final updatedInvitations = tender.invitations.map((inv) {
      if (inv.id == invitationId) {
        return inv.copyWith(
          status: TenderInvitationStatus.cancelled,
          cancelReason: reason,
        );
      }
      return inv;
    }).toList();

    final updatedTender = tender.copyWith(
      invitations: updatedInvitations,
      updatedAt: DateTime.now(),
    );

    _tendersByProjectId[tender.projectId] = updatedTender;
    return updatedTender;
  }

  @override
  Future<ProjectTender> cancelTender({
    required String tenderId,
    required String reason,
  }) async {
    final existingEntry = _tendersByProjectId.entries.firstWhere(
      (entry) => entry.value.id == tenderId,
      orElse: () => throw Exception('Tender $tenderId not found'),
    );

    final tender = existingEntry.value;
    final updatedInvitations = tender.invitations.map((inv) {
      return inv.copyWith(
        status: TenderInvitationStatus.cancelled,
        cancelReason: reason,
      );
    }).toList();

    final updatedTender = tender.copyWith(
      status: 'CANCELLED',
      invitations: updatedInvitations,
      updatedAt: DateTime.now(),
    );

    _tendersByProjectId[tender.projectId] = updatedTender;
    return updatedTender;
  }
}
