import '../../support/mock_workspace_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  group('Workspace Document Providers (M6-07) Tests', () {
    const testProjectId = 'proj-colombo-residence-01';

    test('projectDocumentsProvider loads published documents without drafts', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final docs = await container.read(
        projectDocumentsProvider(const DocumentFilterQueryKey(projectId: testProjectId)).future,
      );

      expect(docs, isNotEmpty);
      expect(docs.every((d) => d.publishedToOwner), isTrue);
      expect(docs.any((d) => d.id == 'doc-05'), isFalse);
    });

    test('projectDocumentsProvider filters by category correctly', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final docs = await container.read(
        projectDocumentsProvider(
          const DocumentFilterQueryKey(projectId: testProjectId, category: 'Structural'),
        ).future,
      );

      expect(docs, isNotEmpty);
      expect(docs.every((d) => d.category.toLowerCase() == 'structural'), isTrue);
    });

    test('documentDetailProvider loads document metadata', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final doc = await container.read(
        documentDetailProvider(
          const DocumentQueryKey(projectId: testProjectId, documentId: 'doc-01'),
        ).future,
      );

      expect(doc.id, equals('doc-01'));
      expect(doc.title, equals('Ground Floor Structural Framing Plan'));
      expect(doc.currentRevisionNumber, equals(2));
      expect(doc.currentVersionLabel, equals('v2.0'));
    });

    test('documentRevisionsProvider loads published revisions', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final revisions = await container.read(
        documentRevisionsProvider(
          const DocumentQueryKey(projectId: testProjectId, documentId: 'doc-01'),
        ).future,
      );

      expect(revisions.length, equals(2));
      expect(revisions.any((r) => r.isCurrent && r.revisionNumber == 2), isTrue);
      expect(revisions.any((r) => !r.isCurrent && r.status == 'Superseded'), isTrue);
    });

    test('documentCommentsProvider loads document comments', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final comments = await container.read(
        documentCommentsProvider(
          const DocumentQueryKey(projectId: testProjectId, documentId: 'doc-01'),
        ).future,
      );

      expect(comments.length, equals(2));
      expect(comments.first.authorRole, equals('Contractor PM'));
    });

    test('workspaceDocumentCategoryFilterProvider updates selected category', () {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      expect(container.read(workspaceDocumentCategoryFilterProvider), equals('All'));

      container.read(workspaceDocumentCategoryFilterProvider.notifier).setCategory('MEP');
      expect(container.read(workspaceDocumentCategoryFilterProvider), equals('MEP'));
    });

    test('WorkspaceDocumentActionNotifier acknowledges revision and refreshes state', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final notifier = container.read(workspaceDocumentActionNotifierProvider.notifier);

      final success = await notifier.acknowledgeRevision(
        projectId: testProjectId,
        documentId: 'doc-01',
        revisionNumber: 2,
      );

      expect(success, isTrue);
      expect(container.read(workspaceDocumentActionNotifierProvider), isA<DocumentActionSuccess>());

      // Re-read document detail to verify it is now acknowledged
      final updatedDoc = await container.read(
        documentDetailProvider(
          const DocumentQueryKey(projectId: testProjectId, documentId: 'doc-01'),
        ).future,
      );

      expect(updatedDoc.isAcknowledged, isTrue);
      expect(updatedDoc.acknowledgedRevisionNumber, equals(2));
    });

    test('WorkspaceDocumentActionNotifier detects ConflictException (409) on stale revision', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final notifier = container.read(workspaceDocumentActionNotifierProvider.notifier);

      final success = await notifier.acknowledgeRevision(
        projectId: testProjectId,
        documentId: 'doc-01',
        revisionNumber: 1, // Stale! Current is 2
      );

      expect(success, isFalse);
      final state = container.read(workspaceDocumentActionNotifierProvider);
      expect(state, isA<DocumentActionError>());
      final err = state as DocumentActionError;
      expect(err.isConflict, isTrue);
      expect(err.message, contains('stale'));
    });

    test('WorkspaceDocumentActionNotifier submits comment and refreshes comment list', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final notifier = container.read(workspaceDocumentActionNotifierProvider.notifier);

      final success = await notifier.submitComment(
        projectId: testProjectId,
        documentId: 'doc-01',
        comment: 'Is waterproofing membrane included in sheet 3?',
      );

      expect(success, isTrue);

      final comments = await container.read(
        documentCommentsProvider(
          const DocumentQueryKey(projectId: testProjectId, documentId: 'doc-01'),
        ).future,
      );

      expect(comments.any((c) => c.comment.contains('waterproofing membrane')), isTrue);
    });

    test('WorkspaceDocumentActionNotifier downloads document revision successfully', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final notifier = container.read(workspaceDocumentActionNotifierProvider.notifier);

      final path = await notifier.downloadDocument(
        projectId: testProjectId,
        documentId: 'doc-01',
        revisionNumber: 2,
      );

      expect(path, isNotNull);
      final state = container.read(workspaceDocumentActionNotifierProvider);
      expect(state, isA<DocumentActionSuccess>());
      expect((state as DocumentActionSuccess).message, contains('Downloaded'));
    });

    test('WorkspaceDocumentActionNotifier flags error on restricted download', () async {
      final container = ProviderContainer(overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())]);
      addTearDown(container.dispose);

      final notifier = container.read(workspaceDocumentActionNotifierProvider.notifier);

      final path = await notifier.downloadDocument(
        projectId: testProjectId,
        documentId: 'doc-05',
        revisionNumber: 1,
      );

      expect(path, isNull);
      final state = container.read(workspaceDocumentActionNotifierProvider);
      expect(state, isA<DocumentActionError>());
      final err = state as DocumentActionError;
      expect(err.isForbidden, isTrue);
    });
  });
}
