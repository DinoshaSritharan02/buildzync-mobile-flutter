import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import '../../support/mock_workspace_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/documents_tab_view.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/modern_document_viewer_modal.dart';

void main() {
  group('DocumentsTabView (OWN-SCR-021 / M6-07) Widget Tests', () {
    const testProjectId = 'proj-colombo-residence-01';

    testWidgets('renders Published Documents header, official files count, and category chips', (tester) async {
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
            home: Scaffold(
              body: DocumentsTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Published Documents'), findsOneWidget);
      expect(find.textContaining('Official Files'), findsOneWidget);

      // Verify category filter chips
      expect(find.widgetWithText(ChoiceChip, 'All'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Architectural'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Structural'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'MEP'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Lab Reports'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Contracts'), findsOneWidget);
    });

    testWidgets('renders published documents cards and excludes private drafts', (tester) async {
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
            home: Scaffold(
              body: DocumentsTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Ground Floor Structural Framing Plan'), findsOneWidget);
      expect(find.text('Main Architectural Layout & Elevations'), findsOneWidget);
      expect(find.text('Ready-Mix Concrete Grade 30 28-Day Strength Test'), findsOneWidget);
      expect(find.text('MEP Electrical Conduit Routing Schematics'), findsOneWidget);

      // doc-05 is a private PM draft and must NOT be visible
      expect(find.text('Contractor Cost Breakdown & Markups (Internal Only)'), findsNothing);
    });

    testWidgets('displays Requires Owner Revision Acknowledgment banner when pending', (tester) async {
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
            home: Scaffold(
              body: DocumentsTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // doc-01 requires acknowledgment
      expect(find.text('Requires Owner Revision Acknowledgment'), findsOneWidget);
    });

    testWidgets('filters documents when tapping category chip', (tester) async {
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
            home: Scaffold(
              body: DocumentsTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Lab Reports chip
      await tester.tap(find.widgetWithText(ChoiceChip, 'Lab Reports'));
      await tester.pumpAndSettle();

      // Only Lab Report document visible
      expect(find.text('Ready-Mix Concrete Grade 30 28-Day Strength Test'), findsOneWidget);
      expect(find.text('Ground Floor Structural Framing Plan'), findsNothing);
      expect(find.text('Main Architectural Layout & Elevations'), findsNothing);

      // Tap Contracts chip (empty in fixture)
      await tester.tap(find.widgetWithText(ChoiceChip, 'Contracts'));
      await tester.pumpAndSettle();

      expect(find.text('No documents published in this category.'), findsOneWidget);
    });

    testWidgets('tapping Preview button launches ModernDocumentViewerModal', (tester) async {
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
            home: Scaffold(
              body: DocumentsTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap the first Preview button
      final previewButtons = find.widgetWithText(OutlinedButton, 'Preview');
      expect(previewButtons, findsWidgets);

      await tester.tap(previewButtons.first);
      await tester.pumpAndSettle();

      // Modal is visible
      expect(find.byType(ModernDocumentViewerModal), findsOneWidget);
      expect(find.text('Sample Document — Test Data'), findsOneWidget);
      expect(find.text('Download File'), findsOneWidget);
    });

    testWidgets('tapping Preview on unsupported DWG format displays honest fallback view', (tester) async {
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
            home: Scaffold(
              body: DocumentsTabView(projectId: testProjectId),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find DWG card
      expect(find.text('Structural Steel Column Details (DWG)'), findsOneWidget);
      final previewButtons = find.widgetWithText(OutlinedButton, 'Preview');
      await tester.tap(previewButtons.last);
      await tester.pumpAndSettle();

      expect(find.byType(ModernDocumentViewerModal), findsOneWidget);
      expect(find.text('Preview Not Supported'), findsOneWidget);
      expect(find.textContaining('cannot be rendered in-app'), findsOneWidget);
    });
  });
}
