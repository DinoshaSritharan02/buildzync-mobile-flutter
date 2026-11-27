import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/document_detail_screen.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/modern_document_viewer_modal.dart';

void main() {
  group('DocumentDetailScreen (OWN-SCR-022 / M6-07) Widget Tests', () {
    const testProjectId = 'proj-colombo-residence-01';

    testWidgets('renders document details, hero card, preview button, and revision history', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: DocumentDetailScreen(
              projectId: testProjectId,
              documentId: 'doc-01',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Title & Header
      expect(find.text('Ground Floor Structural Framing Plan'), findsWidgets);
      expect(find.textContaining('Revision v2.0'), findsWidgets);
      expect(find.text('Preview Sheet'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);

      // Revision Acknowledgment Banner
      expect(find.text('Revision Acknowledgment Required'), findsOneWidget);
      expect(find.text('Acknowledge Revision v2.0'), findsOneWidget);

      // Revision History Card
      expect(find.text('Revision History'), findsOneWidget);
      expect(find.text('Revision v2.0 (Current Active)'), findsOneWidget);
      expect(find.text('Revision v1.0 (Superseded)'), findsOneWidget);

      // Verify unapproved draft revision (rev 3) is HIDDEN from Owner!
      expect(find.textContaining('v3.0'), findsNothing);
      expect(find.textContaining('Internal contractor unapproved draft'), findsNothing);

      // Q&A Thread
      expect(find.text('Document Q&A Thread'), findsOneWidget);
      expect(find.textContaining('rebar cage specifications'), findsOneWidget);
      expect(find.text('Ask question on this drawing...'), findsOneWidget);
    });

    testWidgets('acknowledging revision updates UI to Acknowledged banner', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = MockWorkspaceRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: DocumentDetailScreen(
              projectId: testProjectId,
              documentId: 'doc-01',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap acknowledge button
      await tester.tap(find.text('Acknowledge Revision v2.0'));
      await tester.pumpAndSettle();

      // Verify banner changed to Acknowledged
      expect(find.text('Revision v2.0 Acknowledged'), findsOneWidget);
      expect(find.text('Revision Acknowledgment Required'), findsNothing);
      expect(find.text('Document revision acknowledged successfully.'), findsOneWidget);
    });

    testWidgets('renders green acknowledged banner for pre-acknowledged document', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: DocumentDetailScreen(
              projectId: testProjectId,
              documentId: 'doc-02',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // doc-02 is already acknowledged
      expect(find.text('Revision v1.0 Acknowledged'), findsOneWidget);
      expect(find.text('Revision Acknowledgment Required'), findsNothing);
    });

    testWidgets('tapping Preview Sheet opens ModernDocumentViewerModal', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: DocumentDetailScreen(
              projectId: testProjectId,
              documentId: 'doc-01',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Preview Sheet'));
      await tester.pumpAndSettle();

      expect(find.byType(ModernDocumentViewerModal), findsOneWidget);
      expect(find.text('Sample Document — Test Data'), findsOneWidget);
      expect(find.text('Download File'), findsOneWidget);
    });

    testWidgets('tapping Download File inside modal writes file and shows canonical path', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = MockWorkspaceRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: DocumentDetailScreen(
              projectId: testProjectId,
              documentId: 'doc-01',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Preview Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Download File'), findsOneWidget);
      await tester.tap(find.text('Download File'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Downloaded DWG-STR-101'), findsOneWidget);
      expect(find.textContaining('Saved to:'), findsOneWidget);
    });

    testWidgets('submitting document comment adds comment to thread', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = MockWorkspaceRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: DocumentDetailScreen(
              projectId: testProjectId,
              documentId: 'doc-01',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Enter comment
      await tester.enterText(
        find.widgetWithText(TextField, 'Ask question on this drawing...'),
        'Is the concrete grade specified as C30 throughout?',
      );
      await tester.pumpAndSettle();

      // Tap send button
      await tester.tap(find.byTooltip('Send Comment'));
      await tester.pumpAndSettle();

      // Verify comment appears in thread
      expect(find.text('Is the concrete grade specified as C30 throughout?'), findsOneWidget);
      expect(find.text('Clarification question submitted.'), findsOneWidget);
    });

    testWidgets('displays conflict dialog when stale revision acknowledgment is attempted', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = MockWorkspaceRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: DocumentDetailScreen(
              projectId: testProjectId,
              documentId: 'doc-01',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Concurrently simulate PM publishing revision 3 on the backend
      await repository.simulatePmPublishNewRevision(
        projectId: testProjectId,
        documentId: 'doc-01',
        newRevisionNumber: 3,
        newVersionLabel: 'v3.0',
        revisionNotes: 'Concurrent PM revision update',
      );

      // Now tap the old "Acknowledge Revision v2.0" button still on screen
      await tester.tap(find.text('Acknowledge Revision v2.0'));
      await tester.pumpAndSettle();

      // Conflict dialog should appear
      expect(find.text('Revision Conflict (409)'), findsOneWidget);
      expect(find.text('Refresh Document'), findsOneWidget);

      // Tap refresh
      await tester.tap(find.text('Refresh Document'));
      await tester.pumpAndSettle();

      // UI updates to Revision v3.0
      expect(find.text('Acknowledge Revision v3.0'), findsOneWidget);
    });

    testWidgets('renders error view when document is not found', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
          child: const MaterialApp(
            home: DocumentDetailScreen(
              projectId: testProjectId,
              documentId: 'doc-nonexistent-999',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Document Not Found'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
    });
  });
}
