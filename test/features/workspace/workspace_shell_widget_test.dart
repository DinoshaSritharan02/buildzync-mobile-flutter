import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/mock_workspace_repository.dart';

import 'package:buildzync_mobile_flutter/features/workspace/presentation/project_workspace_shell.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/active_project_models.dart';

void main() {
  group('ProjectWorkspaceShell Widget (Streamlined Prototype Overview) Tests', () {
    testWidgets('renders Active Project header, 5 tabs, and 3 overview cards only', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(
              MockWorkspaceRepository(),
            ),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-colombo-residence-01'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Header
      expect(find.text('Project Overview'), findsOneWidget);
      expect(find.text('Modern 3-Story Luxury Residence'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);

      // 5 Tabs
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Progress'), findsOneWidget);
      expect(find.text('Docs'), findsOneWidget);
      expect(find.text('Finance'), findsOneWidget);
      expect(find.text('Actions'), findsOneWidget);

      // Only the 3 streamlined Overview cards
      expect(find.text('Overall Progress'), findsOneWidget);
      expect(find.text('Milestone Sequence'), findsOneWidget);
      expect(find.text('Pending Owner Actions'), findsOneWidget);

      // Removed clutter must not appear on Overview
      expect(find.text('Financial Health'), findsNothing);
      expect(find.text('Active Stage'), findsNothing);
      expect(find.text('Quick Actions'), findsNothing);
      expect(find.text('WBS & Milestones'), findsNothing);
      expect(find.text('Project Notices & Alerts'), findsNothing);
    });

    testWidgets(
      'renders DualProgressCard with Contractor Reported and Owner Accepted percentages',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 3600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              workspaceRepositoryProvider.overrideWithValue(
                MockWorkspaceRepository(),
              ),
            ],
            child: const MaterialApp(
              home: ProjectWorkspaceShell(
                projectId: 'proj-colombo-residence-01',
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Verified Accepted'), findsOneWidget);
        expect(find.text('Contractor Reported'), findsWidgets);
        expect(find.text('Owner Accepted'), findsOneWidget);
        expect(find.text('42%'), findsOneWidget);
        expect(find.text('35%'), findsOneWidget);
      },
    );

    testWidgets('renders MilestoneSequenceCard with milestone statuses', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(
              MockWorkspaceRepository(),
            ),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-colombo-residence-01'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Milestone Sequence'), findsOneWidget);
      expect(find.text('Foundation'), findsOneWidget);
      expect(find.text('Completed'), findsWidgets);
      expect(find.text('In Progress'), findsOneWidget);
    });

    testWidgets('renders PendingOwnerActionsCard with actionable review items', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(
              MockWorkspaceRepository(),
            ),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-colombo-residence-01'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Pending Owner Actions'), findsOneWidget);
      expect(find.text('Review'), findsWidgets);
    });

    testWidgets('renders missing-data error view when project is not found', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(
              MockWorkspaceRepository(),
            ),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'missing-project-id'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Project Not Available'), findsOneWidget);
      expect(find.textContaining('missing-project-id'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
    });

    testWidgets('renders loading state when provider takes time', (
      tester,
    ) async {
      final slowRepo = MockWorkspaceRepository(
        simulatedDelay: const Duration(seconds: 2),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [workspaceRepositoryProvider.overrideWithValue(slowRepo)],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-colombo-residence-01'),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading project workspace...'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('Modern 3-Story Luxury Residence'), findsOneWidget);
    });

    testWidgets('empty milestones renders empty fallback message', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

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
        notices: const [],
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

      expect(find.text('No milestones scheduled yet.'), findsOneWidget);
    });

    testWidgets('workspace overview fits a 360dp phone', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(
              MockWorkspaceRepository(),
            ),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-colombo-residence-01'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Overview'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('all workspace tabs fit a 360dp phone', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      for (var tab = 0; tab < 5; tab++) {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(tab),
            overrides: [
              workspaceRepositoryProvider.overrideWithValue(
                MockWorkspaceRepository(),
              ),
            ],
            child: MaterialApp(
              home: ProjectWorkspaceShell(
                projectId: 'proj-colombo-residence-01',
                initialTabIndex: tab,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Tab $tab overflowed');
      }
    });
  });
}
