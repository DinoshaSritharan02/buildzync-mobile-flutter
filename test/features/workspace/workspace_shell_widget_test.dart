import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/project_workspace_shell.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/mock/fixtures/active_project_fixture.dart';

void main() {
  group('ProjectWorkspaceShell Widget (Dev6 M0-14) Tests', () {
    testWidgets('renders Active Project data, hero header, and 5 tabs', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-colombo-residence-01'),
          ),
        ),
      );

      // Settle async future
      await tester.pumpAndSettle();

      // Check Project Hero Header
      expect(find.text('Modern 3-Story Luxury Residence'), findsOneWidget);
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);
      expect(find.text('Havelock Road, Colombo 05'), findsOneWidget);

      // Check 5 Tabs
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Progress'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Finance'), findsOneWidget);
      expect(find.text('Actions'), findsOneWidget);

      // Check Overview tab contents (Milestones)
      expect(find.text('Project Milestones'), findsOneWidget);
      expect(find.text('Foundation & Substructure'), findsOneWidget);
      expect(find.text('Ground Floor Superstructure'), findsOneWidget);
    });

    testWidgets('renders missing-data error view when project is not found', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'missing-project-id'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Check Error Fallback View
      expect(find.text('Project Not Available'), findsOneWidget);
      expect(find.textContaining('missing-project-id'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
    });

    testWidgets('renders loading state when provider takes time', (tester) async {
      final slowRepo = MockWorkspaceRepository(
        simulatedDelay: const Duration(seconds: 2),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(slowRepo),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-colombo-residence-01'),
          ),
        ),
      );

      // Initial pump without settling should show loading view
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading project workspace...'), findsOneWidget);

      // Advance time and settle
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Project data now visible
      expect(find.text('Modern 3-Story Luxury Residence'), findsOneWidget);
    });

    testWidgets('switching tabs renders corresponding tab views', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-colombo-residence-01'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Progress Tab
      await tester.tap(find.text('Progress'));
      await tester.pumpAndSettle();
      expect(find.text('Progress & Quality Inspections'), findsOneWidget);
      expect(find.text('Assigned to Dev6 (OWN-SCR-019..020)'), findsOneWidget);

      // Tap Documents Tab
      await tester.tap(find.text('Documents'));
      await tester.pumpAndSettle();
      expect(find.text('Drawings & Documents Vault'), findsOneWidget);

      // Tap Finance Tab
      await tester.tap(find.text('Finance'));
      await tester.pumpAndSettle();
      expect(find.text('Milestone Claims & Bank Proofs'), findsOneWidget);

      // Tap Actions Tab
      await tester.tap(find.text('Actions'));
      await tester.pumpAndSettle();
      expect(find.text('Finish Selections & Variations'), findsOneWidget);
    });

    testWidgets('empty milestones renders empty fallback message', (tester) async {
      final emptyProject = ActiveProjectModel(
        id: 'proj-empty-milestones',
        title: 'Empty Milestones Project',
        siteLocation: 'Kandy',
        contractorName: 'Test Builders',
        contractorGrade: 'C4',
        status: 'ACTIVE',
        contractAmountMinorUnits: 100000000,
        claimedAmountMinorUnits: 0,
        paidAmountMinorUnits: 0,
        reportedProgress: 0.0,
        acceptedProgress: 0.0,
        startDate: DateTime(2026, 1, 1),
        targetCompletionDate: DateTime(2026, 12, 31),
        milestones: const [],
      );

      final customRepo = MockWorkspaceRepository(
        initialProjects: {'proj-empty-milestones': emptyProject},
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(customRepo),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-empty-milestones'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No milestones scheduled for this project.'), findsOneWidget);
    });
  });
}
