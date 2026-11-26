import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/access_denied_screen.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/digital_handover_screen.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/modern_document_viewer_modal.dart';

void main() {
  late MockWorkspaceRepository repository;
  const projectReady = 'proj-colombo-residence-01';
  const projectIncomplete = 'proj-incomplete-01';
  const projectReturned = 'proj-returned-01';
  const projectCompleted = 'proj-completed-01';
  const projectRestricted = 'project-beta-restricted';

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  Widget buildHandoverTestWidget({required String projectId}) {
    return ProviderScope(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        home: DigitalHandoverScreen(projectId: projectId),
      ),
    );
  }

  group('OWN-SCR-031: Digital Handover Screen Widget Tests', () {
    testWidgets('renders package header, version, final stage chip and dossier summary', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectReady));
      await tester.pumpAndSettle();

      expect(find.text('Digital Handover Review'), findsOneWidget);
      expect(find.byKey(const Key('handover_package_title')), findsOneWidget);
      expect(find.text('Final Stage'), findsOneWidget);
      expect(find.textContaining('Submitted on'), findsOneWidget);
      expect(find.textContaining('Official Handover Dossier'), findsOneWidget);
    });

    testWidgets('renders completion checklist and tapping item opens document viewer modal', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectReady));
      await tester.pumpAndSettle();

      expect(find.text('Completion & Closeout Checklist'), findsOneWidget);
      expect(find.text('5/5 Complete'), findsOneWidget);
      expect(find.text('Certificate of Conformity (COC)'), findsOneWidget);

      // Tap checklist item to view statutory certificate
      final itemFinder = find.byKey(const Key('handover_checklist_item_chk-01'));
      expect(itemFinder, findsOneWidget);
      await tester.tap(itemFinder);
      await tester.pumpAndSettle();

      // ModernDocumentViewerModal opens
      expect(find.byType(ModernDocumentViewerModal), findsOneWidget);
      expect(find.text('COC-Kandy-2026.pdf'), findsWidgets);

      // Close modal
      final closeBtn = find.byIcon(Icons.close);
      if (closeBtn.evaluate().isNotEmpty) {
        await tester.tap(closeBtn.first);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('renders warranties, as-built drawings and manuals with preview buttons', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectReady));
      await tester.pumpAndSettle();

      expect(find.text('Warranties & Guarantees'), findsOneWidget);
      expect(find.text('2 Documents'), findsNWidgets(3)); // 2 for warranties, 2 for as-built, 2 for manuals
      expect(find.text('10-Year Structural Guarantee Certificate.pdf'), findsOneWidget);
      expect(find.text('As-Built Architectural Plans.pdf'), findsOneWidget);
      expect(find.text('Solar PV & Hybrid Inverter Manual.pdf'), findsOneWidget);

      // Tap document preview button
      final docFinder = find.byKey(const Key('handover_doc_doc-w-01'));
      expect(docFinder, findsOneWidget);
      await tester.tap(docFinder);
      await tester.pumpAndSettle();

      expect(find.byType(ModernDocumentViewerModal), findsOneWidget);

      // Close modal
      final closeBtn = find.byIcon(Icons.close);
      if (closeBtn.evaluate().isNotEmpty) {
        await tester.tap(closeBtn.first);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('incomplete package displays statutory warning and blocks acknowledgment', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectIncomplete));
      await tester.pumpAndSettle();

      expect(find.textContaining('Statutory closeout checklist is incomplete'), findsOneWidget);
      expect(find.text('Outstanding Defects (Retained Liability)'), findsOneWidget);
      expect(find.textContaining('Defect #14'), findsOneWidget);

      // Tap acknowledge button when incomplete
      final ackBtn = find.byKey(const Key('handover_acknowledge_button'));
      expect(ackBtn, findsOneWidget);
      await tester.tap(ackBtn);
      await tester.pumpAndSettle();

      // Displays blocking SnackBar
      expect(find.textContaining('Cannot acknowledge: Statutory completion checklist items are incomplete.'), findsOneWidget);
    });

    testWidgets('ready package allows return for rectification with mandatory reason (Form F11)', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectReady));
      await tester.pumpAndSettle();

      // Tap Return for Rectification
      final returnBtn = find.byKey(const Key('handover_return_button'));
      expect(returnBtn, findsOneWidget);
      await tester.tap(returnBtn);
      await tester.pumpAndSettle();

      // Form F11 dialog opens
      expect(find.byKey(const Key('handover_return_dialog')), findsOneWidget);

      // Clear input and try to submit empty reason
      final reasonField = find.byKey(const Key('handover_return_reason_field'));
      await tester.enterText(reasonField, '');
      final submitReturnBtn = find.byKey(const Key('handover_return_submit_button'));
      await tester.tap(submitReturnBtn);
      await tester.pumpAndSettle();

      // Validation error shown
      expect(find.text('Please provide a specific rectification reason.'), findsOneWidget);

      // Enter valid reason and submit
      await tester.enterText(reasonField, 'Roof flashing requires sealant re-application.');
      await tester.tap(submitReturnBtn);
      await tester.pumpAndSettle();

      // Dialog dismissed and success SnackBar displayed
      expect(find.byKey(const Key('handover_return_dialog')), findsNothing);
      expect(find.textContaining('returned to contractor for rectification'), findsOneWidget);

      // Renders returned banner
      expect(find.byKey(const Key('handover_returned_banner')), findsOneWidget);
    });

    testWidgets('returned package displays amber alert banner with return reason', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectReturned));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('handover_returned_banner')), findsOneWidget);
      expect(find.text('Returned to Contractor for Rectification'), findsOneWidget);
      expect(find.byKey(const Key('handover_return_reason_text')), findsOneWidget);
      expect(find.byKey(const Key('handover_accept_after_rectification_button')), findsOneWidget);
      expect(find.byKey(const Key('handover_return_again_button')), findsOneWidget);
    });

    testWidgets('acknowledging package shows exact-version confirmation dialog and triggers flow', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectReady));
      await tester.pumpAndSettle();

      // Tap Acknowledge
      final ackBtn = find.byKey(const Key('handover_acknowledge_button'));
      await tester.tap(ackBtn);
      await tester.pumpAndSettle();

      // Confirmation dialog opens
      expect(find.text('Acknowledge Package v1'), findsOneWidget);
      expect(find.textContaining('acknowledging Handover Package v1'), findsOneWidget);

      // Confirm
      final confirmBtn = find.byKey(const Key('handover_confirm_acknowledge_button'));
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Success SnackBar and contractor review portal prompts
      expect(find.textContaining('successfully acknowledged!'), findsOneWidget);
      expect(find.text('Contractor Review Portal'), findsOneWidget);
    });

    testWidgets('completed project displays completed banner and platform-verified review card', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectCompleted));
      await tester.pumpAndSettle();

      expect(find.text('Project officially completed & closed out.'), findsOneWidget);
      expect(find.byKey(const Key('handover_verified_review_card')), findsOneWidget);
      expect(find.text('Platform-Verified Review'), findsOneWidget);
      expect(find.byKey(const Key('handover_review_comment_text')), findsOneWidget);
      expect(find.byKey(const Key('handover_edit_review_button')), findsOneWidget);
    });

    testWidgets('Contractor Review Portal modal submits 5-star rating with tags and comments', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectCompleted));
      await tester.pumpAndSettle();

      // Tap Edit Rating & Comments
      final editBtn = find.byKey(const Key('handover_edit_review_button'));
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      // Review portal sheet opens
      expect(find.text('Contractor Review Portal'), findsOneWidget);
      expect(find.text('HANDOVER ACKNOWLEDGED'), findsOneWidget);

      // Tap 5 stars
      final star5 = find.byKey(const Key('handover_star_5'));
      expect(star5, findsOneWidget);
      await tester.tap(star5);
      await tester.pumpAndSettle();

      expect(find.textContaining('Exceptional Craftsmanship'), findsOneWidget);

      // Toggle highlight chip
      final chipFinder = find.widgetWithText(FilterChip, 'On-Time Delivery');
      expect(chipFinder, findsOneWidget);
      await tester.tap(chipFinder);
      await tester.pumpAndSettle();

      // Enter review comment
      final commentField = find.byKey(const Key('handover_review_comment_field'));
      await tester.enterText(commentField, 'Superb finish quality and seamless handover.');

      // Submit
      final submitBtn = find.byKey(const Key('handover_submit_review_button'));
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Modal closes and success SnackBar shown
      expect(find.textContaining('review submitted for platform verification'), findsOneWidget);
    });

    testWidgets('accessing unauthorized restricted project renders AccessDeniedScreen (403)', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectRestricted));
      await tester.pumpAndSettle();

      expect(find.byType(AccessDeniedScreen), findsOneWidget);
      expect(find.text('Cross-Project Access Denied'), findsOneWidget);
      expect(find.textContaining('Access denied'), findsOneWidget);
    });

    testWidgets('accessing unknown project without explicit membership renders AccessDeniedScreen (403)', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: 'unrelated-valid-project-999'));
      await tester.pumpAndSettle();

      expect(find.byType(AccessDeniedScreen), findsOneWidget);
      expect(find.text('Cross-Project Access Denied'), findsOneWidget);
    });

    testWidgets('simulation toolbar is hidden when enableSimulationToolbar is false', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: DigitalHandoverScreen(
              projectId: projectReady,
              enableSimulationToolbar: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('handover_simulate_backend_complete_button')), findsNothing);
    });

    testWidgets('renders chronological history timeline card', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildHandoverTestWidget(projectId: projectReady));
      await tester.pumpAndSettle();

      expect(find.text('Handover & Completion History'), findsOneWidget);
      expect(find.textContaining('Events'), findsOneWidget);
      expect(find.textContaining('Handover dossier compiled'), findsOneWidget);
    });
  });
}
