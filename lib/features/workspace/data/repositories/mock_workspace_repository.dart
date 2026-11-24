import 'dart:io';
import '../../../../core/errors/exceptions.dart';
import '../../../../mock/fixtures/active_project_fixture.dart';
import '../../domain/models/document_comment.dart';
import '../../domain/models/document_revision.dart';
import '../../domain/models/external_payment_record.dart';
import '../../domain/models/owner_finance_summary.dart';
import '../../domain/models/project_claim.dart';
import '../../domain/models/project_document.dart';
import '../../domain/models/published_evidence_revision.dart';
import '../../domain/models/published_revision_notification.dart';
import '../../domain/models/rectification_history_entry.dart';
import '../../domain/models/project_variation.dart';
import '../../domain/repositories/i_workspace_repository.dart';

/// In-memory test/demo workspace repository for Dev6 Active Project inspection and reinspection.
class MockWorkspaceRepository implements IWorkspaceRepository {
  final Duration simulatedDelay;
  final Map<String, ActiveProjectModel> _projects;
  final Map<String, List<RectificationHistoryEntry>> _rectificationHistory = {};
  final Map<String, List<PublishedEvidenceRevision>> _evidenceRevisions = {};
  final Map<String, List<PublishedRevisionNotification>> _notifications = {};
  final Map<String, List<ProjectDocument>> _documents = {};
  final Map<String, List<DocumentRevision>> _documentRevisions = {};
  final Map<String, List<DocumentComment>> _documentComments = {};
  final Map<String, List<ProjectClaim>> _claims = {};
  final Map<String, List<ExternalPaymentRecord>> _paymentRecords = {};
  final Map<String, List<ProjectVariation>> _variations = {};
  final Map<String, int> _baselineContracts = {};
  final Map<String, int> _approvedVariations = {};
  final Map<String, int> _approvedUnforeseen = {};

  MockWorkspaceRepository({
    this.simulatedDelay = Duration.zero,
    Map<String, ActiveProjectModel>? initialProjects,
  }) : _projects = {
          if (initialProjects == null)
            ActiveProjectFixture.colomboVilla.id: ActiveProjectFixture.colomboVilla,
          ...?initialProjects,
        } {
    _initializeSeedData();
  }

