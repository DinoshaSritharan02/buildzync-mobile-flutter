import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';

void main() {
  group('MockWorkspaceRepository Document & Revision (M6-07) Unit Tests', () {
    late MockWorkspaceRepository repository;
    const testProjectId = 'proj-colombo-residence-01';

    setUp(() {
      repository = MockWorkspaceRepository();
    });

    test('getProjectDocuments returns published documents for authorized project', () async {
      final docs = await repository.getProjectDocuments(testProjectId);
      expect(docs, isNotEmpty);
      // Verify all returned docs are publishedToOwner
      expect(docs.every((d) => d.publishedToOwner), isTrue);
      // doc-05 is a private PM draft and MUST NOT be in the results
      expect(docs.any((d) => d.id == 'doc-05'), isFalse);
    });

    test('getProjectDocuments strictly excludes private PM draft documents', () async {
      final allDocs = await repository.getProjectDocuments(testProjectId);
      final draftDoc = allDocs.where((d) => d.id == 'doc-05');
      expect(draftDoc, isEmpty);
    });

    test('getProjectDocuments filters by category correctly', () async {
      final structDocs = await repository.getProjectDocuments(testProjectId, category: 'Structural');
      expect(structDocs, isNotEmpty);
      expect(structDocs.every((d) => d.category.toLowerCase() == 'structural'), isTrue);

      final labDocs = await repository.getProjectDocuments(testProjectId, category: 'Lab Reports');
      expect(labDocs.length, equals(1));
      expect(labDocs.first.documentCode, equals('LAB-CON-2026-01'));

      final nonExistentCat = await repository.getProjectDocuments(testProjectId, category: 'UnknownCat');
      expect(nonExistentCat, isEmpty);
    });

    test('getProjectDocuments throws on unknown or unauthorized project', () async {
      expect(
        () => repository.getProjectDocuments('unknown-proj-999'),
        throwsA(isA<NotFoundException>()),
      );

      expect(
        () => repository.getProjectDocuments('unauthorized-project-403'),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('getDocumentDetail returns metadata for published document', () async {
      final doc = await repository.getDocumentDetail(testProjectId, 'doc-01');
      expect(doc.id, equals('doc-01'));
      expect(doc.title, equals('Ground Floor Structural Framing Plan'));
      expect(doc.currentRevisionNumber, equals(2));
      expect(doc.currentVersionLabel, equals('v2.0'));
      expect(doc.requiresAcknowledgment, isTrue);
      expect(doc.isAcknowledged, isFalse);
    });

    test('getDocumentDetail throws ForbiddenException on private PM draft', () async {
      expect(
        () => repository.getDocumentDetail(testProjectId, 'doc-05'),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('getDocumentDetail throws NotFoundException on non-existent doc', () async {
      expect(
        () => repository.getDocumentDetail(testProjectId, 'doc-nonexistent'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('getDocumentRevisions returns only published revisions and hides drafts', () async {
      final revisions = await repository.getDocumentRevisions(testProjectId, 'doc-01');
      expect(revisions.length, equals(2)); // rev 1 and rev 2 only, rev 3 draft excluded!

      expect(revisions.any((r) => r.id == 'rev-01-03-draft'), isFalse);
      expect(revisions.every((r) => r.publishedToOwner), isTrue);

      final currentRev = revisions.firstWhere((r) => r.isCurrent);
      expect(currentRev.revisionNumber, equals(2));
      expect(currentRev.status, equals('CurrentPublished'));

      final supersededRev = revisions.firstWhere((r) => !r.isCurrent);
      expect(supersededRev.revisionNumber, equals(1));
      expect(supersededRev.status, equals('Superseded'));
    });

    test('getDocumentRevisions labels withdrawn revisions correctly', () async {
      final revisions = await repository.getDocumentRevisions(testProjectId, 'doc-06');
      expect(revisions.length, equals(1));
      expect(revisions.first.status, equals('Withdrawn'));
    });

    test('acknowledgeDocumentRevision acknowledges exact current revision', () async {
      final docBefore = await repository.getDocumentDetail(testProjectId, 'doc-01');
      expect(docBefore.isAcknowledged, isFalse);

      final acknowledgedDoc = await repository.acknowledgeDocumentRevision(
        projectId: testProjectId,
        documentId: 'doc-01',
        revisionNumber: 2,
      );

      expect(acknowledgedDoc.isAcknowledged, isTrue);
      expect(acknowledgedDoc.acknowledgedRevisionNumber, equals(2));
      expect(acknowledgedDoc.acknowledgedAt, isNotNull);
      expect(acknowledgedDoc.requiresAcknowledgment, isFalse);

      // Verify persistence in repo
      final docAfter = await repository.getDocumentDetail(testProjectId, 'doc-01');
      expect(docAfter.isAcknowledged, isTrue);

      // Verify revision in history updated
      final revisions = await repository.getDocumentRevisions(testProjectId, 'doc-01');
      final currentRev = revisions.firstWhere((r) => r.revisionNumber == 2);
      expect(currentRev.isAcknowledged, isTrue);
    });

    test('acknowledgeDocumentRevision is idempotent on duplicate call', () async {
      await repository.acknowledgeDocumentRevision(
        projectId: testProjectId,
        documentId: 'doc-01',
        revisionNumber: 2,
      );

      final secondAck = await repository.acknowledgeDocumentRevision(
        projectId: testProjectId,
        documentId: 'doc-01',
        revisionNumber: 2,
      );

      expect(secondAck.isAcknowledged, isTrue);
      expect(secondAck.acknowledgedRevisionNumber, equals(2));
    });

    test('acknowledgeDocumentRevision throws ConflictException (409) on stale revision', () async {
      // Current revision of doc-01 is 2. Trying to acknowledge revision 1 must throw ConflictException.
      expect(
        () => repository.acknowledgeDocumentRevision(
          projectId: testProjectId,
          documentId: 'doc-01',
          revisionNumber: 1,
        ),
        throwsA(isA<ConflictException>().having(
          (e) => e.message,
          'message',
          contains('stale'),
        )),
      );
    });

    test('submitDocumentComment appends comment and increments count', () async {
      final commentsBefore = await repository.getDocumentComments(testProjectId, 'doc-01');
      final countBefore = commentsBefore.length;

      final newComment = await repository.submitDocumentComment(
        projectId: testProjectId,
        documentId: 'doc-01',
        comment: 'Please check the ground beam reinforcement details.',
        revisionNumber: 2,
      );

      expect(newComment.comment, equals('Please check the ground beam reinforcement details.'));
      expect(newComment.isOwner, isTrue);

      final commentsAfter = await repository.getDocumentComments(testProjectId, 'doc-01');
      expect(commentsAfter.length, equals(countBefore + 1));
      expect(commentsAfter.last.comment, equals('Please check the ground beam reinforcement details.'));

      final doc = await repository.getDocumentDetail(testProjectId, 'doc-01');
      expect(doc.commentCount, equals(countBefore + 1));
    });

    test('submitDocumentComment rejects empty comment', () async {
      expect(
        () => repository.submitDocumentComment(
          projectId: testProjectId,
          documentId: 'doc-01',
          comment: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('simulatePmPublishNewRevision updates document and supersedes prior revision', () async {
      await repository.simulatePmPublishNewRevision(
        projectId: testProjectId,
        documentId: 'doc-01',
        newRevisionNumber: 3,
        newVersionLabel: 'v3.0',
        revisionNotes: 'Approved structural changes for staircase well.',
        requiresAcknowledgment: true,
      );

      final doc = await repository.getDocumentDetail(testProjectId, 'doc-01');
      expect(doc.currentRevisionNumber, equals(3));
      expect(doc.currentVersionLabel, equals('v3.0'));
      expect(doc.isAcknowledged, isFalse);

      final revisions = await repository.getDocumentRevisions(testProjectId, 'doc-01');
      expect(revisions.length, equals(3));

      final rev2 = revisions.firstWhere((r) => r.revisionNumber == 2);
      expect(rev2.isCurrent, isFalse);
      expect(rev2.status, equals('Superseded'));

      final rev3 = revisions.firstWhere((r) => r.revisionNumber == 3);
      expect(rev3.isCurrent, isTrue);
      expect(rev3.status, equals('CurrentPublished'));
    });

    test('simulatePmWithdrawRevision marks revision as Withdrawn', () async {
      await repository.simulatePmWithdrawRevision(
        projectId: testProjectId,
        documentId: 'doc-01',
        revisionNumber: 2,
        reason: 'Superseded by updated structural engineering calculation.',
      );

      final revisions = await repository.getDocumentRevisions(testProjectId, 'doc-01');
      final rev2 = revisions.firstWhere((r) => r.revisionNumber == 2);
      expect(rev2.status, equals('Withdrawn'));
      expect(rev2.revisionNotes, contains('Withdrawn'));

      final doc = await repository.getDocumentDetail(testProjectId, 'doc-01');
      expect(doc.status, equals('Withdrawn'));
    });

    test('downloadDocumentRevision writes genuine bytes and returns canonical path', () async {
      final tempDir = Directory.systemTemp.createTempSync('buildzync_test_');
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      final filePath = await repository.downloadDocumentRevision(
        projectId: testProjectId,
        documentId: 'doc-01',
        revisionNumber: 2,
        targetDirectoryPath: tempDir.path,
      );

      final file = File(filePath);
      expect(file.existsSync(), isTrue);
      expect(file.lengthSync(), greaterThan(0));
      final bytes = file.readAsBytesSync();
      // PDF magic bytes '%PDF'
      expect(bytes.sublist(0, 4), equals([0x25, 0x50, 0x44, 0x46]));
    });

    test('downloadDocumentRevision throws ForbiddenException when download is not permitted', () async {
      expect(
        () => repository.downloadDocumentRevision(
          projectId: testProjectId,
          documentId: 'doc-05',
          revisionNumber: 1,
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('downloadDocumentRevision throws ConflictException when document revision is Withdrawn', () async {
      expect(
        () => repository.downloadDocumentRevision(
          projectId: testProjectId,
          documentId: 'doc-06',
          revisionNumber: 1,
        ),
        throwsA(isA<ConflictException>().having(
          (e) => e.message,
          'message',
          contains('withdrawn'),
        )),
      );
    });

    test('downloadDocumentRevision throws ForbiddenException on unauthorized project', () async {
      expect(
        () => repository.downloadDocumentRevision(
          projectId: 'unauthorized-project-403',
          documentId: 'doc-01',
          revisionNumber: 2,
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });
  });
}
