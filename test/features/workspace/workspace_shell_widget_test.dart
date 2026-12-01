import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/mock_workspace_repository.dart';

import 'package:buildzync_mobile_flutter/features/workspace/presentation/project_workspace_shell.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/active_project_models.dart';

void main() {
  group('ProjectWorkspaceShell Widget (Dev6 M4-07 & M0-14) Tests', () {
    testWidgets('renders Active Project data, hero header, and 5 tabs', (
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

      // Settle async future
      await tester.pumpAndSettle();

      // Check Project Hero Header
      expect(find.text('Modern 3-Story Luxury Residence'), findsWidgets);
      expect(find.text('PrimeBuild Construction Ltd'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Havelock Road, Colombo 05'), findsOneWidget);

      // Check 5 Tabs
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Progress'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Finance'), findsOneWidget);
      expect(find.text('Actions'), findsOneWidget);

      // Check M4-07 Executive Overview Sections
      expect(find.text('Progress Breakdown'), findsOneWidget);
      expect(find.text('Financial Health'), findsOneWidget);
      expect(find.text('Active Stage'), findsOneWidget);
      expect(find.text('Quick Actions'), findsOneWidget);
      expect(find.text('WBS & Milestones'), findsOneWidget);
      expect(find.text('Project Notices & Alerts'), findsOneWidget);
    });

    testWidgets(
      'renders DualProgressCard and FinancialKpiCard with correct LKR formatting',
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

        // Dual progress percentage labels
        expect(find.text('42%'), findsWidgets);
        expect(find.text('35%'), findsWidgets);
        expect(find.text('+7% Pending Review'), findsOneWidget);

        // Financial KPIs
        expect(find.text('Approved Contract'), findsOneWidget);
        expect(find.text('Verified Paid'), findsOneWidget);
        expect(find.text('Remaining Balance'), findsOneWidget);
        expect(find.text('LKR 34,500,000.00'), findsOneWidget);
        expect(find.text('LKR 12,000,000.00'), findsOneWidget);
        expect(find.text('LKR 22,500,000.00'), findsOneWidget);
      },
    );

    testWidgets('renders Active Stage Card with task details and target date', (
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

      // Current stage: First Floor Superstructure
      expect(find.text('PHASE 03'), findsWidgets);
      expect(find.text('First Floor Superstructure'), findsWidgets);
      expect(find.text('Target: 30 Nov 2026'), findsWidgets);
      expect(find.text('1 Issue Flagged'), findsWidgets);
      expect(find.text('View Tasks'), findsOneWidget);
    });

    testWidgets('taps on View Tasks jumps to Progress tab', (tester) async {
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

      // Tap View Tasks in Active Stage card
      await tester.tap(find.text('View Tasks'));
      await tester.pumpAndSettle();

      // Progress tab should now be visible with M5-09 OwnerProgressTabView
      expect(find.text('Construction Milestones'), findsOneWidget);
    });

    testWidgets('quick actions grid navigates across workspace tabs', (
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

      // Tap Drawings & Vault
      await tester.tap(find.text('Drawings & Vault'));
      await tester.pumpAndSettle();
      expect(find.text('Published Documents'), findsOneWidget);

      // Switch back to Overview
      await tester.tap(find.text('Overview'));
      await tester.pumpAndSettle();

      // Tap Payment Claims
      await tester.tap(find.text('Payment Claims'));
      await tester.pumpAndSettle();
      expect(find.text('Financial Health & Claims'), findsOneWidget);

      // Switch back to Overview
      await tester.tap(find.text('Overview'));
      await tester.pumpAndSettle();

      // Tap Finish Decisions
      await tester.tap(find.text('Finish Decisions'));
      await tester.pumpAndSettle();
      expect(
        find.text('Owner Decision Centre & Project Actions'),
        findsOneWidget,
      );
    });

    testWidgets(
      'WBS Milestones expand/collapse reveals tasks and flagged issue discrepancy reason',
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

        // Milestone 3 is auto-expanded in default state
        expect(find.text('Brick Masonry & Conduit Layout'), findsOneWidget);
        expect(
          find.textContaining('Discrepancy in conduit alignment near DB panel'),
          findsOneWidget,
        );

        // Tap on Foundation & Substructure milestone to expand it
        await tester.tap(find.text('Foundation & Substructure'));
        await tester.pumpAndSettle();

        // Foundation tasks now visible
        expect(find.text('Site Clearing & Bulk Excavation'), findsOneWidget);
        expect(find.text('Reinforced Concrete Footings'), findsOneWidget);
      },
    );

    testWidgets('WBS filter chips filter milestones by status', (tester) async {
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

      // Tap Accepted filter
      await tester.tap(find.text('Accepted (2)'));
      await tester.pumpAndSettle();

      // Only accepted milestones shown
      expect(find.text('Foundation & Substructure'), findsOneWidget);
      expect(find.text('Ground Floor Superstructure'), findsOneWidget);

      // Tap Pending filter
      await tester.tap(find.text('Pending (2)'));
      await tester.pumpAndSettle();

      expect(find.text('Roofing & MEP Rough-in'), findsOneWidget);
      expect(find.text('Finishes, Fixtures & External'), findsOneWidget);
    });

    testWidgets(
      'renders Project Notices section with quality, milestone and finance notices',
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

        expect(find.text('Quality Rework Notice: Milestone 3'), findsOneWidget);
        expect(find.text('Upcoming Milestone Target Date'), findsOneWidget);
        expect(find.text('Payment Acknowledged & Reconciled'), findsOneWidget);
      },
    );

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

      // Check Error Fallback View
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

      // Initial pump without settling should show loading view
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading project workspace...'), findsOneWidget);

      // Advance time and settle
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Project data now visible
      expect(find.text('Modern 3-Story Luxury Residence'), findsWidgets);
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

      expect(
        find.text('No active construction stage scheduled.'),
        findsOneWidget,
      );
      expect(
        find.text('No milestones matching selected filter.'),
        findsOneWidget,
      );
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
      await tester.drag(find.byType(NestedScrollView), const Offset(0, -520));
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