  void _initializeSeedData() {
    // Seed task-03 (Column C3 rebar pitch deviation) initial history & revision
    _rectificationHistory['task-03'] = [
      RectificationHistoryEntry(
        id: 'hist-03-01',
        taskId: 'task-03',
        eventType: RectificationEventType.originalPublished,
        timestamp: DateTime.now().subtract(const Duration(days: 3)),
        version: 1,
        actorRole: 'Contractor PM',
        note: 'Initial slab and column rebar verification photos published by PM.',
        photoUrls: const [
          'https://images.unsplash.com/photo-1541888946425-d0fbb18615f3?w=800',
        ],
        status: 'Reported',
      ),
      RectificationHistoryEntry(
        id: 'hist-03-02',
        taskId: 'task-03',
        eventType: RectificationEventType.issueFlagged,
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        version: 1,
        actorRole: 'Project Owner',
        note: 'Rebar tie spacing is 250mm instead of specified 150mm on column C3.',
        status: 'Open',
        isOwnerAction: true,
      ),
    ];

    _evidenceRevisions['task-03'] = [
      PublishedEvidenceRevision(
        id: 'rev-03-01',
        taskId: 'task-03',
        revisionNumber: 1,
        publishedAt: DateTime.now().subtract(const Duration(days: 3)),
        publishedBy: 'Contractor PM',
        description: 'Original column C3 rebar cage setup prior to concrete pour.',
        photoUrls: const [
          'https://images.unsplash.com/photo-1541888946425-d0fbb18615f3?w=800',
        ],
        status: 'Superseded',
        defectNoteAtRevision: 'Rebar tie spacing is 250mm instead of specified 150mm on column C3.',
      ),
    ];

    // Seed project notifications
    _notifications['proj-colombo-residence-01'] = [
      PublishedRevisionNotification(
        id: 'notif-01',
        projectId: 'proj-colombo-residence-01',
        milestoneId: 'ms-03',
        taskId: 'task-03',
        revisionNumber: 2,
        title: 'New Evidence Published (v2)',
        message: 'Contractor PM published rectified rebar spacing photos for Column C3.',
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
        isRead: false,
        milestoneTitle: 'First Floor Superstructure',
        taskTitle: 'First floor column & beam reinforcement',
      ),
    ];

    // Seed M6-07 Published Documents for 'proj-colombo-residence-01'
    const pId = 'proj-colombo-residence-01';
    _documents[pId] = [
      ProjectDocument(
        id: 'doc-01',
        projectId: pId,
        title: 'Ground Floor Structural Framing Plan',
        category: 'Structural',
        documentCode: 'DWG-STR-101',
        currentRevisionNumber: 2,
        currentVersionLabel: 'v2.0',
        status: 'CurrentPublished',
        publishedToOwner: true,
        requiresAcknowledgment: true,
        isAcknowledged: false,
        publishedAt: DateTime(2026, 1, 20),
        uploaderRole: 'Certified Structural Consultant',
        fileType: 'PDF',
        fileSize: '3.8 MB',
        isDownloadPermitted: true,
        previewAssetPath: 'assets/images/blueprint_bg.jpg',
        previewType: 'image',
        fileContentBytes: [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34, 0x0A, 0x25, 0x42, 0x75, 0x69, 0x6C, 0x64, 0x5A, 0x79, 0x6E, 0x63, 0x2D, 0x44, 0x6F, 0x63, 0x2D, 0x30, 0x31],
        description: 'Revised column reinforcement schedules and slab beam framing layout for Havelock Villa Ground Floor.',
        commentCount: 2,
      ),
      ProjectDocument(
        id: 'doc-02',
        projectId: pId,
        title: 'Main Architectural Layout & Elevations',
        category: 'Architectural',
        documentCode: 'DWG-ARC-001',
        currentRevisionNumber: 1,
        currentVersionLabel: 'v1.0',
        status: 'CurrentPublished',
        publishedToOwner: true,
        requiresAcknowledgment: true,
        isAcknowledged: true,
        acknowledgedAt: DateTime(2026, 1, 12, 14, 30),
        acknowledgedBy: 'Project Owner',
        acknowledgedRevisionNumber: 1,
        publishedAt: DateTime(2026, 1, 5),
        uploaderRole: 'Principal Architectural Practice',
        fileType: 'PDF',
        fileSize: '4.2 MB',
        isDownloadPermitted: true,
        previewAssetPath: 'assets/images/blueprint_bg.jpg',
        previewType: 'image',
        description: 'Approved architectural floor plans, sections, and street elevation layouts.',
        commentCount: 1,
      ),
      ProjectDocument(
        id: 'doc-03',
        projectId: pId,
        title: 'Ready-Mix Concrete Grade 30 28-Day Strength Test',
        category: 'Lab Reports',
        documentCode: 'LAB-CON-2026-01',
        currentRevisionNumber: 1,
        currentVersionLabel: 'v1.0',
        status: 'CurrentPublished',
        publishedToOwner: true,
        requiresAcknowledgment: false,
        isAcknowledged: false,
        publishedAt: DateTime(2026, 1, 24),
        uploaderRole: 'National Building Research Organisation (NBRO)',
        fileType: 'PDF',
        fileSize: '1.2 MB',
        isDownloadPermitted: true,
        previewType: 'pdf',
        previewAssetPath: null,
        description: 'Certified 28-day cylinder compressive strength test results for ground floor slab pour batch #4.',
        commentCount: 0,
      ),
      ProjectDocument(
        id: 'doc-04',
        projectId: pId,
        title: 'MEP Electrical Conduit Routing Schematics',
        category: 'MEP',
        documentCode: 'DWG-MEP-201',
        currentRevisionNumber: 1,
        currentVersionLabel: 'v1.0',
        status: 'CurrentPublished',
        publishedToOwner: true,
        requiresAcknowledgment: false,
        isAcknowledged: false,
        publishedAt: DateTime(2026, 1, 15),
        uploaderRole: 'Chartered MEP Engineer',
        fileType: 'PDF',
        fileSize: '2.5 MB',
        isDownloadPermitted: true,
        previewType: 'pdf',
        previewAssetPath: null,
        description: 'Concealed electrical conduit layouts, switchboard positions, and earthing specifications.',
        commentCount: 0,
      ),
      ProjectDocument(
        id: 'doc-05',
        projectId: pId,
        title: 'Contractor Cost Breakdown & Markups (Internal Only)',
        category: 'Financial',
        documentCode: 'PRV-INT-099',
        currentRevisionNumber: 1,
        currentVersionLabel: 'v1.0',
        status: 'Draft',
        publishedToOwner: false, // PM draft: Must NOT be returned to Owner!
        requiresAcknowledgment: false,
        isAcknowledged: false,
        publishedAt: DateTime(2026, 1, 18),
        uploaderRole: 'Contractor PM',
        fileType: 'PDF',
        fileSize: '850 KB',
        isDownloadPermitted: false,
        description: 'Private internal contractor cost calculation notes.',
        commentCount: 0,
      ),
      ProjectDocument(
        id: 'doc-06',
        projectId: pId,
        title: 'Withdrawn Drainage Connection Detail',
        category: 'MEP',
        documentCode: 'DWG-MEP-088',
        currentRevisionNumber: 1,
        currentVersionLabel: 'v1.0',
        status: 'Withdrawn',
        publishedToOwner: true,
        requiresAcknowledgment: false,
        isAcknowledged: false,
        publishedAt: DateTime(2026, 1, 8),
        uploaderRole: 'Chartered MEP Engineer',
        fileType: 'PDF',
        fileSize: '1.9 MB',
        isDownloadPermitted: true,
        previewType: 'pdf',
        description: 'Withdrawn drainage detail superseded by municipal water board revision.',
        commentCount: 0,
      ),
      ProjectDocument(
        id: 'doc-07',
        projectId: pId,
        title: 'Structural Steel Column Details (DWG)',
        category: 'Structural',
        documentCode: 'DWG-CAD-701',
        currentRevisionNumber: 1,
        currentVersionLabel: 'v1.0',
        status: 'CurrentPublished',
        publishedToOwner: true,
        requiresAcknowledgment: false,
        isAcknowledged: false,
        publishedAt: DateTime(2026, 1, 22),
        uploaderRole: 'Certified Structural Consultant',
        fileType: 'DWG',
        fileSize: '7.4 MB',
        isDownloadPermitted: true,
        previewType: 'unsupported',
        previewAssetPath: null,
        fileContentBytes: [0x41, 0x43, 0x31, 0x30, 0x32, 0x37, 0x00, 0x00],
        description: 'AutoCAD raw drawing file for structural steel column fabrication.',
        commentCount: 0,
      ),
    ];

    // Seed document revisions
    _documentRevisions['doc-01'] = [
      DocumentRevision(
        id: 'rev-01-01',
        documentId: 'doc-01',
        revisionNumber: 1,
        versionLabel: 'v1.0',
        publishedAt: DateTime(2026, 1, 10),
        publishedBy: 'Contractor PM',
        revisionNotes: 'Initial preliminary structural framing issue.',
        status: 'Superseded',
        publishedToOwner: true,
        isCurrent: false,
        requiresAcknowledgment: true,
        isAcknowledged: true,
        acknowledgedAt: DateTime(2026, 1, 11),
        previewAssetPath: 'assets/images/blueprint_bg.jpg',
        previewType: 'image',
      ),
      DocumentRevision(
        id: 'rev-01-02',
        documentId: 'doc-01',
        revisionNumber: 2,
        versionLabel: 'v2.0',
        publishedAt: DateTime(2026, 1, 20),
        publishedBy: 'Contractor PM',
        revisionNotes: 'Modified rebar tie spacing on Column C3 and reinforced edge beam B2.',
        status: 'CurrentPublished',
        publishedToOwner: true,
        isCurrent: true,
        requiresAcknowledgment: true,
        isAcknowledged: false,
        previewAssetPath: 'assets/images/blueprint_bg.jpg',
        previewType: 'image',
        fileContentBytes: [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34, 0x0A, 0x25, 0x42, 0x75, 0x69, 0x6C, 0x64, 0x5A, 0x79, 0x6E, 0x63, 0x2D, 0x44, 0x6F, 0x63, 0x2D, 0x30, 0x31, 0x2D, 0x72, 0x65, 0x76, 0x32],
      ),
      DocumentRevision(
        id: 'rev-01-03-draft',
        documentId: 'doc-01',
        revisionNumber: 3,
        versionLabel: 'v3.0',
        publishedAt: DateTime(2026, 1, 25),
        publishedBy: 'Contractor PM',
        revisionNotes: 'Internal contractor unapproved draft revision.',
        status: 'Draft',
        publishedToOwner: false, // Draft: MUST NOT be visible to Owner!
        isCurrent: false,
      ),
    ];

    _documentRevisions['doc-02'] = [
      DocumentRevision(
        id: 'rev-02-01',
        documentId: 'doc-02',
        revisionNumber: 1,
        versionLabel: 'v1.0',
        publishedAt: DateTime(2026, 1, 5),
        publishedBy: 'Principal Architectural Practice',
        revisionNotes: 'Issued for construction after planning approval.',
        status: 'CurrentPublished',
        publishedToOwner: true,
        isCurrent: true,
        requiresAcknowledgment: true,
        isAcknowledged: true,
        acknowledgedAt: DateTime(2026, 1, 12, 14, 30),
        previewAssetPath: 'assets/images/blueprint_bg.jpg',
        previewType: 'image',
      ),
    ];

    _documentRevisions['doc-03'] = [
      DocumentRevision(
        id: 'rev-03-01',
        documentId: 'doc-03',
        revisionNumber: 1,
        versionLabel: 'v1.0',
        publishedAt: DateTime(2026, 1, 24),
        publishedBy: 'NBRO Materials Testing Lab',
        revisionNotes: 'Official lab compressive test certificate.',
        status: 'CurrentPublished',
        publishedToOwner: true,
        isCurrent: true,
        previewType: 'pdf',
      ),
    ];

    _documentRevisions['doc-04'] = [
      DocumentRevision(
        id: 'rev-04-01',
        documentId: 'doc-04',
        revisionNumber: 1,
        versionLabel: 'v1.0',
        publishedAt: DateTime(2026, 1, 15),
        publishedBy: 'Chartered MEP Engineer',
        revisionNotes: 'First coordinated electrical routing issue.',
        status: 'CurrentPublished',
        publishedToOwner: true,
        isCurrent: true,
        previewType: 'pdf',
      ),
    ];

    _documentRevisions['doc-05'] = [
      DocumentRevision(
        id: 'rev-05-01',
        documentId: 'doc-05',
        revisionNumber: 1,
        versionLabel: 'v1.0',
        publishedAt: DateTime(2026, 1, 18),
        publishedBy: 'Contractor PM',
        revisionNotes: 'Internal draft estimation markup.',
        status: 'Draft',
        publishedToOwner: false,
        isCurrent: true,
      ),
    ];

    _documentRevisions['doc-06'] = [
      DocumentRevision(
        id: 'rev-06-01',
        documentId: 'doc-06',
        revisionNumber: 1,
        versionLabel: 'v1.0',
        publishedAt: DateTime(2026, 1, 8),
        publishedBy: 'Chartered MEP Engineer',
        revisionNotes: 'Withdrawn due to municipal sewer route alignment change.',
        status: 'Withdrawn',
        publishedToOwner: true,
        isCurrent: true,
        previewType: 'pdf',
      ),
    ];

    _documentRevisions['doc-07'] = [
      DocumentRevision(
        id: 'rev-07-01',
        documentId: 'doc-07',
        revisionNumber: 1,
        versionLabel: 'v1.0',
        publishedAt: DateTime(2026, 1, 22),
        publishedBy: 'Certified Structural Consultant',
        revisionNotes: 'Initial CAD DWG release.',
        status: 'CurrentPublished',
        publishedToOwner: true,
        isCurrent: true,
        fileType: 'DWG',
        previewType: 'unsupported',
        fileSize: '7.4 MB',
        fileContentBytes: [0x41, 0x43, 0x31, 0x30, 0x32, 0x37, 0x00, 0x00],
      ),
    ];

    // Seed document comments
    _documentComments['doc-01'] = [
      DocumentComment(
        id: 'cm-01-01',
        documentId: 'doc-01',
        revisionNumber: 2,
        authorName: 'Contractor PM',
        authorRole: 'Contractor PM',
        comment: 'Please inspect the updated rebar cage specifications on sheet 2.',
        createdAt: DateTime(2026, 1, 20, 10, 15),
        isOwner: false,
      ),
      DocumentComment(
        id: 'cm-01-02',
        documentId: 'doc-01',
        revisionNumber: 2,
        authorName: 'Project Owner',
        authorRole: 'Project Owner',
        comment: 'Confirming structural engineer has verified stirrup spacing.',
        createdAt: DateTime(2026, 1, 21, 11, 45),
        isOwner: true,
      ),
    ];

    _documentComments['doc-02'] = [
      DocumentComment(
        id: 'cm-02-01',
        documentId: 'doc-02',
        revisionNumber: 1,
        authorName: 'Project Owner',
        authorRole: 'Project Owner',
        comment: 'Living room window sill height confirmed at 900mm.',
        createdAt: DateTime(2026, 1, 12, 14, 10),
        isOwner: true,
      ),
    ];

    // M6-11: Seed Financial Summary & Baseline Accounting
    const colomboId = 'proj-colombo-residence-01';
    _baselineContracts[colomboId] = 3450000000; // LKR 34,500,000.00
    _approvedVariations[colomboId] = 150000000; // LKR 1,500,000.00
    _approvedUnforeseen[colomboId] = 50000000;  // LKR 500,000.00

    _claims[colomboId] = [
      ProjectClaim(
        id: 'claim-01',
        projectId: colomboId,
        claimNumber: 'CLM-001',
        milestoneId: 'ms-01',
        milestoneTitle: 'Substructure & Foundation Works',
        claimAmountCents: 650000000, // LKR 6,500,000.00
        status: ClaimStatus.paidAcknowledged,
        version: 3,
        submittedAt: DateTime(2026, 1, 15, 10, 0),
        decidedAt: DateTime(2026, 1, 17, 14, 30),
        supportingEvidenceTitle: 'Foundation Concrete Core Cube Test & Inspection Signoff',
        supportingEvidenceDocId: 'doc-05',
        plannedBaseCostCents: 650000000,
        variationExtraCostCents: 0,
        unforeseenExtraCostCents: 0,
        isOwnerEligibleToDecide: false,
        contractorName: 'Apex Builders Ltd',
      ),
      ProjectClaim(
        id: 'claim-02',
        projectId: colomboId,
        claimNumber: 'CLM-002',
        milestoneId: 'ms-02',
        milestoneTitle: 'Ground Floor Superstructure',
        claimAmountCents: 550000000, // LKR 5,500,000.00
        status: ClaimStatus.paidAcknowledged,
        version: 3,
        submittedAt: DateTime(2026, 2, 20, 11, 0),
        decidedAt: DateTime(2026, 2, 22, 16, 0),
        supportingEvidenceTitle: 'Ground Floor Columns Pour Records & QA Signoff',
        supportingEvidenceDocId: 'doc-02',
        plannedBaseCostCents: 550000000,
        variationExtraCostCents: 0,
        unforeseenExtraCostCents: 0,
        isOwnerEligibleToDecide: false,
        contractorName: 'Apex Builders Ltd',
      ),
      ProjectClaim(
        id: 'claim-03',
        projectId: colomboId,
        claimNumber: 'CLM-003',
        milestoneId: 'ms-03',
        milestoneTitle: 'First Floor Columns & Slab Casting',
        claimAmountCents: 480000000, // LKR 4,800,000.00
        status: ClaimStatus.submitted,
        version: 1,
        submittedAt: DateTime(2026, 3, 10, 9, 30),
        supportingEvidenceTitle: 'First Floor Slab Formwork, Rebar QA & Pre-Pour Inspection',
        supportingEvidenceDocId: 'doc-01',
        plannedBaseCostCents: 400000000, // LKR 4,000,000.00
        variationExtraCostCents: 50000000, // LKR 500,000.00
        unforeseenExtraCostCents: 30000000, // LKR 300,000.00
        extraCostReason: 'Owner-requested architectural balcony cantilever extension (LKR 500K) + high-tensile steel grade substitution necessitated by port clearance delay (LKR 300K).',
        isOwnerEligibleToDecide: true,
        contractorName: 'Apex Builders Ltd',
      ),
      ProjectClaim(
        id: 'claim-04',
        projectId: colomboId,
        claimNumber: 'CLM-004',
        milestoneId: 'ms-04',
        milestoneTitle: 'Roof Truss Fabrication & Waterproofing',
        claimAmountCents: 320000000, // LKR 3,200,000.00
        status: ClaimStatus.approved,
        version: 2,
        submittedAt: DateTime(2026, 3, 15, 14, 0),
        decidedAt: DateTime(2026, 3, 18, 10, 15),
        supportingEvidenceTitle: 'Structural Steel Truss Mill Certificates & Primer Inspection',
        supportingEvidenceDocId: 'doc-03',
        plannedBaseCostCents: 320000000,
        variationExtraCostCents: 0,
        unforeseenExtraCostCents: 0,
        isOwnerEligibleToDecide: true,
        contractorName: 'Apex Builders Ltd',
      ),
      ProjectClaim(
        id: 'claim-05',
        projectId: colomboId,
        claimNumber: 'CLM-005',
        milestoneId: 'ms-05',
        milestoneTitle: 'Internal Plastering & Electrical Conduiting',
        claimAmountCents: 250000000, // LKR 2,500,000.00
        status: ClaimStatus.paidSent,
        version: 3,
        submittedAt: DateTime(2026, 3, 18, 16, 0),
        decidedAt: DateTime(2026, 3, 20, 11, 0),
        supportingEvidenceTitle: 'Plastering Surface Evenness & Conduit Pressure Testing Report',
        plannedBaseCostCents: 250000000,
        variationExtraCostCents: 0,
        unforeseenExtraCostCents: 0,
        isOwnerEligibleToDecide: false,
        contractorName: 'Apex Builders Ltd',
      ),
      // Internal draft claim (Contractor draft - MUST NOT be visible to Owner!)
      ProjectClaim(
        id: 'claim-draft-06',
        projectId: colomboId,
        claimNumber: 'CLM-DRAFT-006',
        milestoneId: 'ms-06',
        milestoneTitle: 'External Painting & Glazing Work in Progress',
        claimAmountCents: 180000000,
        status: ClaimStatus.submitted,
        version: 1,
        submittedAt: DateTime(2026, 3, 22, 8, 0),
        supportingEvidenceTitle: 'Internal Contractor BOQ Prep Draft',
        plannedBaseCostCents: 180000000,
        isOwnerEligibleToDecide: false,
        contractorName: 'Apex Builders Ltd',
      ),
    ];

    _paymentRecords[colomboId] = [
      ExternalPaymentRecord(
        id: 'pay-01',
        projectId: colomboId,
        claimId: 'claim-01',
        claimTitle: 'Substructure & Foundation Works',
        amountSentCents: 650000000, // LKR 6,500,000.00
        amountAcknowledgedCents: 650000000,
        dateSent: DateTime(2026, 1, 18, 10, 30),
        paymentMethod: 'Bank Transfer (Commercial Bank)',
        referenceNumber: 'TXN-9018241',
        receiptDocumentName: 'Transfer-Slip-TXN-9018241.pdf',
        contractorAcknowledged: true,
        acknowledgedAt: DateTime(2026, 1, 19, 14, 0),
        officialReceiptNumber: 'REC-2026-012',
      ),
      ExternalPaymentRecord(
        id: 'pay-02',
        projectId: colomboId,
        claimId: 'claim-02',
        claimTitle: 'Ground Floor Superstructure',
        amountSentCents: 550000000, // LKR 5,500,000.00
        amountAcknowledgedCents: 550000000,
        dateSent: DateTime(2026, 2, 23, 11, 15),
        paymentMethod: 'Bank Transfer (Commercial Bank)',
        referenceNumber: 'TXN-9430192',
        receiptDocumentName: 'Transfer-Slip-TXN-9430192.pdf',
        contractorAcknowledged: true,
        acknowledgedAt: DateTime(2026, 2, 24, 15, 30),
        officialReceiptNumber: 'REC-2026-045',
      ),
      ExternalPaymentRecord(
        id: 'pay-03',
        projectId: colomboId,
        claimId: 'claim-05',
        claimTitle: 'Internal Plastering & Electrical Conduiting',
        amountSentCents: 250000000, // LKR 2,500,000.00
        amountAcknowledgedCents: null,
        dateSent: DateTime(2026, 3, 21, 9, 45),
        paymentMethod: 'Bank Transfer (Commercial Bank)',
        referenceNumber: 'TXN-8842101',
        receiptDocumentName: 'Transfer-Slip-TXN-8842101.pdf',
        contractorAcknowledged: false, // In Transit / Awaiting PM verification
      ),
    ];

    // M6-14: Seed Scope Variations
    _variations[colomboId] = [
      ProjectVariation(
        id: 'var-01',
        projectId: colomboId,
        variationNumber: 'VAR-001',
        title: 'Master Bedroom Italian Porcelain Tile Upgrade',
        workItem: 'Tiling & Flooring',
        description: 'Upgrade standard ceramic floor tiles to 600x600mm rectified Italian porcelain tiles in master bedroom suite.',
        reason: 'Owner aesthetic preference and durability enhancement.',
        initiator: VariationInitiator.owner,
        status: VariationStatus.approved,
        version: 2,
        createdAt: DateTime(2026, 1, 10, 9, 30),
        assessedCostImpactCents: 50000000, // + LKR 500,000.00
        assessedScheduleDays: 4, // +4 calendar days
        contractorNotes: 'Additional tile procurement lead time and specialized tile cutter installation labor.',
        appliedToContract: true,
        assessedAt: DateTime(2026, 1, 12, 14, 0),
        decidedAt: DateTime(2026, 1, 14, 11, 20),
        originalScope: 'Supply and fix 300x300mm local ceramic tiles as per finish schedule Spec-04.',
        proposedScope: 'Supply and fix 600x600mm rectified Italian porcelain tiles with anti-stain epoxy grout.',
        supportingAttachmentName: 'tile_specification_sheet_v2.pdf',
      ),
      ProjectVariation(
        id: 'var-02',
        projectId: colomboId,
        variationNumber: 'VAR-002',
        title: 'Balcony Cantilever Extension & Structural Glass',
        workItem: 'Balcony & Structural Facade',
        description: 'Extend first-floor master balcony projection by 600mm and replace metal railing with 12mm toughened laminated glass balustrade.',
        reason: 'Enhanced view and architectural exterior profile.',
        initiator: VariationInitiator.contractor,
        status: VariationStatus.assessed,
        version: 1,
        createdAt: DateTime(2026, 2, 2, 11, 0),
        assessedCostImpactCents: 45000000, // + LKR 450,000.00
        assessedScheduleDays: 5, // +5 calendar days
        contractorNotes: 'Includes additional formwork bracing, reinforcement re-detailing, and SS316 glass spigots.',
        appliedToContract: false,
        assessedAt: DateTime(2026, 2, 5, 16, 45),
        originalScope: 'Standard 900mm cantilever balcony with powder-coated MS horizontal balustrade.',
        proposedScope: '1500mm cantilever balcony with embedded structural anchors and 12mm laminated toughened glass.',
        supportingAttachmentName: 'balcony_structural_dwg_rev2.pdf',
      ),
      ProjectVariation(
        id: 'var-03',
        projectId: colomboId,
        variationNumber: 'VAR-003',
        title: 'Drywall Partition Deletion & Brick Wall Substitution',
        workItem: 'Internal Partitions',
        description: 'Delete gypsum drywall partition between study and corridor; replace with 4.5-inch acoustic brick masonry.',
        reason: 'Improved sound attenuation and wall-mounted shelving load capacity.',
        initiator: VariationInitiator.owner,
        status: VariationStatus.assessed,
        version: 1,
        createdAt: DateTime(2026, 2, 8, 10, 15),
        assessedCostImpactCents: -20000000, // - LKR 200,000.00 savings!
        assessedScheduleDays: -2, // -2 calendar days savings!
        contractorNotes: 'Drywall deletion credits exceed brick masonry materials and plaster cost, resulting in net client saving.',
        appliedToContract: false,
        assessedAt: DateTime(2026, 2, 10, 15, 30),
        originalScope: 'Double-layer 12.5mm gypsum plasterboard on 70mm acoustic steel stud with rockwool insulation.',
        proposedScope: 'Standard 115mm clay brickwork with 1:4 cement sand plaster on both faces.',
      ),
      ProjectVariation(
        id: 'var-04',
        projectId: colomboId,
        variationNumber: 'VAR-004',
        title: 'Living Room Extra Power Outlets & Recessed LED Channels',
        workItem: 'Electrical & Lighting',
        description: 'Add 6 twin 13A switched sockets and 2 continuous recessed ceiling LED profile channels in living room.',
        reason: 'Owner home-theatre and display cabinet installation plan.',
        initiator: VariationInitiator.owner,
        status: VariationStatus.proposed,
        version: 1,
        createdAt: DateTime(2026, 2, 14, 14, 0),
        assessedCostImpactCents: null,
        assessedScheduleDays: null,
        contractorNotes: null,
        appliedToContract: false,
        originalScope: '4 twin 13A switched sockets and central ceiling rose point.',
        proposedScope: '10 twin 13A switched sockets and 2 x 4m recessed LED aluminium channels.',
      ),
      ProjectVariation(
        id: 'var-05',
        projectId: colomboId,
        variationNumber: 'VAR-005',
        title: 'Kitchen Island Plumbing & Waste Relocation',
        workItem: 'Plumbing & Drainage',
        description: 'Shift prep sink on kitchen island 600mm west towards garden patio door.',
        reason: 'Ergonomic counter layout and refrigerator clearance.',
        initiator: VariationInitiator.owner,
        status: VariationStatus.clarificationRequested,
        version: 1,
        createdAt: DateTime(2026, 2, 12, 13, 20),
        ownerClarificationNotes: 'Need sink repositioned 600mm west towards patio door to align with modular island unit.',
        appliedToContract: false,
      ),
      ProjectVariation(
        id: 'var-06',
        projectId: colomboId,
        variationNumber: 'VAR-006',
        title: 'Rear Boundary Retaining Wall Height Increase',
        workItem: 'Civil & Earthworks',
        description: 'Increase rear boundary retaining wall height by 1.2m to retain neighbor grade.',
        reason: 'Prevent silt runoff and grade stability.',
        initiator: VariationInitiator.contractor,
        status: VariationStatus.rejected,
        version: 2,
        createdAt: DateTime(2026, 1, 20, 9, 0),
        assessedCostImpactCents: 120000000, // + LKR 1,200,000.00
        assessedScheduleDays: 10, // +10 calendar days
        contractorNotes: 'Requires heavy-duty cantilever reinforced concrete retaining stem and deep shear key.',
        rejectionReason: 'Exceeds municipal permissible boundary height allowance and unapproved budget ceiling.',
        decidedAt: DateTime(2026, 1, 25, 17, 0),
        appliedToContract: false,
      ),
      // Internal contractor draft (must NOT be visible to Owner!)
      ProjectVariation(
        id: 'var-draft-07',
        projectId: colomboId,
        variationNumber: 'VAR-DRAFT-007',
        title: 'Contractor Internal Feasibility Study - Solar Panels',
        workItem: 'Renewable Energy',
        description: 'Internal contractor preliminary estimate for solar PV installation.',
        reason: 'Contractor internal draft.',
        initiator: VariationInitiator.contractor,
        status: VariationStatus.underReview,
        version: 1,
        createdAt: DateTime(2026, 2, 1, 10, 0),
        appliedToContract: false,
      ),
    ];
  }

