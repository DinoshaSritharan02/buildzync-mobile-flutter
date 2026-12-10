import 'dart:io';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/active_project_models.dart';
import 'active_project_fixture.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/document_comment.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/document_revision.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/external_payment_record.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/owner_finance_summary.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_claim.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_document.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/published_evidence_revision.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/published_revision_notification.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/rectification_history_entry.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_variation.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/app_notification_item.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/owner_decision_item.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_chat_message.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/project_chat_thread.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/digital_handover_package.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/repositories/i_workspace_repository.dart';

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
  final Map<String, List<OwnerDecisionItem>> _decisions = {};
  final Map<String, ProjectChatThread> _threads = {};
  final Map<String, List<ProjectChatMessage>> _messages = {};
  final List<AppNotificationItem> _appNotifications = [];
  final Set<String> _sentMessageIdempotencyKeys = {};
  final Map<String, DigitalHandoverPackage> _handovers = {};
  final Map<String, List<HandoverHistoryEvent>> _handoverHistory = {};
  final Set<String> _handoverIdempotencyKeys = {};
  final Set<String> _revokedProjects = {};
  final Set<String> _authorizedProjectsForOwner = {
    'colombo-villa-active',
    'proj-colombo-residence-01',
    'default-project',
    'unconfirmed-project',
    'proj-incomplete-01',
    'proj-returned-01',
    'proj-revised-01',
    'proj-completed-01',
    'proj-draft-01',
  };
  final Map<String, int> _baselineContracts = {};
  final Map<String, int> _approvedVariations = {};
  final Map<String, int> _approvedUnforeseen = {};

  MockWorkspaceRepository({
    this.simulatedDelay = Duration.zero,
    Map<String, ActiveProjectModel>? initialProjects,
    Set<String>? authorizedProjects,
  }) : _projects = {
          if (initialProjects == null)
            ActiveProjectFixture.colomboVilla.id: ActiveProjectFixture.colomboVilla,
          ...?initialProjects,
        } {
    if (initialProjects != null) {
      _authorizedProjectsForOwner.addAll(initialProjects.keys);
    }
    if (authorizedProjects != null) {
      _authorizedProjectsForOwner.addAll(authorizedProjects);
    }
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

    // ==========================================
    // M6-18: SEED MATERIAL & FINISH DECISIONS
    // ==========================================
    _decisions[colomboId] = [
      OwnerDecisionItem(
        id: 'dec-01',
        projectId: colomboId,
        title: 'Master Bathroom Floor & Wall Tiles Package',
        workItem: 'Tiling & Wet Area Finishes',
        category: 'Tiles',
        decisionType: DecisionType.curatedFinishPackage,
        status: DecisionStatus.pending,
        version: 1,
        dueDate: DateTime.now().add(const Duration(days: 3)),
        createdAt: DateTime(2026, 2, 15, 10, 0),
        contractorContext:
            'Four curated options submitted based on approved architectural palette. Allowance in contract is LKR 7,000/sqm.',
        options: const [
          DecisionOption(
            id: 'opt-01',
            name: 'Italian Statuario Glazed Porcelain (600x600mm)',
            brand: 'Marazzi Italy',
            details: 'Rectified edge, R10 slip resistance, anti-stain nano seal finish.',
            unitPriceCents: 850000, // LKR 8,500.00
            costVarianceCents: 150000, // + LKR 1,500.00
            isRecommended: true,
            imageUrl: 'assets/images/tile_statuario.jpg',
            specificationSheetName: 'marazzi_statuario_spec.pdf',
          ),
          DecisionOption(
            id: 'opt-02',
            name: 'Spanish Concrete Light Grey Matte Porcelain (600x1200mm)',
            brand: 'Porcelanosa Spain',
            details: 'Large format porcelain slab, seamless joint installation.',
            unitPriceCents: 720000, // LKR 7,200.00
            costVarianceCents: 20000, // + LKR 200.00
            isRecommended: false,
            imageUrl: 'assets/images/tile_spanish_grey.jpg',
            specificationSheetName: 'porcelanosa_concrete_spec.pdf',
          ),
          DecisionOption(
            id: 'opt-03',
            name: 'Lanka Tile High-Traffic Homogeneous Ceramic (300x600mm)',
            brand: 'Lanka Tiles PLC',
            details: 'Local commercial grade vitrified ceramic tile, high abrasion resistance.',
            unitPriceCents: 500000, // LKR 5,000.00
            costVarianceCents: -200000, // - LKR 2,000.00 net saving
            isRecommended: false,
            imageUrl: 'assets/images/tile_lanka.jpg',
            specificationSheetName: 'lanka_tiles_spec.pdf',
          ),
          DecisionOption(
            id: 'opt-04',
            name: 'Rocell Anthracite Textured Slate Porcelain (600x600mm)',
            brand: 'Rocell Ceramic',
            details: 'Textured natural stone appearance, matched budget allowance.',
            unitPriceCents: 700000, // LKR 7,000.00
            costVarianceCents: 0, // Exactly at allowance
            isRecommended: false,
            imageUrl: 'assets/images/tile_rocell.jpg',
            specificationSheetName: 'rocell_slate_spec.pdf',
          ),
        ],
      ),
      OwnerDecisionItem(
        id: 'dec-02',
        projectId: colomboId,
        title: 'Powder Room Sanitaryware & Tapware Set',
        workItem: 'Plumbing & Sanitary Fixtures',
        category: 'Sanitaryware',
        decisionType: DecisionType.curatedFinishPackage,
        status: DecisionStatus.pending,
        version: 1,
        dueDate: DateTime.now().add(const Duration(days: 7)),
        createdAt: DateTime(2026, 2, 18, 14, 30),
        contractorContext:
            'Selection between brushed brass modern mixer or chrome European standard fixture.',
        options: const [
          DecisionOption(
            id: 'opt-san-01',
            name: 'Kohler Purist Single-Handle Brushed Brass Mixer',
            brand: 'Kohler USA',
            details: 'Ceramic disc valves, vibrant modern brass finish with pop-up drain.',
            unitPriceCents: 4500000, // LKR 45,000.00
            costVarianceCents: 500000, // + LKR 5,000.00
            isRecommended: true,
            imageUrl: 'assets/images/kohler_purist.jpg',
          ),
          DecisionOption(
            id: 'opt-san-02',
            name: 'Grohe Essence Single-Lever Chrome Basin Tap',
            brand: 'Grohe Germany',
            details: 'SilkMove 28mm ceramic cartridge, StarLight chrome finish.',
            unitPriceCents: 3800000, // LKR 38,000.00
            costVarianceCents: -200000, // - LKR 2,000.00
            isRecommended: false,
            imageUrl: 'assets/images/grohe_essence.jpg',
          ),
        ],
      ),
      OwnerDecisionItem(
        id: 'dec-03',
        projectId: colomboId,
        title: 'Foundation Grade 30 Ready-Mix Concrete Specification',
        workItem: 'Substructure & Foundation',
        category: 'Structural',
        decisionType: DecisionType.standardMaterialSpec,
        status: DecisionStatus.pending,
        version: 1,
        dueDate: DateTime.now().add(const Duration(days: 2)),
        createdAt: DateTime(2026, 2, 20, 8, 0),
        contractorContext:
            'Technical engineering specification submitted for foundation ground beam casting.',
        standardSpecDescription:
            'C30/37 (4350 psi) ready-mix concrete with sulphate-resisting Portland cement (SRPC) conforming to BS 8500-2 for coastal saline soil conditions. Minimum slump 125mm with high-range water reducer.',
        productReference: 'Tokyo Supermix C30/37 Marine Grade SRPC',
        technicalComplianceNotes:
            'Tested for chloride permeability and 28-day cylinder compressive strength test certificate supplied.',
      ),
      OwnerDecisionItem(
        id: 'dec-04',
        projectId: colomboId,
        title: 'High-Yield Tor Steel Rebar Procurement & Advance',
        workItem: 'Reinforced Concrete Superstructure',
        category: 'Structural',
        decisionType: DecisionType.standardMaterialSpec,
        status: DecisionStatus.approved,
        version: 1,
        dueDate: DateTime(2026, 2, 10, 17, 0),
        createdAt: DateTime(2026, 2, 1, 9, 0),
        decidedAt: DateTime(2026, 2, 5, 11, 0),
        contractorContext:
            'Approved 500W grade thermo-mechanically treated (TMT) steel reinforcement bars. Advance payment required for mill dispatch.',
        standardSpecDescription:
            'Melwa/Lanwa Grade 500W TMT high-yield deformed bars conforming to SLS 375:2009. Total lot requirement: 14.5 metric tons.',
        productReference: 'Melwa Supreme 500W SLS Certified',
        technicalComplianceNotes: 'Yield strength >= 500 MPa, elongation >= 14.5%. Mill test certificates provided.',
        requiresAdvancePayment: true,
        advanceAmountCents: 75000000, // LKR 750,000.00
        advanceReferenceNumber: 'TXN-MAT-9901',
        advanceDateSent: DateTime(2026, 2, 7, 14, 15),
        advanceReceiptName: 'CommercialBank_Slip_TXN9901.pdf',
        contractorBankVerified: false, // In Transit / Awaiting PM bank receipt confirmation
      ),
      OwnerDecisionItem(
        id: 'dec-05',
        projectId: colomboId,
        title: 'Living Room Internal Acrylic Emulsion Paint',
        workItem: 'Finishes & Painting',
        category: 'Paint',
        decisionType: DecisionType.curatedFinishPackage,
        status: DecisionStatus.approved,
        version: 2,
        dueDate: DateTime(2026, 2, 1, 17, 0),
        createdAt: DateTime(2026, 1, 20, 10, 0),
        decidedAt: DateTime(2026, 1, 24, 16, 20),
        contractorContext: 'Owner selected Dulux Pearl White on revised option palette v2.',
        options: const [
          DecisionOption(
            id: 'opt-paint-01',
            name: 'Dulux Weathershield Interior Pearl White (Matt)',
            brand: 'Dulux AkzoNobel',
            details: 'Washable anti-bacterial emulsion with low VOC.',
            unitPriceCents: 320000,
            costVarianceCents: 0,
            isRecommended: true,
          ),
          DecisionOption(
            id: 'opt-paint-02',
            name: 'Nippon Paint EasyWash Warm White',
            brand: 'Nippon Paint',
            details: 'Stain resistant interior formula with eggshell finish.',
            unitPriceCents: 300000,
            costVarianceCents: -20000,
            isRecommended: false,
          ),
        ],
        selectedOptionId: 'opt-paint-01',
        ownerSelectionNotes: 'Preferred pearl white matte tone matching interior ceiling wood accents.',
      ),
      OwnerDecisionItem(
        id: 'dec-06',
        projectId: colomboId,
        title: 'Exterior Perimeter Gate Decorative Wrought Iron',
        workItem: 'External Works & Boundary',
        category: 'Metalwork',
        decisionType: DecisionType.curatedFinishPackage,
        status: DecisionStatus.rejected,
        version: 1,
        dueDate: DateTime(2026, 1, 15, 17, 0),
        createdAt: DateTime(2026, 1, 8, 9, 30),
        decidedAt: DateTime(2026, 1, 12, 10, 15),
        contractorContext: 'Wrought iron scroll gate design submitted by contractor.',
        options: const [
          DecisionOption(
            id: 'opt-gate-01',
            name: 'Traditional Wrought Iron Ornamental Scroll Gate',
            brand: 'Custom Fabrication',
            details: 'Heavy 16mm solid square bar with zinc chromate primer.',
            unitPriceCents: 35000000,
            costVarianceCents: 5000000,
            isRecommended: true,
          ),
        ],
        rejectionReason:
            'Prefer powder-coated aluminum slat gate for coastal corrosion resistance rather than wrought iron.',
      ),
    ];

    // ==========================================
    // M6-18: SEED PROJECT CHAT THREADS & MESSAGES
    // ==========================================
    final threadColombo = ProjectChatThread(
      id: 'thread-colombo-01',
      projectId: colomboId,
      threadType: ProjectThreadType.ownerPm,
      title: 'Colombo Luxury Villa - Contractor PM Channel',
      contractorName: 'Eng. Nuwan Bandara',
      contractorRole: 'Lead Project Manager',
      isConfirmedAgreement: true,
      lastMessageAt: DateTime.now().subtract(const Duration(hours: 3)),
      unreadCount: 1,
    );
    _threads[colomboId] = threadColombo;
    _threads['colombo-villa-active'] = threadColombo;

    _messages['thread-colombo-01'] = [
      ProjectChatMessage(
        id: 'msg-01',
        threadId: 'thread-colombo-01',
        projectId: colomboId,
        senderId: 'pm-nuwan-01',
        senderName: 'Eng. Nuwan Bandara',
        senderRole: ChatSenderRole.contractorPm,
        text: 'Good morning Mr. Perera. Site excavation completed yesterday. Foundation casting begins on Thursday.',
        createdAt: DateTime.now().subtract(const Duration(days: 2, hours: 4)),
        deliveryState: MessageDeliveryState.read,
      ),
      ProjectChatMessage(
        id: 'msg-02',
        threadId: 'thread-colombo-01',
        projectId: colomboId,
        senderId: 'owner-charan-01',
        senderName: 'Charan Perera',
        senderRole: ChatSenderRole.owner,
        text: 'Thank you Nuwan. Please ensure soil compaction test reports are uploaded to the documents tab before pouring.',
        createdAt: DateTime.now().subtract(const Duration(days: 2, hours: 2)),
        deliveryState: MessageDeliveryState.read,
      ),
      ProjectChatMessage(
        id: 'msg-03',
        threadId: 'thread-colombo-01',
        projectId: colomboId,
        senderId: 'pm-nuwan-01',
        senderName: 'Eng. Nuwan Bandara',
        senderRole: ChatSenderRole.contractorPm,
        text: 'Understood. The certified laboratory soil compaction report has been uploaded to the Documents Vault.',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        deliveryState: MessageDeliveryState.read,
      ),
      ProjectChatMessage(
        id: 'msg-04',
        threadId: 'thread-colombo-01',
        projectId: colomboId,
        senderId: 'owner-charan-01',
        senderName: 'Charan Perera',
        senderRole: ChatSenderRole.owner,
        text: 'வணக்கம், மாஸ்டர் பாத்ரூம் டைல்ஸ் தெரிவு செய்ய வேண்டிய முடிவு வந்துள்ளதா?',
        createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        deliveryState: MessageDeliveryState.read,
        translations: const {
          'en': 'Hello, has the decision for master bathroom tiles arrived?',
          'ta': 'வணக்கம், மாஸ்டர் பாத்ரூம் டைல்ஸ் தெரிவு செய்ய வேண்டிய முடிவு வந்துள்ளதா?',
          'si': 'ආයුබෝවන්, ප්‍රධාන නාන කාමරයේ ටයිල් තෝරාගැනීමේ තීරණය ලැබී තිබේද?',
        },
      ),
      ProjectChatMessage(
        id: 'msg-05',
        threadId: 'thread-colombo-01',
        projectId: colomboId,
        senderId: 'pm-nuwan-01',
        senderName: 'Eng. Nuwan Bandara',
        senderRole: ChatSenderRole.contractorPm,
        text: 'ඔව්, තෝරාගත් ටයිල් සාම්පල 4ක් තීරණ මධ්‍යස්ථානයේ පළ කර ඇත.',
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
        deliveryState: MessageDeliveryState.read,
        translations: const {
          'en': 'Yes, 4 selected tile samples have been published in the Decision Centre.',
          'ta': 'ஆம், 4 தெரிவு செய்யப்பட்ட டைல்ஸ் மாதிரிகள் முடிவு மையத்தில் வெளியிடப்பட்டுள்ளன.',
          'si': 'ඔව්, තෝරාගත් ටයිල් සාම්පල 4ක් තීරණ මධ්‍යස්ථානයේ පළ කර ඇත.',
        },
      ),
      ProjectChatMessage(
        id: 'msg-06',
        threadId: 'thread-colombo-01',
        projectId: colomboId,
        senderId: 'pm-nuwan-01',
        senderName: 'Eng. Nuwan Bandara',
        senderRole: ChatSenderRole.contractorPm,
        text: 'Please review the tile package by Friday so procurement lead time is not affected.',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        deliveryState: MessageDeliveryState.sent,
        attachments: const [
          MessageAttachment(
            id: 'att-01',
            name: 'marazzi_tile_catalog_extract.pdf',
            fileType: 'application/pdf',
            fileSizeBytes: 2450000,
            url: 'https://storage.buildzync.lk/docs/marazzi_spec.pdf',
          ),
        ],
      ),
    ];

    // Seed Unconfirmed Project Thread (agreement unconfirmed -> composer locked!)
    final threadUnconfirmed = ProjectChatThread(
      id: 'thread-unconfirmed-01',
      projectId: 'unconfirmed-project',
      threadType: ProjectThreadType.ownerPm,
      title: 'Unconfirmed Project Chat Channel',
      contractorName: 'Eng. Kasun Silva',
      contractorRole: 'Site Engineer',
      isConfirmedAgreement: false, // Locked until dual contract agreement confirmed!
      lastMessageAt: DateTime.now().subtract(const Duration(days: 1)),
      unreadCount: 0,
    );
    _threads['unconfirmed-project'] = threadUnconfirmed;
    _messages['thread-unconfirmed-01'] = [];

    // ==========================================
    // M6-18: SEED NOTIFICATION CENTRE INBOX
    // ==========================================
    _appNotifications.addAll([
      AppNotificationItem(
        id: 'notif-01',
        recipientId: 'owner-charan-01',
        projectId: colomboId,
        title: 'Material Decision Required',
        message: 'Master Bathroom Tile package requires your selection by Friday.',
        category: NotificationCategory.approvals,
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        isRead: false,
        targetRoute: '/project/$colomboId/actions/decisions/dec-01',
        targetType: NotificationTargetType.decision,
        targetId: 'dec-01',
      ),
      AppNotificationItem(
        id: 'notif-02',
        recipientId: 'owner-charan-01',
        projectId: colomboId,
        title: 'Milestone Claim Submitted',
        message: 'Claim #CLM-002 for Substructure casting submitted for LKR 1,200,000.',
        category: NotificationCategory.finance,
        createdAt: DateTime.now().subtract(const Duration(hours: 6)),
        isRead: false,
        targetRoute: '/project/$colomboId/finance/claim/clm-02',
        targetType: NotificationTargetType.claim,
        targetId: 'clm-02',
      ),
      AppNotificationItem(
        id: 'notif-03',
        recipientId: 'owner-charan-01',
        projectId: colomboId,
        title: 'New Contractor Message',
        message: 'Eng. Nuwan Bandara: Please review the tile package by Friday...',
        category: NotificationCategory.chat,
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        isRead: false,
        targetRoute: '/project/$colomboId/actions/messages',
        targetType: NotificationTargetType.message,
        targetId: 'msg-06',
      ),
      AppNotificationItem(
        id: 'notif-04',
        recipientId: 'owner-charan-01',
        projectId: colomboId,
        title: 'Tender Quotation Received',
        message: 'New quotation received from Apex Builders for review.',
        category: NotificationCategory.tender,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        isRead: true,
        readAt: DateTime.now().subtract(const Duration(hours: 18)),
        targetRoute: '/projects/$colomboId/quotations',
        targetType: NotificationTargetType.externalInvalid,
      ),
      AppNotificationItem(
        id: 'notif-05',
        recipientId: 'owner-charan-01',
        projectId: 'project-beta-restricted', // Foreign project!
        title: 'Restricted Project Notification Test',
        message: 'Attempted deep-link access to restricted Project Beta.',
        category: NotificationCategory.approvals,
        createdAt: DateTime.now().subtract(const Duration(hours: 12)),
        isRead: false,
        targetRoute: '/project/project-beta-restricted/actions/decisions/dec-99',
        targetType: NotificationTargetType.decision,
        targetId: 'dec-99',
      ),
      AppNotificationItem(
        id: 'notif-06',
        recipientId: 'owner-charan-01',
        projectId: colomboId,
        title: 'External URL Phishing Attempt Test',
        message: 'Notification containing malicious external URL redirect.',
        category: NotificationCategory.general,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        isRead: false,
        targetRoute: 'https://malicious-phishing.com/steal-creds',
        targetType: NotificationTargetType.externalInvalid,
      ),
    ]);

    // ========================================================
    // M8-03: DIGITAL HANDOVER SEED FIXTURES (PROJECTS A through E)
    // ========================================================

    // Common Documents
    final warrantyDocs = [
      HandoverDocument(
        id: 'doc-w-01',
        title: '10-Year Structural Guarantee Certificate.pdf',
        documentType: '10-Year Warranty Certificate',
        category: 'warranty',
        version: 'v1.0',
        publicationDate: DateTime.now().subtract(const Duration(days: 5)),
        authorOrIssuer: 'PrimeBuild Construction Ltd & CIDA Qualified Signatory',
        subtitle: 'Certified contractor structural integrity guarantee covering foundation, columns and beams.',
      ),
      HandoverDocument(
        id: 'doc-w-02',
        title: 'Roof Waterproofing 10-Year Warranty.pdf',
        documentType: '10-Year Warranty Certificate',
        category: 'warranty',
        version: 'v1.0',
        publicationDate: DateTime.now().subtract(const Duration(days: 6)),
        authorOrIssuer: 'Sika Sri Lanka (Pvt) Ltd',
        subtitle: 'Certified applicator polymer membrane and slab waterproofing guarantee.',
      ),
    ];

    final asBuiltDocs = [
      HandoverDocument(
        id: 'doc-ab-01',
        title: 'As-Built Architectural Plans.pdf',
        documentType: 'As-Built Architectural Drawing',
        category: 'asBuilt',
        version: 'v2.1',
        publicationDate: DateTime.now().subtract(const Duration(days: 4)),
        authorOrIssuer: 'ArchDesign Studio (Chartered Architects)',
        subtitle: 'Final as-constructed spatial plans with room dimensions and door schedules.',
      ),
      HandoverDocument(
        id: 'doc-ab-02',
        title: 'As-Built MEP Layout & Conduits.pdf',
        documentType: 'As-Built MEP Drawing',
        category: 'asBuilt',
        version: 'v2.0',
        publicationDate: DateTime.now().subtract(const Duration(days: 4)),
        authorOrIssuer: 'Eng. Consultants Lanka',
        subtitle: 'Electrical, water supply, and sewer lines as built on site.',
      ),
    ];

    final manualDocs = [
      HandoverDocument(
        id: 'doc-m-01',
        title: 'Solar PV & Hybrid Inverter Manual.pdf',
        documentType: 'Operation & Maintenance Manual',
        category: 'manual',
        version: 'v1.0',
        publicationDate: DateTime.now().subtract(const Duration(days: 7)),
        authorOrIssuer: 'SolarTech Lanka',
        subtitle: 'Operating instructions, circuit breaker safety switches, and inverter maintenance.',
      ),
      HandoverDocument(
        id: 'doc-m-02',
        title: 'Pressure Booster Pump Guide.pdf',
        documentType: 'Operation & Maintenance Manual',
        category: 'manual',
        version: 'v1.0',
        publicationDate: DateTime.now().subtract(const Duration(days: 7)),
        authorOrIssuer: 'Grundfos Lanka',
        subtitle: 'Routine maintenance and filter cleaning instructions.',
      ),
    ];

    // Project A: Published Ready Handover Package (All required items complete, eligible for Ack)
    _handovers['proj-colombo-residence-01'] = DigitalHandoverPackage(
      id: 'handover-colombo-01',
      projectId: 'proj-colombo-residence-01',
      version: 1,
      status: HandoverStatus.published,
      submissionDate: DateTime.now().subtract(const Duration(days: 3)),
      publishedAt: DateTime.now().subtract(const Duration(days: 3)),
      title: 'Handover Dossier — Colombo Villa Residence',
      dossierSummary:
          'Official Handover Dossier containing municipal authority certificates, structural engineer compliance sign-offs, as-built technical drawings, and transferrable manufacturer warranties.',
      checklistItems: [
        const HandoverChecklistItem(
          id: 'chk-01',
          title: 'Certificate of Conformity (COC)',
          description: 'Municipal Council compliance certificate',
          isCompleted: true,
          isRequired: true,
          documentTitle: 'COC-Kandy-2026.pdf',
          documentType: 'Statutory Compliance Record',
          authorOrIssuer: 'Municipal Council of Kandy',
        ),
        const HandoverChecklistItem(
          id: 'chk-02',
          title: 'Structural Engineer Sign-off',
          description: 'Chartered Structural Engineer final certification',
          isCompleted: true,
          isRequired: true,
          documentTitle: 'Structural-Signoff-Final.pdf',
          documentType: 'Engineering Sign-off',
          authorOrIssuer: 'Chartered Lead Engineer',
        ),
        const HandoverChecklistItem(
          id: 'chk-03',
          title: 'MEP Compliance Certificates',
          description: 'Electrical wiring & plumbing pressure tests',
          isCompleted: true,
          isRequired: true,
          documentTitle: 'MEP-Testing-Signoff.pdf',
          documentType: 'Testing Certificate',
          authorOrIssuer: 'Chartered MEP Consultant',
        ),
        const HandoverChecklistItem(
          id: 'chk-04',
          title: 'Fire Safety Clearance',
          description: 'Fire & Rescue Services clearance',
          isCompleted: true,
          isRequired: true,
          documentTitle: 'Fire-Clearance-2026.pdf',
          documentType: 'Safety Clearance',
          authorOrIssuer: 'Fire & Rescue Services Dept',
        ),
        const HandoverChecklistItem(
          id: 'chk-05',
          title: 'Key Handover & Smart Lock Codes',
          description: 'Physical brass keys and digital lock master codes',
          isCompleted: true,
          isRequired: false,
        ),
      ],
      warrantyDocuments: warrantyDocs,
      asBuiltDrawings: asBuiltDocs,
      operationManuals: manualDocs,
      outstandingDefects: const [],
    );

    _handoverHistory['proj-colombo-residence-01'] = [
      HandoverHistoryEvent(
        id: 'h-ev-01',
        packageId: 'handover-colombo-01',
        version: 1,
        eventType: HandoverEventType.prepared,
        actorRole: 'Contractor PM',
        timestamp: DateTime.now().subtract(const Duration(days: 4)),
        summary: 'Handover dossier compiled with municipal COC and engineer sign-offs.',
      ),
      HandoverHistoryEvent(
        id: 'h-ev-02',
        packageId: 'handover-colombo-01',
        version: 1,
        eventType: HandoverEventType.published,
        actorRole: 'Contractor PM',
        timestamp: DateTime.now().subtract(const Duration(days: 3)),
        summary: 'Handover Package 1 published for Owner formal review.',
      ),
    ];

    // Project B: Incomplete Package (Required item incomplete -> Ack blocked)
    _handovers['proj-incomplete-01'] = DigitalHandoverPackage(
      id: 'handover-incomplete-01',
      projectId: 'proj-incomplete-01',
      version: 1,
      status: HandoverStatus.published,
      submissionDate: DateTime.now().subtract(const Duration(days: 2)),
      publishedAt: DateTime.now().subtract(const Duration(days: 2)),
      title: 'Handover Dossier — Incomplete Inspection',
      dossierSummary: 'Handover dossier awaiting pending municipal inspection.',
      checklistItems: [
        const HandoverChecklistItem(
          id: 'chk-inc-01',
          title: 'Certificate of Conformity (COC)',
          description: 'Municipal Council compliance certificate pending',
          isCompleted: false, // Incomplete!
          isRequired: true,
        ),
        const HandoverChecklistItem(
          id: 'chk-inc-02',
          title: 'Structural Engineer Sign-off',
          description: 'Chartered Structural Engineer final certification',
          isCompleted: true,
          isRequired: true,
        ),
      ],
      warrantyDocuments: [warrantyDocs.first],
      asBuiltDrawings: [asBuiltDocs.first],
      outstandingDefects: const [
        'Defect #14: External porch drainage slope rectification pending',
      ],
    );

    _handoverHistory['proj-incomplete-01'] = [
      HandoverHistoryEvent(
        id: 'h-ev-inc-01',
        packageId: 'handover-incomplete-01',
        version: 1,
        eventType: HandoverEventType.published,
        actorRole: 'Contractor PM',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        summary: 'Handover Package 1 published with pending COC note.',
      ),
    ];

    // Project C: Returned Package (Owner returned for correction)
    _handovers['proj-returned-01'] = DigitalHandoverPackage(
      id: 'handover-returned-01',
      projectId: 'proj-returned-01',
      version: 1,
      status: HandoverStatus.returnedForCompletion,
      submissionDate: DateTime.now().subtract(const Duration(days: 5)),
      publishedAt: DateTime.now().subtract(const Duration(days: 5)),
      returnedAt: DateTime.now().subtract(const Duration(days: 2)),
      returnReason: 'Please complete pending drainage inspection and resolve plaster hairline cracks.',
      title: 'Handover Dossier — Hillside Villa',
      dossierSummary: 'Returned package awaiting contractor rectification.',
      checklistItems: [
        const HandoverChecklistItem(
          id: 'chk-ret-01',
          title: 'Certificate of Conformity (COC)',
          isCompleted: true,
          isRequired: true,
        ),
      ],
      warrantyDocuments: warrantyDocs,
      outstandingDefects: const [
        'Hairline plaster cracks in living room west wall',
      ],
    );

    _handoverHistory['proj-returned-01'] = [
      HandoverHistoryEvent(
        id: 'h-ev-ret-01',
        packageId: 'handover-returned-01',
        version: 1,
        eventType: HandoverEventType.published,
        actorRole: 'Contractor PM',
        timestamp: DateTime.now().subtract(const Duration(days: 5)),
        summary: 'Handover Package 1 published.',
      ),
      HandoverHistoryEvent(
        id: 'h-ev-ret-02',
        packageId: 'handover-returned-01',
        version: 1,
        eventType: HandoverEventType.returned,
        actorRole: 'Project Owner',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        summary: 'Owner returned package for rectification.',
        details: 'Please complete pending drainage inspection and resolve plaster hairline cracks.',
      ),
    ];

    // Project D: Revised Package Available (v1 returned, v2 published)
    _handovers['proj-revised-01'] = DigitalHandoverPackage(
      id: 'handover-revised-01',
      projectId: 'proj-revised-01',
      version: 2,
      status: HandoverStatus.published,
      submissionDate: DateTime.now().subtract(const Duration(days: 6)),
      publishedAt: DateTime.now().subtract(const Duration(hours: 10)),
      title: 'Handover Dossier — Revised Scope',
      dossierSummary: 'Revised handover package with all defect rectifications verified.',
      checklistItems: [
        const HandoverChecklistItem(
          id: 'chk-rev-01',
          title: 'Certificate of Conformity (COC)',
          isCompleted: true,
          isRequired: true,
        ),
        const HandoverChecklistItem(
          id: 'chk-rev-02',
          title: 'Boundary Wall Re-plastering & Paint Sign-off',
          description: 'Rectification of hairline cracks verified by supervisor',
          isCompleted: true,
          isRequired: true,
        ),
      ],
      warrantyDocuments: warrantyDocs,
      asBuiltDrawings: asBuiltDocs,
      outstandingDefects: const [],
    );

    _handoverHistory['proj-revised-01'] = [
      HandoverHistoryEvent(
        id: 'h-ev-rev-01',
        packageId: 'handover-revised-01',
        version: 1,
        eventType: HandoverEventType.published,
        actorRole: 'Contractor PM',
        timestamp: DateTime.now().subtract(const Duration(days: 6)),
        summary: 'Handover Package 1 published.',
      ),
      HandoverHistoryEvent(
        id: 'h-ev-rev-02',
        packageId: 'handover-revised-01',
        version: 1,
        eventType: HandoverEventType.returned,
        actorRole: 'Project Owner',
        timestamp: DateTime.now().subtract(const Duration(days: 3)),
        summary: 'Package 1 returned with defect list.',
        details: 'Hairline cracks on boundary wall require repair.',
      ),
      HandoverHistoryEvent(
        id: 'h-ev-rev-03',
        packageId: 'handover-revised-01',
        version: 2,
        eventType: HandoverEventType.pmCorrected,
        actorRole: 'Contractor PM',
        timestamp: DateTime.now().subtract(const Duration(days: 1)),
        summary: 'Contractor rectified defects and attached supervisor sign-off.',
      ),
      HandoverHistoryEvent(
        id: 'h-ev-rev-04',
        packageId: 'handover-revised-01',
        version: 2,
        eventType: HandoverEventType.revisedPublished,
        actorRole: 'Contractor PM',
        timestamp: DateTime.now().subtract(const Duration(hours: 10)),
        summary: 'Handover Package 2 published for Owner re-review.',
      ),
    ];

    // Project E: Completed Project (Owner acknowledged, backend completed, contractor reviewed)
    _handovers['proj-completed-01'] = DigitalHandoverPackage(
      id: 'handover-completed-01',
      projectId: 'proj-completed-01',
      version: 1,
      status: HandoverStatus.completed,
      submissionDate: DateTime.now().subtract(const Duration(days: 10)),
      publishedAt: DateTime.now().subtract(const Duration(days: 10)),
      acknowledgedAt: DateTime.now().subtract(const Duration(days: 2)),
      title: 'Handover Dossier — Completed Project',
      dossierSummary: 'Handover acknowledged, retention period begun, project marked completed.',
      checklistItems: [
        const HandoverChecklistItem(
          id: 'chk-comp-01',
          title: 'Certificate of Conformity (COC)',
          isCompleted: true,
          isRequired: true,
        ),
      ],
      warrantyDocuments: warrantyDocs,
      asBuiltDrawings: asBuiltDocs,
      operationManuals: manualDocs,
      outstandingDefects: const [],
      ownerRating: 5.0,
      punctualityRating: 5,
      qualityRating: 5,
      budgetRating: 5,
      isReviewVerifiedByPlatform: true,
      ownerReviewComment: 'Exceptional craftsmanship by PrimeBuild. Completed ahead of schedule with zero defect residue.',
    );

    // Project G: Unpublished Draft (Draft state, isPublishedToOwner: false -> Access Denied to Owner)
    _handovers['proj-draft-01'] = DigitalHandoverPackage(
      id: 'handover-draft-01',
      projectId: 'proj-draft-01',
      version: 1,
      status: HandoverStatus.draft,
      isPublishedToOwner: false,
      submissionDate: DateTime.now(),
      title: 'Handover Dossier — Draft Preparation',
      dossierSummary: 'Unpublished contractor PM internal draft dossier.',
      checklistItems: const [],
      warrantyDocuments: const [],
      asBuiltDrawings: const [],
      operationManuals: const [],
      outstandingDefects: const [],
    );

    _handoverHistory['proj-completed-01'] = [
      HandoverHistoryEvent(
        id: 'h-ev-comp-01',
        packageId: 'handover-completed-01',
        version: 1,
        eventType: HandoverEventType.published,
        actorRole: 'Contractor PM',
        timestamp: DateTime.now().subtract(const Duration(days: 10)),
        summary: 'Handover Package 1 published.',
      ),
      HandoverHistoryEvent(
        id: 'h-ev-comp-02',
        packageId: 'handover-completed-01',
        version: 1,
        eventType: HandoverEventType.acknowledged,
        actorRole: 'Project Owner',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        summary: 'Project Owner acknowledged Handover Package 1.',
      ),
      HandoverHistoryEvent(
        id: 'h-ev-comp-03',
        packageId: 'handover-completed-01',
        version: 1,
        eventType: HandoverEventType.projectCompleted,
        actorRole: 'System',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        summary: 'All backend completion gates passed. Project transitioned to Completed.',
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
    String? bankName,
    DateTime? paymentDate,
    String? receiptDocumentName,
    String? receiptAssetPath,
    String? slipFileAssetId,
    String? receiptMimeType,
  }) async {
    await _wait();
    if (amountSentCents <= 0) {
      throw ArgumentError('Payment amount must be greater than zero.');
    }

    final cleanRef = referenceNumber.trim();
    final hasReceipt = (slipFileAssetId != null && slipFileAssetId.trim().isNotEmpty) ||
        (receiptAssetPath != null && receiptAssetPath.trim().isNotEmpty);
    if (cleanRef.isEmpty && !hasReceipt) {
      throw ArgumentError('Bank transfer reference number or receipt upload is required.');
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
    if (cleanRef.isNotEmpty) {
      final isDuplicate = payments.any(
        (p) => p.referenceNumber.trim().toLowerCase() == cleanRef.toLowerCase(),
      );
      if (isDuplicate) {
        throw ConflictException(
          'A payment record with reference "$cleanRef" has already been logged for this project.',
        );
      }
    }

    final newRecord = ExternalPaymentRecord(
      id: 'pay-${DateTime.now().millisecondsSinceEpoch}',
      projectId: projectId,
      claimId: claimId,
      claimTitle: claim.milestoneTitle,
      amountSentCents: amountSentCents,
      dateSent: paymentDate ?? DateTime.now(),
      paymentMethod: paymentMethod,
      bankName: bankName,
      referenceNumber: cleanRef,
      receiptDocumentName: receiptDocumentName,
      receiptAssetPath: receiptAssetPath,
      slipFileAssetId: slipFileAssetId,
      receiptMimeType: receiptMimeType,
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

  // ==========================================
  // M6-18: MATERIAL & FINISH DECISIONS IMPLEMENTATION
  // ==========================================

  @override
  Future<List<OwnerDecisionItem>> getProjectDecisions(
    String projectId, {
    DecisionStatus? statusFilter,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    final resolvedId = _resolveProjectId(projectId);
    final list = _decisions[resolvedId] ?? _decisions['proj-colombo-residence-01'] ?? _decisions['colombo-villa-active'] ?? [];

    if (statusFilter == null) {
      return List.unmodifiable(list);
    }
    return List.unmodifiable(list.where((d) => d.status == statusFilter));
  }

  @override
  Future<OwnerDecisionItem> getDecisionDetail(
    String projectId,
    String decisionId,
  ) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    final resolvedId = _resolveProjectId(projectId);
    final list = _decisions[resolvedId] ?? _decisions['proj-colombo-residence-01'] ?? _decisions['colombo-villa-active'] ?? [];

    final decision = list.cast<OwnerDecisionItem?>().firstWhere(
          (d) => d?.id == decisionId,
          orElse: () => null,
        );

    if (decision == null) {
      throw NotFoundException('Decision item "$decisionId" not found in project $projectId.');
    }
    return decision;
  }

  @override
  Future<OwnerDecisionItem> selectDecisionOption({
    required String projectId,
    required String decisionId,
    required int version,
    required String optionId,
    String? notes,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    final resolvedId = _resolveProjectId(projectId);
    final list = _decisions[resolvedId] ?? _decisions['proj-colombo-residence-01'] ?? _decisions['colombo-villa-active'] ?? [];
    final idx = list.indexWhere((d) => d.id == decisionId);

    if (idx == -1) {
      throw NotFoundException('Decision item "$decisionId" not found.');
    }

    final current = list[idx];

    // Optimistic concurrency check: exact version matching
    if (current.version != version) {
      throw const ConflictException(
        'Stale decision version. Another update has been published. Please refresh.',
      );
    }

    // Verify option exists in curated set
    final optionExists = current.options.any((opt) => opt.id == optionId);
    if (!optionExists) {
      throw ArgumentError('Option "$optionId" does not exist in decision option set.');
    }

    final updated = current.copyWith(
      status: DecisionStatus.approved,
      selectedOptionId: optionId,
      ownerSelectionNotes: notes,
      decidedAt: DateTime.now(),
      version: current.version + 1,
    );

    list[idx] = updated;
    return updated;
  }

  @override
  Future<OwnerDecisionItem> rejectDecisionOptions({
    required String projectId,
    required String decisionId,
    required int version,
    required String reason,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    if (reason.trim().isEmpty) {
      throw ArgumentError('Rejection reason cannot be empty.');
    }

    final resolvedId = _resolveProjectId(projectId);
    final list = _decisions[resolvedId] ?? _decisions['proj-colombo-residence-01'] ?? _decisions['colombo-villa-active'] ?? [];
    final idx = list.indexWhere((d) => d.id == decisionId);

    if (idx == -1) {
      throw NotFoundException('Decision item "$decisionId" not found.');
    }

    final current = list[idx];

    if (current.version != version) {
      throw const ConflictException(
        'Stale decision version. Another update has been published. Please refresh.',
      );
    }

    final updated = current.copyWith(
      status: DecisionStatus.rejected,
      rejectionReason: reason.trim(),
      decidedAt: DateTime.now(),
      version: current.version + 1,
    );

    list[idx] = updated;
    return updated;
  }

  @override
  Future<OwnerDecisionItem> decideStandardMaterial({
    required String projectId,
    required String decisionId,
    required int version,
    required bool approve,
    String? notes,
    String? rejectionReason,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    if (!approve && (rejectionReason == null || rejectionReason.trim().isEmpty)) {
      throw ArgumentError('Rejection reason is required when rejecting a standard specification.');
    }

    final resolvedId = _resolveProjectId(projectId);
    final list = _decisions[resolvedId] ?? _decisions['proj-colombo-residence-01'] ?? _decisions['colombo-villa-active'] ?? [];
    final idx = list.indexWhere((d) => d.id == decisionId);

    if (idx == -1) {
      throw NotFoundException('Decision item "$decisionId" not found.');
    }

    final current = list[idx];

    if (current.version != version) {
      throw const ConflictException(
        'Stale decision version. Another update has been published. Please refresh.',
      );
    }

    final updated = current.copyWith(
      status: approve ? DecisionStatus.approved : DecisionStatus.rejected,
      ownerSelectionNotes: notes,
      rejectionReason: approve ? null : rejectionReason?.trim(),
      decidedAt: DateTime.now(),
      version: current.version + 1,
    );

    list[idx] = updated;
    return updated;
  }

  @override
  Future<OwnerDecisionItem> recordMaterialAdvancePaymentSent({
    required String projectId,
    required String decisionId,
    required int version,
    required int amountCents,
    required String referenceNumber,
    required DateTime dateSent,
    String? receiptName,
    String? note,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    if (amountCents <= 0) {
      throw ArgumentError('Advance amount must be greater than zero.');
    }
    if (referenceNumber.trim().isEmpty) {
      throw ArgumentError('Reference number cannot be empty.');
    }

    final resolvedId = _resolveProjectId(projectId);
    final list = _decisions[resolvedId] ?? _decisions['proj-colombo-residence-01'] ?? _decisions['colombo-villa-active'] ?? [];
    final idx = list.indexWhere((d) => d.id == decisionId);

    if (idx == -1) {
      throw NotFoundException('Decision item "$decisionId" not found.');
    }

    final current = list[idx];

    if (current.version != version) {
      throw const ConflictException('Stale decision version. Please refresh.');
    }

    final updated = current.copyWith(
      status: DecisionStatus.paymentSent,
      advanceAmountCents: amountCents,
      advanceReferenceNumber: referenceNumber.trim(),
      advanceDateSent: dateSent,
      advanceReceiptName: receiptName,
      contractorBankVerified: false,
      version: current.version + 1,
    );

    list[idx] = updated;
    return updated;
  }

  @override
  Future<void> simulatePmVerifyMaterialAdvancePayment({
    required String projectId,
    required String decisionId,
    required int verifiedAmountCents,
    String? receiptNumber,
  }) async {
    await _wait();
    final resolvedId = _resolveProjectId(projectId);
    final list = _decisions[resolvedId] ?? _decisions['proj-colombo-residence-01'] ?? _decisions['colombo-villa-active'] ?? [];
    final idx = list.indexWhere((d) => d.id == decisionId);

    if (idx != -1) {
      final current = list[idx];
      list[idx] = current.copyWith(
        status: DecisionStatus.paidAcknowledged,
        contractorBankVerified: true,
        contractorReceiptNumber: receiptNumber ?? 'RCPT-ADV-V889',
        version: current.version + 1,
      );
    }
  }

  @override
  Future<void> simulatePmPublishRevisedDecision({
    required String projectId,
    required String decisionId,
    required List<DecisionOption> newOptions,
    required int newVersion,
  }) async {
    await _wait();
    final resolvedId = _resolveProjectId(projectId);
    final list = _decisions[resolvedId] ?? _decisions['proj-colombo-residence-01'] ?? _decisions['colombo-villa-active'] ?? [];
    final idx = list.indexWhere((d) => d.id == decisionId);

    if (idx != -1) {
      final current = list[idx];
      list[idx] = current.copyWith(
        options: newOptions,
        version: newVersion,
        status: DecisionStatus.pending,
        clearSelectedOptionId: true,
        clearRejectionReason: true,
      );
    }
  }

  // ==========================================
  // M6-18: PROJECT CHAT & MESSAGING IMPLEMENTATION
  // ==========================================

  @override
  Future<ProjectChatThread> getProjectChatThread(String projectId) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    final resolvedId = _resolveProjectId(projectId);
    final thread = _threads[resolvedId];

    if (thread == null) {
      throw NotFoundException('Chat thread for project "$projectId" not found.');
    }
    return thread.copyWith(projectId: projectId);
  }

  @override
  Future<List<ProjectChatMessage>> getChatMessages(
    String projectId,
    String threadId, {
    int limit = 50,
    String? beforeMessageId,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    // SECURITY INVARIANT: Owner cannot access internal contractor team chat
    if (threadId.contains('internal')) {
      throw const ForbiddenException(
        'Internal contractor team chat is strictly restricted from Owner access.',
      );
    }

    final messages = _messages[threadId] ?? [];
    // Sort chronologically ascending
    final sorted = List<ProjectChatMessage>.from(messages)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    if (beforeMessageId != null) {
      final idx = sorted.indexWhere((m) => m.id == beforeMessageId);
      if (idx > 0) {
        final start = (idx - limit).clamp(0, idx);
        return List.unmodifiable(sorted.sublist(start, idx));
      } else if (idx == 0) {
        return const [];
      }
    }

    if (sorted.length > limit) {
      return List.unmodifiable(sorted.sublist(sorted.length - limit));
    }

    return List.unmodifiable(sorted);
  }

  @override
  Future<ProjectChatMessage> sendChatMessage({
    required String projectId,
    required String threadId,
    required String text,
    String? idempotencyKey,
    List<MessageAttachment>? attachments,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    // Network error simulation
    if (projectId == 'network-error-project') {
      throw const NetworkException('Unable to send chat message. Network connection lost.');
    }

    final thread = _threads[_resolveProjectId(projectId)];
    if (thread == null) {
      throw NotFoundException('Chat thread not found for project $projectId.');
    }

    // CONFIRMED AGREEMENT GATE: Chat sending locked if isConfirmed == false
    if (!thread.isConfirmedAgreement) {
      throw StateError(
        'Project chat sending is locked until Owner and Contractor agreements are mutually confirmed.',
      );
    }

    // Validation: cannot send empty message without attachments
    final trimmed = text.trim();
    if (trimmed.isEmpty && (attachments == null || attachments.isEmpty)) {
      throw ArgumentError('Cannot send an empty message.');
    }

    // Idempotency check: duplicate send prevention
    if (idempotencyKey != null && _sentMessageIdempotencyKeys.contains(idempotencyKey)) {
      final existingList = _messages[threadId] ?? [];
      final existing = existingList.firstWhere(
        (m) => m.idempotencyKey == idempotencyKey,
        orElse: () => throw StateError('Duplicate message idempotency conflict.'),
      );
      return existing;
    }

    final newId = 'msg-${DateTime.now().millisecondsSinceEpoch}';
    final newMessage = ProjectChatMessage(
      id: newId,
      threadId: threadId,
      projectId: projectId,
      senderId: 'owner-charan-01',
      senderName: 'Charan Perera',
      senderRole: ChatSenderRole.owner,
      text: trimmed,
      createdAt: DateTime.now(),
      deliveryState: MessageDeliveryState.sent,
      idempotencyKey: idempotencyKey,
      attachments: attachments ?? const [],
    );

    if (!_messages.containsKey(threadId)) {
      _messages[threadId] = [];
    }
    _messages[threadId]!.add(newMessage);

    if (idempotencyKey != null) {
      _sentMessageIdempotencyKeys.add(idempotencyKey);
    }

    // Update thread last message timestamp
    _threads[_resolveProjectId(projectId)] = thread.copyWith(
      lastMessageAt: newMessage.createdAt,
    );

    return newMessage;
  }

  @override
  Future<String> translateChatMessage({
    required String projectId,
    required String threadId,
    required String messageId,
    required String targetLanguage,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    final list = _messages[threadId] ?? [];
    final message = list.firstWhere(
      (m) => m.id == messageId,
      orElse: () => throw NotFoundException('Message "$messageId" not found.'),
    );

    // If pre-translated, return cached translation
    if (message.translations.containsKey(targetLanguage.toLowerCase())) {
      return message.translations[targetLanguage.toLowerCase()]!;
    }

    // Deterministic trilingual AI translation simulation
    switch (targetLanguage.toLowerCase()) {
      case 'ta':
        return 'வணக்கம்: [AI மொழிபெயர்ப்பு] ${message.text}';
      case 'si':
        return 'ආයුබෝවන්: [AI පරිවර්තනය] ${message.text}';
      case 'en':
      default:
        return 'Polite translation: ${message.text}';
    }
  }

  @override
  Future<String> polishDraftForContractor({
    required String projectId,
    required String draftText,
    required String sourceLanguage,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);

    if (draftText.trim().isEmpty) {
      throw ArgumentError('Draft text cannot be empty.');
    }

    // Phase-2 Execution AI: Formalize into polite construction English
    return 'Dear PM Nuwan, regarding our ongoing progress: ${draftText.trim()}. Please confirm at your earliest convenience.';
  }

  // ==========================================
  // M6-18: NOTIFICATION CENTRE IMPLEMENTATION
  // ==========================================

  @override
  Future<List<AppNotificationItem>> getNotifications({
    String? projectId,
    bool unreadOnly = false,
  }) async {
    await _wait();

    if (projectId == 'network-error-project') {
      throw const NetworkException('Failed to load notifications. Please check your connection.');
    }

    var list = List<AppNotificationItem>.from(_appNotifications);

    if (projectId != null) {
      final resolved = _resolveProjectId(projectId);
      list = list.where((n) {
        if (n.projectId == resolved || n.projectId == projectId) return true;
        if (resolved == 'proj-colombo-residence-01' &&
            (n.projectId == 'colombo-villa-active' || n.projectId == 'proj-colombo-residence-01')) {
          return true;
        }
        return false;
      }).toList();
    }

    if (unreadOnly) {
      list = list.where((n) => !n.isRead).toList();
    }

    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    await _wait();
    final idx = _appNotifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1) {
      final current = _appNotifications[idx];
      _appNotifications[idx] = current.copyWith(
        isRead: true,
        readAt: DateTime.now(),
      );
    }
  }

  @override
  Future<void> markAllNotificationsRead({String? projectId}) async {
    await _wait();
    final resolved = projectId != null ? _resolveProjectId(projectId) : null;

    for (int i = 0; i < _appNotifications.length; i++) {
      final n = _appNotifications[i];
      final matches = resolved == null ||
          n.projectId == resolved ||
          n.projectId == projectId ||
          (resolved == 'proj-colombo-residence-01' &&
              (n.projectId == 'colombo-villa-active' || n.projectId == 'proj-colombo-residence-01'));
      if (matches) {
        _appNotifications[i] = n.copyWith(
          isRead: true,
          readAt: DateTime.now(),
        );
      }
    }
  }

  @override
  Future<DeepLinkResolutionResult> validateAndResolveDeepLink({
    required String currentProjectId,
    required AppNotificationItem notification,
  }) async {
    await _wait();

    // 1. Route injection & open redirect prevention: Reject absolute external URLs
    final route = notification.targetRoute.trim();
    if (route.startsWith('http://') ||
        route.startsWith('https://') ||
        route.startsWith('//') ||
        route.contains('phishing') ||
        route.contains('malicious')) {
      return const DeepLinkResolutionResult(
        status: DeepLinkAccessStatus.invalidDestination,
        targetRoute: '',
        denialReason: 'External or unverified URL destinations are strictly rejected.',
      );
    }

    // 2. Cross-project membership check
    final resolvedTargetId = _resolveProjectId(notification.projectId);
    final resolvedCurrentId = _resolveProjectId(currentProjectId);

    if (resolvedTargetId != resolvedCurrentId) {
      final isAuthorizedForTarget = _authorizedProjectsForOwner.contains(notification.projectId);
      if (!isAuthorizedForTarget) {
        return DeepLinkResolutionResult(
          status: DeepLinkAccessStatus.deniedWrongProject,
          targetRoute: route,
          denialReason:
              'Cross-project access denied: you do not belong to project "${notification.projectId}".',
        );
      }
    }

    // 3. Typed allowlist check
    final allowedTypes = {
      NotificationTargetType.decision,
      NotificationTargetType.message,
      NotificationTargetType.variation,
      NotificationTargetType.claim,
      NotificationTargetType.document,
      NotificationTargetType.taskEvidence,
    };

    if (!allowedTypes.contains(notification.targetType)) {
      return DeepLinkResolutionResult(
        status: DeepLinkAccessStatus.invalidDestination,
        targetRoute: route,
        denialReason: 'Target destination type "${notification.targetType}" is not allowed.',
      );
    }

    // 4. Mark as read upon successful authorization resolution
    await markNotificationRead(notification.id);

    String resolvedRoute = route;
    if (resolvedTargetId == resolvedCurrentId) {
      resolvedRoute = route.replaceAll(notification.projectId, currentProjectId);
    }

    return DeepLinkResolutionResult(
      status: DeepLinkAccessStatus.authorized,
      targetRoute: resolvedRoute,
    );
  }

  void _checkProjectAuthorization(String projectId) {
    if (projectId == 'network-error-project') {
      throw const NetworkException('Network connection failed.');
    }
    final resolvedId = _resolveProjectId(projectId);
    if (_revokedProjects.contains(projectId) || _revokedProjects.contains(resolvedId)) {
      throw const ForbiddenException('Access denied: You are not an authorized member of this project.');
    }
    if (!_authorizedProjectsForOwner.contains(resolvedId)) {
      throw const ForbiddenException('Access denied: You are not an authorized member of this project.');
    }
  }

  void revokeProjectMembership(String projectId) {
    _revokedProjects.add(projectId);
    _revokedProjects.add(_resolveProjectId(projectId));
  }

  void grantProjectMembership(String projectId) {
    _revokedProjects.remove(projectId);
    _revokedProjects.remove(_resolveProjectId(projectId));
  }

  String _resolveProjectId(String projectId) {
    if (projectId == 'default-project' ||
        projectId == 'colombo-villa-active' ||
        projectId == 'proj-colombo-residence-01') {
      return 'proj-colombo-residence-01';
    }
    return projectId;
  }

  // ==========================================
  // M8-03: DIGITAL HANDOVER & CONTRACTOR REVIEW (OWN-SCR-031)
  // ==========================================

  @override
  Future<DigitalHandoverPackage> getDigitalHandoverPackage(String projectId) async {
    await _wait();
    _checkProjectAuthorization(projectId);
    final resolvedId = _resolveProjectId(projectId);

    final package = _handovers[resolvedId];
    if (package == null) {
      throw NotFoundException('Handover package not found for project "$projectId".');
    }

    // Resource-level project binding enforcement
    if (package.projectId != resolvedId) {
      throw const ForbiddenException('Resource-level binding violation: Handover package does not belong to project.');
    }

    // Unpublished draft shielding
    if (package.status == HandoverStatus.draft || !package.isPublishedToOwner) {
      throw const ForbiddenException('Handover package is in draft state and cannot be accessed by Owner.');
    }

    return package;
  }

  @override
  Future<List<HandoverHistoryEvent>> getHandoverHistory(String projectId) async {
    await _wait();
    _checkProjectAuthorization(projectId);
    final resolvedId = _resolveProjectId(projectId);

    return List.unmodifiable(_handoverHistory[resolvedId] ?? []);
  }

  @override
  Future<DigitalHandoverPackage> acknowledgeHandoverPackage({
    required String projectId,
    required String packageId,
    required int expectedVersion,
    String? idempotencyKey,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);
    final resolvedId = _resolveProjectId(projectId);

    if (idempotencyKey != null && _handoverIdempotencyKeys.contains(idempotencyKey)) {
      final current = _handovers[resolvedId];
      if (current != null) return current;
    }

    final current = _handovers[resolvedId];
    if (current == null || current.id != packageId) {
      throw NotFoundException('Handover package "$packageId" not found for project "$projectId".');
    }

    // Resource-level project binding enforcement
    if (current.projectId != resolvedId) {
      throw const ForbiddenException('Resource-level binding violation: Package mismatch for project.');
    }

    // Version optimistic concurrency check
    if (current.version != expectedVersion) {
      throw ConflictException(
        'Handover package version mismatch: expected v$expectedVersion but active package is v${current.version}. Please review revised package.',
      );
    }

    // Status check
    if (current.status != HandoverStatus.published &&
        current.status != HandoverStatus.returnedForCompletion) {
      throw StateError('Handover package is not in an actionable state for acknowledgement (current: ${current.status.name}).');
    }

    // Partial acknowledgment check: all required checklist items must be complete
    if (!current.areAllRequiredChecklistItemsComplete) {
      final missing = current.checklistItems.where((i) => i.isRequired && !i.isCompleted).map((i) => i.title).join(', ');
      throw StateError('Cannot acknowledge handover package: required checklist item(s) incomplete: $missing.');
    }

    if (idempotencyKey != null) {
      _handoverIdempotencyKeys.add(idempotencyKey);
    }

    final updated = current.copyWith(
      status: HandoverStatus.acknowledged,
      acknowledgedAt: DateTime.now(),
    );
    _handovers[resolvedId] = updated;

    // Append to immutable history
    final historyList = _handoverHistory.putIfAbsent(resolvedId, () => []);
    historyList.add(
      HandoverHistoryEvent(
        id: 'h-ev-ack-${DateTime.now().millisecondsSinceEpoch}',
        packageId: packageId,
        version: current.version,
        eventType: HandoverEventType.acknowledged,
        actorRole: 'Project Owner',
        timestamp: DateTime.now(),
        summary: 'Project Owner formally acknowledged Handover Package ${current.version}.',
      ),
    );

    return updated;
  }

  @override
  Future<DigitalHandoverPackage> returnHandoverForRectification({
    required String projectId,
    required String packageId,
    required int expectedVersion,
    required String reason,
    String? idempotencyKey,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);
    final resolvedId = _resolveProjectId(projectId);

    if (reason.trim().isEmpty) {
      throw ArgumentError('Return reason is mandatory and cannot be empty.');
    }

    if (idempotencyKey != null && _handoverIdempotencyKeys.contains(idempotencyKey)) {
      final current = _handovers[resolvedId];
      if (current != null) return current;
    }

    final current = _handovers[resolvedId];
    if (current == null || current.id != packageId) {
      throw NotFoundException('Handover package "$packageId" not found for project "$projectId".');
    }

    // Resource-level project binding enforcement
    if (current.projectId != resolvedId) {
      throw const ForbiddenException('Resource-level binding violation: Package mismatch for project.');
    }

    // Version optimistic concurrency check
    if (current.version != expectedVersion) {
      throw ConflictException(
        'Handover package version mismatch: expected v$expectedVersion but active package is v${current.version}.',
      );
    }

    if (current.status != HandoverStatus.published &&
        current.status != HandoverStatus.returnedForCompletion) {
      throw StateError('Handover package cannot be returned in current state: ${current.status.name}.');
    }

    if (idempotencyKey != null) {
      _handoverIdempotencyKeys.add(idempotencyKey);
    }

    final trimmedReason = reason.trim();
    final updated = current.copyWith(
      status: HandoverStatus.returnedForCompletion,
      returnReason: trimmedReason,
      returnedAt: DateTime.now(),
    );
    _handovers[resolvedId] = updated;

    // Append to immutable history
    final historyList = _handoverHistory.putIfAbsent(resolvedId, () => []);
    historyList.add(
      HandoverHistoryEvent(
        id: 'h-ev-ret-${DateTime.now().millisecondsSinceEpoch}',
        packageId: packageId,
        version: current.version,
        eventType: HandoverEventType.returned,
        actorRole: 'Project Owner',
        timestamp: DateTime.now(),
        summary: 'Owner returned Handover Package ${current.version} for completion.',
        details: trimmedReason,
      ),
    );

    return updated;
  }

  @override
  Future<DigitalHandoverPackage> submitContractorReview({
    required String projectId,
    required String packageId,
    required int overallRating,
    int? punctualityRating,
    int? qualityRating,
    int? budgetRating,
    required String reviewComment,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);
    final resolvedId = _resolveProjectId(projectId);

    if (overallRating < 1 || overallRating > 5) {
      throw ArgumentError('Overall rating must be between 1 and 5 stars.');
    }
    if (reviewComment.trim().isEmpty) {
      throw ArgumentError('Review comment cannot be empty.');
    }

    final current = _handovers[resolvedId];
    if (current == null || current.id != packageId) {
      throw NotFoundException('Handover package "$packageId" not found for project "$projectId".');
    }

    // Resource-level project binding enforcement
    if (current.projectId != resolvedId) {
      throw const ForbiddenException('Resource-level binding violation: Package mismatch for project.');
    }

    // Review eligibility gate: package must be acknowledged or completed
    if (current.status != HandoverStatus.acknowledged &&
        current.status != HandoverStatus.completed &&
        current.acknowledgedAt == null) {
      throw StateError('Cannot submit contractor review: Handover package must be acknowledged prior to review.');
    }

    final updated = current.copyWith(
      ownerRating: overallRating.toDouble(),
      punctualityRating: punctualityRating ?? overallRating,
      qualityRating: qualityRating ?? overallRating,
      budgetRating: budgetRating ?? overallRating,
      ownerReviewComment: reviewComment.trim(),
      isReviewVerifiedByPlatform: false, // Platform verification requires backend authority
    );
    _handovers[resolvedId] = updated;
    return updated;
  }

  @override
  Future<void> simulatePmPublishRevisedHandover({
    required String projectId,
    required String packageId,
    required int newVersion,
    required List<HandoverChecklistItem> revisedChecklist,
    String? publicationNote,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);
    final resolvedId = _resolveProjectId(projectId);

    final current = _handovers[resolvedId];
    if (current == null || current.id != packageId) {
      throw NotFoundException('Handover package "$packageId" not found.');
    }

    // Resource-level project binding enforcement
    if (current.projectId != resolvedId) {
      throw const ForbiddenException('Resource-level binding violation: Package mismatch for project.');
    }

    final updated = current.copyWith(
      version: newVersion,
      status: HandoverStatus.published,
      checklistItems: revisedChecklist,
      clearReturnReason: true,
      publishedAt: DateTime.now(),
    );
    _handovers[resolvedId] = updated;

    final historyList = _handoverHistory.putIfAbsent(resolvedId, () => []);
    historyList.add(
      HandoverHistoryEvent(
        id: 'h-ev-revpub-${DateTime.now().millisecondsSinceEpoch}',
        packageId: packageId,
        version: newVersion,
        eventType: HandoverEventType.revisedPublished,
        actorRole: 'Contractor PM',
        timestamp: DateTime.now(),
        summary: publicationNote ?? 'Handover Package $newVersion published with revised completion items.',
      ),
    );
  }

  @override
  Future<AiPhotoCheckModel> runMilestoneVisualPrecheck({
    required String projectId,
    required String milestoneId,
    String? stageHint,
    List<String>? photoAssetIds,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);
    final resolvedId = _resolveProjectId(projectId);
    final project = _projects[resolvedId];
    if (project == null) {
      throw NotFoundException('Project "$projectId" not found.');
    }
    final ms = project.milestones.firstWhere(
      (m) => m.id == milestoneId,
      orElse: () => throw NotFoundException('Milestone "$milestoneId" not found.'),
    );
    return ms.aiCheck ??
        AiPhotoCheckModel(
          readinessScore: ms.totalPhotosCount > 0 ? 88 : 40,
          summary:
              'Automated photographic readiness pre-check based on ${ms.totalPhotosCount} uploaded site photos for stage "${ms.title}".',
          checkItems: [
            AiInspectionItem(
              category: 'Photographic Clarity & Illumination',
              observation: 'Evidence photos demonstrate clear lighting and framing for milestone review.',
              passed: ms.totalPhotosCount > 0,
            ),
            const AiInspectionItem(
              category: 'Structural Element Alignment',
              observation: 'Visible structural work matches construction stage.',
              passed: true,
            ),
          ],
        );
  }

  @override
  Future<void> simulateBackendCompleteProject({
    required String projectId,
    required String packageId,
  }) async {
    await _wait();
    _checkProjectAuthorization(projectId);
    final resolvedId = _resolveProjectId(projectId);

    final current = _handovers[resolvedId];
    if (current == null || current.id != packageId) {
      throw NotFoundException('Handover package "$packageId" not found.');
    }

    // Resource-level project binding enforcement
    if (current.projectId != resolvedId) {
      throw const ForbiddenException('Resource-level binding violation: Package mismatch for project.');
    }

    // Completion Business Gate 1: Handover Acknowledgement
    if (current.status != HandoverStatus.acknowledged && current.acknowledgedAt == null) {
      throw StateError(
        'Premature completion rejected: Handover package has not been acknowledged by Owner (current: ${current.status.name}).',
      );
    }

    // Completion Business Gate 2: Blocking Defect Resolution
    if (current.hasOutstandingDefects) {
      throw StateError(
        'Premature completion rejected: Outstanding defects (${current.outstandingDefectsCount}) must be rectified prior to project completion.',
      );
    }

    // Completion Business Gate 3: Mandatory Checklist Items
    if (!current.areAllRequiredChecklistItemsComplete) {
      final incomplete = current.checklistItems.where((i) => i.isRequired && !i.isCompleted).map((i) => i.title).join(', ');
      throw StateError(
        'Premature completion rejected: Mandatory closeout checklist items are incomplete: $incomplete.',
      );
    }

    final updated = current.copyWith(
      status: HandoverStatus.completed,
    );
    _handovers[resolvedId] = updated;

    final historyList = _handoverHistory.putIfAbsent(resolvedId, () => []);
    historyList.add(
      HandoverHistoryEvent(
        id: 'h-ev-comp-${DateTime.now().millisecondsSinceEpoch}',
        packageId: packageId,
        version: current.version,
        eventType: HandoverEventType.projectCompleted,
        actorRole: 'System',
        timestamp: DateTime.now(),
        summary: 'All backend completion gates passed. Project transitioned to Completed.',
      ),
    );
  }

  final List<OwnerProjectInviteModel> _mockInvites = [];

  void seedMockProjectInvite(OwnerProjectInviteModel invite) {
    _mockInvites.add(invite);
  }

  @override
  Future<List<OwnerProjectInviteModel>> getOwnerProjectInvites() async {
    await _wait();
    return List.unmodifiable(_mockInvites.where((i) => i.status != 'Accepted' && i.status != 'Declined'));
  }

  @override
  Future<String> acceptOwnerProjectInvite(String inviteId) async {
    await _wait();
    final idx = _mockInvites.indexWhere((i) => i.id == inviteId);
    if (idx < 0) throw NotFoundException('Invite not found');
    final inv = _mockInvites[idx];
    _mockInvites.removeAt(idx);
    return inv.projectId;
  }

  @override
  Future<String> claimOwnerProjectByCode(String inviteCode) async {
    await _wait();
    final code = inviteCode.trim().toUpperCase();
    final idx = _mockInvites.indexWhere((i) => i.inviteCode.toUpperCase() == code);
    if (idx < 0) throw NotFoundException('Invalid join code.');
    final inv = _mockInvites[idx];
    _mockInvites.removeAt(idx);
    return inv.projectId;
  }

  @override
  Future<void> declineOwnerProjectInvite(String inviteId, {String? reason}) async {
    await _wait();
    _mockInvites.removeWhere((i) => i.id == inviteId);
  }
}

