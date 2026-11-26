import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/project_workspace_shell.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  late MockWorkspaceRepository repository;

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  Widget buildActionsHubTestWidget({required String projectId}) {
    return ProviderScope(
      overrides: [
        workspaceRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        home: ProjectWorkspaceShell(
          projectId: projectId,
          initialTabIndex: 4,
        ),
      ),
    );
  }

  group('OWN-SCR-025: Actions Hub Digital Handover Card Tests', () {
    testWidgets('renders Digital Handover card with Ready for Review badge for Project A', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildActionsHubTestWidget(projectId: 'proj-colombo-residence-01'));
      await tester.pumpAndSettle();

      expect(find.text('Digital Handover Review'), findsOneWidget);
      expect(
        find.text('Closeout checklist, as-built drawings & warranty (OWN-SCR-031)'),
        findsOneWidget,
      );
      expect(find.text('Ready for Review'), findsOneWidget);
    });

    testWidgets('renders Returned for Correction badge when package was returned', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Pre-set returned state on Project A
      await repository.returnHandoverForRectification(
        projectId: 'proj-colombo-residence-01',
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
        reason: 'Missing certificates',
      );

      await tester.pumpWidget(buildActionsHubTestWidget(projectId: 'proj-colombo-residence-01'));
      await tester.pumpAndSettle();

      expect(find.text('Digital Handover Review'), findsOneWidget);
      expect(find.text('Returned for Correction'), findsOneWidget);
    });

    testWidgets('renders Completed badge when package was finalized', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Pre-set acknowledged & completed state on Project A
      await repository.acknowledgeHandoverPackage(
        projectId: 'proj-colombo-residence-01',
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
      );
      await repository.simulateBackendCompleteProject(
        projectId: 'proj-colombo-residence-01',
        packageId: 'handover-colombo-01',
      );

      await tester.pumpWidget(buildActionsHubTestWidget(projectId: 'proj-colombo-residence-01'));
      await tester.pumpAndSettle();

      expect(find.text('Digital Handover Review'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);
    });
  });
}