  Future<void> _wait() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<ActiveProjectModel> getActiveProject(String projectId) async {
    await _wait();
    if (projectId == 'network-error-project') {
      throw const NetworkException('Simulated network failure.');
    }
    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('Project access denied.');
    }
    final project = _projects[projectId] ??
        (projectId == 'default-project'
            ? _projects[ActiveProjectFixture.colomboVilla.id]
            : null);
    if (project == null) {
      throw NotFoundException('Project "$projectId" was not found.');
    }
    return project;
  }

  @override
  Future<List<ActiveMilestoneModel>> getMilestones(String projectId) async {
    final project = await getActiveProject(projectId);
    return project.milestones
        .map((m) => m.copyWith(
              tasks: m.tasks.where((t) => t.publishedToOwner).toList(),
            ))
        .toList();
  }

  @override
  Future<ActiveTaskModel> getTaskDetail(String projectId, String taskId) async {
    final project = await getActiveProject(projectId);
    for (final milestone in project.milestones) {
      for (final task in milestone.tasks) {
        if (task.id == taskId && task.publishedToOwner) return task;
      }
    }
    throw NotFoundException('Task "$taskId" was not found in project "$projectId".');
  }

  @override
  Future<List<ActiveProjectNotice>> getProjectNotices(String projectId) async {
    final project = await getActiveProject(projectId);
    return project.notices;
  }

  @override
  Future<ActiveMilestoneModel> getMilestoneDetail(
    String projectId,
    String milestoneId,
  ) async {
    final project = await getActiveProject(projectId);
    // The eligible sign-off fixture is an isolated test seam only.
    if (milestoneId == ActiveProjectFixture.eligibleMilestoneForSignOff.id) {
      return ActiveProjectFixture.eligibleMilestoneForSignOff;
    }
    for (final milestone in project.milestones) {
      if (milestone.id == milestoneId) {
        return milestone.copyWith(
          tasks: milestone.tasks.where((t) => t.publishedToOwner).toList(),
        );
      }
    }
    throw NotFoundException(
      'Milestone "$milestoneId" was not found in project "$projectId".',
    );
  }

  @override
  Future<ActiveTaskModel> acceptTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
  }) async {
    await _wait();
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);

    if (!task.publishedToOwner) {
      throw const ForbiddenException('Cannot accept unpublished supervisor draft task.');
    }

    // Concurrency / Stale Revision Guard
    if (task.version != version) {
      throw ConflictException(
        'Stale revision conflict. Task evidence has been updated to Revision ${task.version}. Please inspect the latest revision before accepting.',
      );
    }

    // Idempotent duplicate accept protection
    if (task.ownerAccepted) {
      return task;
    }

    if (!task.isCompletedOnSite || task.ownerIssueStatus == 'Open' || !task.isEligibleForDecision) {
      throw StateError('Task is not eligible for acceptance.');
    }

    final updated = task.copyWith(
      ownerAccepted: true,
      ownerAcceptedAt: DateTime.now(),
      status: 'Accepted',
      isEligibleForDecision: false,
      version: task.version + 1,
    );
    _storeUpdatedTask(projectId, project, milestone, updated);

    // Record acceptance in rectification history
    final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
    historyList.add(
      RectificationHistoryEntry(
        id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
        taskId: taskId,
        eventType: RectificationEventType.accepted,
        timestamp: DateTime.now(),
        version: task.version,
        actorRole: 'Project Owner',
        note: 'Task evidence formally accepted by Owner.',
        status: 'Accepted',
        isOwnerAction: true,
      ),
    );

    return updated;
  }

  @override
  Future<ActiveTaskModel> flagTaskIssue({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required String issueNote,
    required String issueTitle,
  }) async {
    await _wait();
    if (issueTitle.trim().isEmpty) {
      throw ArgumentError('Issue title cannot be empty.');
    }
    if (issueNote.trim().isEmpty) {
      throw ArgumentError('Defect / issue note cannot be empty.');
    }
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);

    if (!task.publishedToOwner) {
      throw const ForbiddenException('Cannot flag issue on unpublished supervisor draft task.');
    }

    if (task.version != version) {
      throw ConflictException(
        'Stale revision conflict. Task evidence has been updated to Revision ${task.version}.',
      );
    }

    if (task.ownerAccepted || !task.isCompletedOnSite ||
        task.ownerIssueStatus == 'Open' || !task.isEligibleForDecision) {
      throw StateError('Task is not eligible for issue flagging.');
    }

    final updated = task.copyWith(
      status: 'FlaggedIssue',
      flaggedIssueReason: issueNote.trim(),
      ownerIssueNote: issueNote.trim(),
      ownerIssueStatus: 'Open',
      ownerAccepted: false,
      version: task.version + 1,
    );
    _storeUpdatedTask(projectId, project, milestone, updated);

    // Record issue in rectification history
    final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
    historyList.add(
      RectificationHistoryEntry(
        id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
        taskId: taskId,
        eventType: RectificationEventType.issueFlagged,
        timestamp: DateTime.now(),
        version: task.version,
        actorRole: 'Project Owner',
        note: '${issueTitle.trim()}: ${issueNote.trim()}',
        status: 'Open',
        isOwnerAction: true,
      ),
    );

    return updated;
  }

  @override
  Future<ActiveMilestoneModel> acceptMilestoneQuality({
    required String projectId,
    required String milestoneId,
  }) async {
    await _wait();
    final project = await getActiveProject(projectId);
    final isFixture = milestoneId == ActiveProjectFixture.eligibleMilestoneForSignOff.id;
    final milestone = isFixture
        ? ActiveProjectFixture.eligibleMilestoneForSignOff
        : _findMilestone(project, milestoneId);
    if (!milestone.isEligibleForQualitySignOff) {
      throw StateError(
        'Milestone is not eligible for quality sign-off. All published tasks must be accepted with 0 open issues.',
      );
    }
    final updated = milestone.copyWith(
      status: 'Accepted',
      acceptedDate: DateTime.now(),
      acceptedProgress: 1.0,
    );
    if (!isFixture) _storeUpdatedMilestone(projectId, project, updated);
    return updated;
  }

  @override
  Future<ActiveMilestoneModel> rejectMilestoneQuality({
    required String projectId,
    required String milestoneId,
    required String reason,
  }) async {
    await _wait();
    if (reason.trim().isEmpty) {
      throw ArgumentError('Rejection reason cannot be empty.');
    }
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final updated = milestone.copyWith(status: 'Blocked');
    _storeUpdatedMilestone(projectId, project, updated);
    return updated;
  }

  @override
  Future<List<RectificationHistoryEntry>> getTaskRectificationHistory({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) async {
    await _wait();
    // Verify access
    await getActiveProject(projectId);

    final entries = _rectificationHistory[taskId] ?? [];
    // Sort deterministically by timestamp ascending
    final sorted = List<RectificationHistoryEntry>.from(entries)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return sorted;
  }

  @override
  Future<List<PublishedEvidenceRevision>> getTaskEvidenceRevisions({
    required String projectId,
    required String milestoneId,
    required String taskId,
  }) async {
    await _wait();
    await getActiveProject(projectId);
    final revisions = _evidenceRevisions[taskId] ?? [];
    return List<PublishedEvidenceRevision>.from(revisions);
  }

  @override
  Future<List<PublishedRevisionNotification>> getRevisionNotifications(
    String projectId,
  ) async {
    await _wait();
    await getActiveProject(projectId);
    final notifs = _notifications[projectId] ?? [];

    // Deduplicate by ID
    final seen = <String>{};
    final deduplicated = <PublishedRevisionNotification>[];
    for (final notif in notifs) {
      if (seen.add(notif.id)) {
        deduplicated.add(notif);
      }
    }
    return deduplicated;
  }

  @override
  Future<PublishedRevisionNotification> markNotificationAsRead({
    required String projectId,
    required String notificationId,
  }) async {
    await _wait();
    await getActiveProject(projectId);
    final list = _notifications[projectId] ?? [];
    final index = list.indexWhere((n) => n.id == notificationId);
    if (index == -1) {
      throw NotFoundException('Notification "$notificationId" was not found.');
    }
    final updated = list[index].copyWith(
      isRead: true,
      readAt: DateTime.now(),
    );
    list[index] = updated;
    return updated;
  }

  @override
  Future<ActiveTaskModel> reinspectTaskWork({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required int version,
    required bool accept,
    String? furtherIssueNote,
  }) async {
    await _wait();
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);

    if (!task.publishedToOwner) {
      throw const ForbiddenException('Cannot reinspect unpublished supervisor draft task.');
    }

    // Stale version protection
    if (task.version != version) {
      throw ConflictException(
        'Stale revision conflict. The task has been updated to Revision ${task.version}. Please refresh to inspect the latest evidence.',
      );
    }

    if (accept) {
      // Idempotent protection
      if (task.ownerAccepted) {
        return task;
      }

      final updated = task.copyWith(
        ownerAccepted: true,
        ownerAcceptedAt: DateTime.now(),
        ownerIssueStatus: 'Resolved',
        status: 'Accepted',
        isEligibleForDecision: false,
        version: task.version + 1,
      );
      _storeUpdatedTask(projectId, project, milestone, updated);

      final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
      historyList.add(
        RectificationHistoryEntry(
          id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
          taskId: taskId,
          eventType: RectificationEventType.accepted,
          timestamp: DateTime.now(),
          version: task.version,
          actorRole: 'Project Owner',
          note: 'Corrected work accepted after owner reinspection.',
          status: 'Accepted',
          isOwnerAction: true,
        ),
      );

      return updated;
    } else {
      if (furtherIssueNote == null || furtherIssueNote.trim().isEmpty) {
        throw ArgumentError('A non-empty defect note is required to flag further issues.');
      }

      final updated = task.copyWith(
        status: 'FlaggedIssue',
        ownerIssueStatus: 'Open',
        ownerIssueNote: furtherIssueNote.trim(),
        ownerAccepted: false,
        isEligibleForDecision: true,
        version: task.version + 1,
      );
      _storeUpdatedTask(projectId, project, milestone, updated);

      final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
      historyList.add(
        RectificationHistoryEntry(
          id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
          taskId: taskId,
          eventType: RectificationEventType.furtherIssueFlagged,
          timestamp: DateTime.now(),
          version: task.version,
          actorRole: 'Project Owner',
          note: furtherIssueNote.trim(),
          status: 'Open',
          isOwnerAction: true,
        ),
      );

      return updated;
    }
  }

  @override
  Future<void> simulatePmRepublishRevision({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required List<String> newPhotoUrls,
    required String rectificationSummary,
  }) async {
    await _wait();
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);

    final newVersion = task.version + 1;
    final updated = task.copyWith(
      version: newVersion,
      verificationPhotos: newPhotoUrls,
      ownerIssueStatus: 'Rectified',
      status: 'ReinspectionRequired',
      isEligibleForDecision: true,
      ownerAccepted: false,
      completionNote: rectificationSummary,
    );
    _storeUpdatedTask(projectId, project, milestone, updated);

    // Append to history
    final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
    historyList.add(
      RectificationHistoryEntry(
        id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
        taskId: taskId,
        eventType: RectificationEventType.republished,
        timestamp: DateTime.now(),
        version: newVersion,
        actorRole: 'Contractor PM',
        note: rectificationSummary,
        photoUrls: newPhotoUrls,
        status: 'Rectified',
      ),
    );

    // Append to evidence revisions
    final revList = _evidenceRevisions.putIfAbsent(taskId, () => []);
    revList.add(
      PublishedEvidenceRevision(
        id: 'rev-$taskId-$newVersion',
        taskId: taskId,
        revisionNumber: newVersion,
        publishedAt: DateTime.now(),
        publishedBy: 'Contractor PM',
        description: rectificationSummary,
        photoUrls: newPhotoUrls,
        status: 'CurrentPublished',
        isCurrent: true,
      ),
    );

    // Deliver published revision notification
    final notifList = _notifications.putIfAbsent(projectId, () => []);
    notifList.insert(
      0,
      PublishedRevisionNotification(
        id: 'notif-$taskId-$newVersion',
        projectId: projectId,
        milestoneId: milestoneId,
        taskId: taskId,
        revisionNumber: newVersion,
        title: 'New Evidence Published (v$newVersion)',
        message: 'Contractor PM published rectified evidence for "${task.title}": $rectificationSummary',
        createdAt: DateTime.now(),
        isRead: false,
        milestoneTitle: milestone.title,
        taskTitle: task.title,
      ),
    );
  }

  @override
  Future<void> simulatePmReturnedCorrection({
    required String projectId,
    required String milestoneId,
    required String taskId,
    required String returnReason,
  }) async {
    await _wait();
    final project = await getActiveProject(projectId);
    final milestone = _findMilestone(project, milestoneId);
    final task = _findTask(milestone, taskId);

    final updated = task.copyWith(
      ownerIssueStatus: 'Returned',
      status: 'ReturnedCorrection',
      isEligibleForDecision: false,
    );
    _storeUpdatedTask(projectId, project, milestone, updated);

    final historyList = _rectificationHistory.putIfAbsent(taskId, () => []);
    historyList.add(
      RectificationHistoryEntry(
        id: 'hist-$taskId-${DateTime.now().millisecondsSinceEpoch}',
        taskId: taskId,
        eventType: RectificationEventType.returnedForCorrection,
        timestamp: DateTime.now(),
        version: task.version,
        actorRole: 'Contractor PM',
        note: returnReason,
        status: 'ReturnedForRework',
      ),
    );
  }

  ActiveMilestoneModel _findMilestone(ActiveProjectModel project, String id) {
    for (final milestone in project.milestones) {
      if (milestone.id == id) return milestone;
    }
    throw NotFoundException('Milestone "$id" was not found.');
  }

  ActiveTaskModel _findTask(ActiveMilestoneModel milestone, String id) {
    for (final task in milestone.tasks) {
      if (task.id == id) return task;
    }
    throw NotFoundException('Task "$id" was not found.');
  }

  void _storeUpdatedTask(
    String projectId,
    ActiveProjectModel project,
    ActiveMilestoneModel milestone,
    ActiveTaskModel task,
  ) {
    final updated = milestone.copyWith(
      tasks: milestone.tasks.map((t) => t.id == task.id ? task : t).toList(),
    );
    _storeUpdatedMilestone(projectId, project, updated);
  }

  void _storeUpdatedMilestone(
    String projectId,
    ActiveProjectModel project,
    ActiveMilestoneModel milestone,
  ) {
    _projects[projectId] = project.copyWith(
      milestones: project.milestones
          .map((m) => m.id == milestone.id ? milestone : m)
          .toList(),
    );
  }

  @override
  Future<List<ProjectDocument>> getProjectDocuments(
    String projectId, {
    String? category,
  }) async {
    await _wait();
    await getActiveProject(projectId);

    final docs = _documents[projectId] ??
        (projectId == 'default-project' ? _documents['proj-colombo-residence-01'] : null) ??
        [];

    // Exclude private PM drafts from Owner results
    final publishedDocs = docs.where((d) => d.publishedToOwner).toList();

    if (category == null || category.trim().isEmpty || category.toLowerCase() == 'all') {
      return publishedDocs;
    }

    return publishedDocs
        .where((d) => d.category.toLowerCase() == category.trim().toLowerCase())
        .toList();
  }

  @override
  Future<ProjectDocument> getDocumentDetail(
    String projectId,
    String documentId,
  ) async {
    await _wait();
    await getActiveProject(projectId);

    final docs = _documents[projectId] ??
        (projectId == 'default-project' ? _documents['proj-colombo-residence-01'] : null) ??
        [];

    final doc = docs.cast<ProjectDocument?>().firstWhere(
          (d) => d?.id == documentId,
          orElse: () => null,
        );

    if (doc == null) {
      throw NotFoundException('Document "$documentId" not found in project "$projectId".');
    }

    if (!doc.publishedToOwner) {
      throw const ForbiddenException('Document is an internal private draft not published to Owner.');
    }

    return doc;
  }

  @override
  Future<List<DocumentRevision>> getDocumentRevisions(
    String projectId,
    String documentId,
  ) async {
    await _wait();
    await getDocumentDetail(projectId, documentId);

    final revisions = _documentRevisions[documentId] ?? [];
    // Hide unpublished draft revisions from Owner view!
    return revisions.where((r) => r.publishedToOwner).toList();
  }

  @override
  Future<List<DocumentComment>> getDocumentComments(
    String projectId,
    String documentId,
  ) async {
    await _wait();
    await getDocumentDetail(projectId, documentId);

    return List<DocumentComment>.from(_documentComments[documentId] ?? []);
  }

  @override
  Future<DocumentComment> submitDocumentComment({
    required String projectId,
    required String documentId,
    required String comment,
    int? revisionNumber,
  }) async {
    await _wait();
    final doc = await getDocumentDetail(projectId, documentId);

    final trimmed = comment.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Comment cannot be empty.');
    }

    final newComment = DocumentComment(
      id: 'cm-${DateTime.now().millisecondsSinceEpoch}',
      documentId: documentId,
      revisionNumber: revisionNumber ?? doc.currentRevisionNumber,
      authorName: 'Project Owner',
      authorRole: 'Project Owner',
      comment: trimmed,
      createdAt: DateTime.now(),
      isOwner: true,
    );

    final commentsList = _documentComments.putIfAbsent(documentId, () => []);
    commentsList.add(newComment);

    final docs = _documents[projectId] ?? _documents['proj-colombo-residence-01'] ?? [];
    final docIndex = docs.indexWhere((d) => d.id == documentId);
    if (docIndex != -1) {
      docs[docIndex] = docs[docIndex].copyWith(
        commentCount: docs[docIndex].commentCount + 1,
      );
    }

    return newComment;
  }

  @override
  Future<ProjectDocument> acknowledgeDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
  }) async {
    await _wait();
    final doc = await getDocumentDetail(projectId, documentId);

    if (doc.currentRevisionNumber != revisionNumber) {
      throw ConflictException(
        'Cannot acknowledge stale revision $revisionNumber. The document is currently at revision ${doc.currentVersionLabel} (rev ${doc.currentRevisionNumber}). Please refresh and review latest sheet.',
      );
    }

    if (doc.isAcknowledged && doc.acknowledgedRevisionNumber == revisionNumber) {
      return doc;
    }

    final updatedDoc = doc.copyWith(
      isAcknowledged: true,
      acknowledgedAt: DateTime.now(),
      acknowledgedBy: 'Project Owner',
      acknowledgedRevisionNumber: revisionNumber,
      requiresAcknowledgment: false,
    );

    final docs = _documents[projectId] ?? _documents['proj-colombo-residence-01'] ?? [];
    final docIdx = docs.indexWhere((d) => d.id == documentId);
    if (docIdx != -1) {
      docs[docIdx] = updatedDoc;
    }

    final revisions = _documentRevisions[documentId];
    if (revisions != null) {
      final revIdx = revisions.indexWhere((r) => r.revisionNumber == revisionNumber);
      if (revIdx != -1) {
        revisions[revIdx] = revisions[revIdx].copyWith(
          isAcknowledged: true,
          acknowledgedAt: DateTime.now(),
          requiresAcknowledgment: false,
        );
      }
    }

    return updatedDoc;
  }

  @override
  Future<String> downloadDocumentRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
    String? targetDirectoryPath,
  }) async {
    await _wait();
    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('Project access denied.');
    }
    final doc = await getDocumentDetail(projectId, documentId);

    if (!doc.isDownloadPermitted) {
      throw const ForbiddenException('Download is not permitted for this document.');
    }

    final revisions = _documentRevisions[documentId] ?? [];
    final rev = revisions.firstWhere(
      (r) => r.revisionNumber == revisionNumber,
      orElse: () => throw NotFoundException('Document revision $revisionNumber not found.'),
    );

    if (rev.status == 'Withdrawn' || doc.status == 'Withdrawn') {
      throw const ConflictException('Cannot download a withdrawn document revision.');
    }

    final bytes = rev.fileContentBytes ??
        doc.fileContentBytes ??
        (doc.fileType.toUpperCase() == 'PDF'
            ? [0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34, 0x0A, 0x25, 0xD0, 0xD4, 0xC5, 0xD8, 0x0A]
            : [0x42, 0x55, 0x49, 0x4C, 0x44, 0x5A, 0x59, 0x4E, 0x43]);

    final dirPath = targetDirectoryPath ?? '${Directory.systemTemp.path}/BuildZync/Downloads';
    final targetDir = Directory(dirPath);
    if (!targetDir.existsSync()) {
      targetDir.createSync(recursive: true);
    }

    final fileName = '${doc.documentCode}_rev$revisionNumber.${doc.fileType.toLowerCase()}';
    final targetFile = File('${targetDir.path}/$fileName');
    targetFile.writeAsBytesSync(bytes, flush: true);

    if (!targetFile.existsSync() || targetFile.lengthSync() == 0) {
      throw Exception('Failed to write downloaded document bytes to disk.');
    }

    return targetFile.path;
  }

  @override
  Future<void> simulatePmPublishNewRevision({
    required String projectId,
    required String documentId,
    required int newRevisionNumber,
    required String newVersionLabel,
    required String revisionNotes,
    bool requiresAcknowledgment = true,
  }) async {
    await _wait();
    final doc = await getDocumentDetail(projectId, documentId);

    final revisions = _documentRevisions.putIfAbsent(documentId, () => []);
    for (int i = 0; i < revisions.length; i++) {
      if (revisions[i].isCurrent) {
        revisions[i] = revisions[i].copyWith(
          isCurrent: false,
          status: 'Superseded',
        );
      }
    }

    final newRev = DocumentRevision(
      id: 'rev-$documentId-$newRevisionNumber',
      documentId: documentId,
      revisionNumber: newRevisionNumber,
      versionLabel: newVersionLabel,
      publishedAt: DateTime.now(),
      publishedBy: 'Contractor PM',
      revisionNotes: revisionNotes,
      status: 'CurrentPublished',
      publishedToOwner: true,
      isCurrent: true,
      requiresAcknowledgment: requiresAcknowledgment,
      isAcknowledged: false,
      previewAssetPath: doc.previewAssetPath,
      previewType: doc.previewType,
    );
    revisions.add(newRev);

    final updatedDoc = doc.copyWith(
      currentRevisionNumber: newRevisionNumber,
      currentVersionLabel: newVersionLabel,
      status: 'CurrentPublished',
      requiresAcknowledgment: requiresAcknowledgment,
      isAcknowledged: false,
      acknowledgedAt: null,
      acknowledgedBy: null,
      acknowledgedRevisionNumber: null,
      publishedAt: DateTime.now(),
    );

    final docs = _documents[projectId] ?? _documents['proj-colombo-residence-01'] ?? [];
    final docIdx = docs.indexWhere((d) => d.id == documentId);
    if (docIdx != -1) {
      docs[docIdx] = updatedDoc;
    }
  }

  @override
  Future<void> simulatePmWithdrawRevision({
    required String projectId,
    required String documentId,
    required int revisionNumber,
    required String reason,
  }) async {
    await _wait();
    final doc = await getDocumentDetail(projectId, documentId);

    final revisions = _documentRevisions[documentId] ?? [];
    final revIdx = revisions.indexWhere((r) => r.revisionNumber == revisionNumber);
    if (revIdx != -1) {
      revisions[revIdx] = revisions[revIdx].copyWith(
        status: 'Withdrawn',
        revisionNotes: '${revisions[revIdx].revisionNotes} [Withdrawn: $reason]',
      );
    }

    if (doc.currentRevisionNumber == revisionNumber) {
      final updatedDoc = doc.copyWith(status: 'Withdrawn');
      final docs = _documents[projectId] ?? _documents['proj-colombo-residence-01'] ?? [];
      final docIdx = docs.indexWhere((d) => d.id == documentId);
      if (docIdx != -1) {
        docs[docIdx] = updatedDoc;
      }
    }
  }

  // ==========================================
  // M6-11: OWNER FINANCE & CLAIMS OPERATIONS
  // ==========================================

  @override
  Future<OwnerFinanceSummary> getFinanceSummary(String projectId) async {
    await _wait();
    if (projectId == 'network-error-project') {
      throw const NetworkException('Simulated network failure.');
    }
    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('Project finance access denied.');
    }

    final baseline = _baselineContracts[projectId] ??
        _baselineContracts['proj-colombo-residence-01'] ??
        3450000000;
    final variations = _approvedVariations[projectId] ??
        _approvedVariations['proj-colombo-residence-01'] ??
        0;
    final unforeseen = _approvedUnforeseen[projectId] ??
        _approvedUnforeseen['proj-colombo-residence-01'] ??
        0;

    final payments = _paymentRecords[projectId] ??
        _paymentRecords['proj-colombo-residence-01'] ??
        [];

    final verifiedPaid = payments
        .where((p) => p.contractorAcknowledged)
        .fold<int>(
          0,
          (sum, p) => sum + (p.amountAcknowledgedCents ?? p.amountSentCents),
        );

    final paymentSentPending = payments
        .where((p) => !p.contractorAcknowledged)
        .fold<int>(0, (sum, p) => sum + p.amountSentCents);

    return OwnerFinanceSummary(
      projectId: projectId,
      baselineContractCents: baseline,
      approvedVariationsCents: variations,
      approvedUnforeseenCents: unforeseen,
      verifiedPaidTotalCents: verifiedPaid,
      paymentSentPendingCents: paymentSentPending,
      materialAdvanceTotalCents: 0,
      materialAdvanceAllocatedCents: 0,
    );
  }

  @override
  Future<List<ProjectClaim>> getProjectClaims(
    String projectId, {
    ClaimStatus? statusFilter,
  }) async {
    await _wait();
    if (projectId == 'network-error-project') {
      throw const NetworkException('Simulated network failure.');
    }
    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('Project claims access denied.');
    }

    final claims = _claims[projectId] ??
        _claims['proj-colombo-residence-01'] ??
        [];

    // Exclude contractor-private drafts from Owner visibility
    final ownerVisible = claims.where(
      (c) =>
          !c.id.startsWith('claim-draft') &&
          !c.claimNumber.toUpperCase().contains('DRAFT'),
    );

    if (statusFilter != null) {
      return ownerVisible.where((c) => c.status == statusFilter).toList();
    }
    return ownerVisible.toList();
  }

  @override
  Future<ProjectClaim> getClaimDetail(
    String projectId,
    String claimId,
  ) async {
    await _wait();
    if (projectId == 'network-error-project') {
      throw const NetworkException('Simulated network failure.');
    }
    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('Project claims access denied.');
    }

    final claims = _claims[projectId] ??
        _claims['proj-colombo-residence-01'] ??
        [];

    final match = claims.firstWhere(
      (c) =>
          c.id == claimId &&
          !c.id.startsWith('claim-draft') &&
          !c.claimNumber.toUpperCase().contains('DRAFT'),
      orElse: () => throw NotFoundException('Milestone claim $claimId not found.'),
    );

    return match;
  }

  @override
  Future<ProjectClaim> approveClaim({
    required String projectId,
    required String claimId,
    required int version,
  }) async {
    await _wait();
    final claim = await getClaimDetail(projectId, claimId);

    if (claim.version != version) {
      throw ConflictException(
        'Claim version conflict. Expected version $version but found ${claim.version}. Please refresh.',
      );
    }

    if (claim.status != ClaimStatus.submitted &&
        claim.status != ClaimStatus.clarificationRequested) {
      throw StateError(
        'Cannot approve claim in status ${claim.status.displayName}.',
      );
    }

    final updated = claim.copyWith(
      status: ClaimStatus.approved,
      version: version + 1,
      decidedAt: DateTime.now(),
    );

    final claims = _claims[projectId] ?? _claims['proj-colombo-residence-01'] ?? [];
    final idx = claims.indexWhere((c) => c.id == claimId);
    if (idx != -1) {
      claims[idx] = updated;
    }

    return updated;
  }

  @override
  Future<ProjectClaim> rejectClaim({
    required String projectId,
    required String claimId,
    required int version,
    required String reason,
  }) async {
    await _wait();
    if (reason.trim().isEmpty) {
      throw ArgumentError(
        'Rejection reason is mandatory and cannot be empty.',
      );
    }

    final claim = await getClaimDetail(projectId, claimId);

    if (claim.version != version) {
      throw ConflictException(
        'Claim version conflict. Expected version $version but found ${claim.version}. Please refresh.',
      );
    }

    if (claim.status != ClaimStatus.submitted &&
        claim.status != ClaimStatus.clarificationRequested) {
      throw StateError(
        'Cannot reject claim in status ${claim.status.displayName}.',
      );
    }

    final updated = claim.copyWith(
      status: ClaimStatus.rejected,
      rejectionReason: reason.trim(),
      version: version + 1,
      decidedAt: DateTime.now(),
    );

    final claims = _claims[projectId] ?? _claims['proj-colombo-residence-01'] ?? [];
    final idx = claims.indexWhere((c) => c.id == claimId);
    if (idx != -1) {
      claims[idx] = updated;
    }

    return updated;
  }

  @override
  Future<ExternalPaymentRecord> recordExternalPaymentSent({
    required String projectId,
    required String claimId,
    required int amountSentCents,
    required String paymentMethod,
    required String referenceNumber,
    String? receiptDocumentName,
    String? receiptAssetPath,
  }) async {
    await _wait();
    if (amountSentCents <= 0) {
      throw ArgumentError('Payment amount must be greater than zero.');
    }

    final cleanRef = referenceNumber.trim();
    if (cleanRef.isEmpty) {
      throw ArgumentError('Bank transfer reference number is required.');
    }

    final claim = await getClaimDetail(projectId, claimId);
    if (claim.status != ClaimStatus.approved &&
        claim.status != ClaimStatus.paidSent) {
      throw StateError(
        'Cannot record external payment for claim in status ${claim.status.displayName}.',
      );
    }

    final payments = _paymentRecords.putIfAbsent(
      projectId,
      () => List.from(_paymentRecords['proj-colombo-residence-01'] ?? []),
    );

    // Idempotency / duplicate reference guard
    final isDuplicate = payments.any(
      (p) => p.referenceNumber.trim().toLowerCase() == cleanRef.toLowerCase(),
    );
    if (isDuplicate) {
      throw ConflictException(
        'A payment record with reference "$cleanRef" has already been logged for this project.',
      );
    }

    final newRecord = ExternalPaymentRecord(
      id: 'pay-${DateTime.now().millisecondsSinceEpoch}',
      projectId: projectId,
      claimId: claimId,
      claimTitle: claim.milestoneTitle,
      amountSentCents: amountSentCents,
      dateSent: DateTime.now(),
      paymentMethod: paymentMethod,
      referenceNumber: cleanRef,
      receiptDocumentName: receiptDocumentName,
      receiptAssetPath: receiptAssetPath,
      contractorAcknowledged: false, // Invariant: proof upload is NOT verified paid!
    );

    payments.insert(0, newRecord);

    // Update claim status to paidSent
    final claims = _claims[projectId] ?? _claims['proj-colombo-residence-01'] ?? [];
    final idx = claims.indexWhere((c) => c.id == claimId);
    if (idx != -1) {
      claims[idx] = claims[idx].copyWith(
        status: ClaimStatus.paidSent,
        version: claims[idx].version + 1,
      );
    }

    return newRecord;
  }

  @override
  Future<List<ExternalPaymentRecord>> getPaymentHistory(
    String projectId, {
    String? claimId,
  }) async {
    await _wait();
    if (projectId == 'network-error-project') {
      throw const NetworkException('Simulated network failure.');
    }
    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('Project payments access denied.');
    }

    final payments = _paymentRecords[projectId] ??
        _paymentRecords['proj-colombo-residence-01'] ??
        [];

    if (claimId != null) {
      return payments.where((p) => p.claimId == claimId).toList();
    }
    return List.unmodifiable(payments);
  }

  @override
  Future<void> simulatePmVerifyBankPayment({
    required String projectId,
    required String paymentRecordId,
    required int verifiedAmountCents,
    String? receiptNumber,
  }) async {
    await _wait();
    final payments = _paymentRecords[projectId] ??
        _paymentRecords['proj-colombo-residence-01'] ??
        [];

    final idx = payments.indexWhere((p) => p.id == paymentRecordId);
    if (idx == -1) {
      throw NotFoundException('Payment record $paymentRecordId not found.');
    }

    final target = payments[idx];
    final updated = target.copyWith(
      contractorAcknowledged: true,
      amountAcknowledgedCents: verifiedAmountCents,
      acknowledgedAt: DateTime.now(),
      officialReceiptNumber: receiptNumber ??
          'REC-${DateTime.now().millisecondsSinceEpoch % 100000}',
    );
    payments[idx] = updated;

    // Advance linked claim to paidAcknowledged (Reconciled)
    final claims = _claims[projectId] ?? _claims['proj-colombo-residence-01'] ?? [];
    final cIdx = claims.indexWhere((c) => c.id == target.claimId);
    if (cIdx != -1) {
      claims[cIdx] = claims[cIdx].copyWith(
        status: ClaimStatus.paidAcknowledged,
        version: claims[cIdx].version + 1,
      );
    }
  }

  // ==========================================
  // M6-14: SCOPE VARIATIONS & CONTRACT IMPACT
  // ==========================================

  @override
  Future<List<ProjectVariation>> getProjectVariations(
    String projectId, {
    VariationStatus? statusFilter,
  }) async {
    await _wait();
    if (projectId == 'network-error-project') {
      throw const NetworkException('Simulated network failure.');
    }
    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('Project variations access denied.');
    }

    final list = _variations[projectId] ??
        _variations['proj-colombo-residence-01'] ??
        [];

    // Exclude internal contractor drafts from Owner view
    final ownerVisible = list.where((v) =>
        !v.id.startsWith('var-draft') && v.variationNumber != 'VAR-DRAFT');

    if (statusFilter != null) {
      return List.unmodifiable(
          ownerVisible.where((v) => v.status == statusFilter).toList());
    }
    return List.unmodifiable(ownerVisible.toList());
  }

  @override
  Future<ProjectVariation> getVariationDetail(
    String projectId,
    String variationId,
  ) async {
    await _wait();
    if (projectId == 'network-error-project') {
      throw const NetworkException('Simulated network failure.');
    }
    if (projectId == 'unauthorized-project-403') {
      throw const ForbiddenException('Project variations access denied.');
    }

    final list = _variations[projectId] ??
        _variations['proj-colombo-residence-01'] ??
        [];

    final idx = list.indexWhere((v) => v.id == variationId);
    if (idx == -1) {
      throw NotFoundException('Variation "$variationId" not found.');
    }

    final item = list[idx];
    if (item.id.startsWith('var-draft') || item.variationNumber == 'VAR-DRAFT') {
      throw const ForbiddenException('Internal contractor draft is not accessible.');
    }

    return item;
  }

  @override
  Future<ProjectVariation> submitScopeChangeRequest({
    required String projectId,
    required String title,
    required String workItem,
    required String description,
    required String reason,
    int? estimatedCostCents,
    int? estimatedDays,
    String? originalScope,
    String? proposedScope,
    String? supportingAttachmentName,
    String? supportingAttachmentPath,
  }) async {
    await _wait();
    if (title.trim().isEmpty) {
      throw ArgumentError('Variation title cannot be empty.');
    }
    if (workItem.trim().isEmpty) {
      throw ArgumentError('Work item / trade cannot be empty.');
    }
    if (description.trim().isEmpty) {
      throw ArgumentError('Description cannot be empty.');
    }
    if (reason.trim().isEmpty) {
      throw ArgumentError('Reason for variation request is mandatory.');
    }

    final list = _variations.putIfAbsent(projectId, () {
      final seed = _variations['proj-colombo-residence-01'] ?? [];
      return List<ProjectVariation>.from(seed);
    });

    final nextNumber = list.length + 1;
    final variationNumber = 'VAR-${nextNumber.toString().padLeft(3, '0')}';
    final id = 'var-${DateTime.now().millisecondsSinceEpoch}';

    final variation = ProjectVariation(
      id: id,
      projectId: projectId,
      variationNumber: variationNumber,
      title: title.trim(),
      workItem: workItem.trim(),
      description: description.trim(),
      reason: reason.trim(),
      initiator: VariationInitiator.owner,
      status: VariationStatus.proposed,
      version: 1,
      createdAt: DateTime.now(),
      assessedCostImpactCents: estimatedCostCents,
      assessedScheduleDays: estimatedDays,
      originalScope: originalScope?.trim(),
      proposedScope: proposedScope?.trim(),
      supportingAttachmentName: supportingAttachmentName,
      supportingAttachmentPath: supportingAttachmentPath,
      appliedToContract: false,
    );

    list.add(variation);
    return variation;
  }

  @override
  Future<ProjectVariation> approveVariation({
    required String projectId,
    required String variationId,
    required int version,
  }) async {
    await _wait();
    final list = _variations[projectId] ??
        _variations['proj-colombo-residence-01'] ??
        [];

    final idx = list.indexWhere((v) => v.id == variationId);
    if (idx == -1) {
      throw NotFoundException('Variation "$variationId" not found.');
    }

    final target = list[idx];

    // Optimistic concurrency version check
    if (target.version != version) {
      throw ConflictException(
        'Stale variation version $version. Current version is ${target.version}. Please refresh.',
      );
    }

    // At-most-once contract baseline posting invariant
    if (target.appliedToContract || target.status == VariationStatus.approved) {
      throw StateError(
        'Variation "$variationId" has already been approved and applied to contract.',
      );
    }

    if (target.status != VariationStatus.assessed) {
      throw StateError(
        'Only formally assessed variations can be approved by Owner. Current status: ${target.status.name}.',
      );
    }

    final updated = target.copyWith(
      status: VariationStatus.approved,
      appliedToContract: true,
      decidedAt: DateTime.now(),
      version: target.version + 1,
    );
    list[idx] = updated;

    // Mutate project financial baseline with exact approved variation amount
    final costImpact = target.assessedCostImpactCents ?? 0;
    final currentVariations = _approvedVariations[projectId] ??
        _approvedVariations['proj-colombo-residence-01'] ??
        0;
    _approvedVariations[projectId] = currentVariations + costImpact;

    return updated;
  }

  @override
  Future<ProjectVariation> rejectVariation({
    required String projectId,
    required String variationId,
    required int version,
    required String reason,
  }) async {
    await _wait();
    if (reason.trim().isEmpty) {
      throw ArgumentError('Rejection reason is mandatory and cannot be empty.');
    }

    final list = _variations[projectId] ??
        _variations['proj-colombo-residence-01'] ??
        [];

    final idx = list.indexWhere((v) => v.id == variationId);
    if (idx == -1) {
      throw NotFoundException('Variation "$variationId" not found.');
    }

    final target = list[idx];

    // Optimistic concurrency check
    if (target.version != version) {
      throw ConflictException(
        'Stale variation version $version. Current version is ${target.version}. Please refresh.',
      );
    }

    if (target.appliedToContract) {
      throw StateError('Cannot reject an already approved and applied variation.');
    }

    final updated = target.copyWith(
      status: VariationStatus.rejected,
      rejectionReason: reason.trim(),
      decidedAt: DateTime.now(),
      version: target.version + 1,
    );
    list[idx] = updated;
    return updated;
  }

  @override
  Future<ProjectVariation> requestVariationClarification({
    required String projectId,
    required String variationId,
    required int version,
    required String clarificationNote,
  }) async {
    await _wait();
    if (clarificationNote.trim().isEmpty) {
      throw ArgumentError('Clarification note cannot be empty.');
    }

    final list = _variations[projectId] ??
        _variations['proj-colombo-residence-01'] ??
        [];

    final idx = list.indexWhere((v) => v.id == variationId);
    if (idx == -1) {
      throw NotFoundException('Variation "$variationId" not found.');
    }

    final target = list[idx];

    if (target.version != version) {
      throw ConflictException(
        'Stale variation version $version. Current version is ${target.version}. Please refresh.',
      );
    }

    if (target.appliedToContract) {
      throw StateError('Cannot request clarification on an approved variation.');
    }

    final updated = target.copyWith(
      status: VariationStatus.clarificationRequested,
      ownerClarificationNotes: clarificationNote.trim(),
      version: target.version + 1,
    );
    list[idx] = updated;
    return updated;
  }

  @override
  Future<ProjectVariation> withdrawVariationRequest({
    required String projectId,
    required String variationId,
    required int version,
  }) async {
    await _wait();
    final list = _variations[projectId] ??
        _variations['proj-colombo-residence-01'] ??
        [];

    final idx = list.indexWhere((v) => v.id == variationId);
    if (idx == -1) {
      throw NotFoundException('Variation "$variationId" not found.');
    }

    final target = list[idx];

    if (target.version != version) {
      throw ConflictException(
        'Stale variation version $version. Current version is ${target.version}. Please refresh.',
      );
    }

    if (!target.isOwnerWithdrawable) {
      throw StateError(
        'Only open Owner-initiated variations in proposed or clarificationRequested status can be withdrawn.',
      );
    }

    final updated = target.copyWith(
      status: VariationStatus.withdrawn,
      version: target.version + 1,
    );
    list[idx] = updated;
    return updated;
  }

  @override
  Future<ContractImpactProjection> getContractImpactProjection(
    String projectId, {
    String? variationId,
  }) async {
    await _wait();
    final baseline = _baselineContracts[projectId] ??
        _baselineContracts['proj-colombo-residence-01'] ??
        3450000000;

    final list = _variations[projectId] ??
        _variations['proj-colombo-residence-01'] ??
        [];

    // Calculate sum of already approved variations applied to contract
    final alreadyApprovedAdjustmentsCents = list
        .where((v) => v.appliedToContract)
        .fold<int>(0, (sum, v) => sum + (v.assessedCostImpactCents ?? 0));

    final alreadyApprovedDays = list
        .where((v) => v.appliedToContract)
        .fold<int>(0, (sum, v) => sum + (v.assessedScheduleDays ?? 0));

    final currentApprovedTotalCents =
        baseline + alreadyApprovedAdjustmentsCents;
    final currentDurationDays = 180 + alreadyApprovedDays;

    int proposedCostImpactCents = 0;
    int proposedScheduleDays = 0;

    if (variationId != null) {
      final idx = list.indexWhere((v) => v.id == variationId);
      if (idx != -1) {
        final v = list[idx];
        if (!v.appliedToContract) {
          proposedCostImpactCents = v.assessedCostImpactCents ?? 0;
          proposedScheduleDays = v.assessedScheduleDays ?? 0;
        }
      }
    }

    final projectedTotalCents =
        currentApprovedTotalCents + proposedCostImpactCents;
    final projectedDurationDays =
        currentDurationDays + proposedScheduleDays;

    return ContractImpactProjection(
      originalContractCents: baseline,
      alreadyApprovedAdjustmentsCents: alreadyApprovedAdjustmentsCents,
      currentApprovedTotalCents: currentApprovedTotalCents,
      proposedCostImpactCents: proposedCostImpactCents,
      projectedTotalCents: projectedTotalCents,
      currentDurationDays: currentDurationDays,
      proposedScheduleDays: proposedScheduleDays,
      projectedDurationDays: projectedDurationDays,
    );
  }

  @override
  Future<void> simulatePmAssessVariation({
    required String projectId,
    required String variationId,
    required int costImpactCents,
    required int scheduleDays,
    required String contractorNotes,
    int? newVersion,
  }) async {
    await _wait();
    final list = _variations[projectId] ??
        _variations['proj-colombo-residence-01'] ??
        [];

    final idx = list.indexWhere((v) => v.id == variationId);
    if (idx == -1) {
      throw NotFoundException('Variation "$variationId" not found.');
    }

    final target = list[idx];
    list[idx] = target.copyWith(
      status: VariationStatus.assessed,
      assessedCostImpactCents: costImpactCents,
      assessedScheduleDays: scheduleDays,
      contractorNotes: contractorNotes,
      assessedAt: DateTime.now(),
      version: newVersion ?? (target.version + 1),
    );
  }
}

