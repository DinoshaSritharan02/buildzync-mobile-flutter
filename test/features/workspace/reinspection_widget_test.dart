import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import '../../support/mock_workspace_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/published_evidence_revision.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/published_revision_notification.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/rectification_history_entry.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/screens/workspace_notifications_screen.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/evidence_revision_comparison_modal.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/rectification_timeline_widget.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/reinspection_action_panel.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/returned_correction_card.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/widgets/revision_notification_card.dart';

void main() {
  Widget buildTestableWidget(Widget child) {
    return ProviderScope(
      overrides: [workspaceRepositoryProvider.overrideWithValue(MockWorkspaceRepository())],
      child: MaterialApp(
        home: Scaffold(body: child),
      ),
    );
  }

  group('M5-10: Reinspection & Rectification History Widgets', () {
    testWidgets('RectificationTimelineWidget renders chronological history events and notes', (tester) async {
      final entries = [
        RectificationHistoryEntry(
          id: 'hist-1',
          taskId: 'task-01',
          eventType: RectificationEventType.originalPublished,
          timestamp: DateTime.now().subtract(const Duration(days: 2)),
          version: 1,
          actorRole: 'Site Supervisor',
          note: 'Initial evidence publication',
          status: 'Published',
        ),
        RectificationHistoryEntry(
          id: 'hist-2',
          taskId: 'task-01',
          eventType: RectificationEventType.issueFlagged,
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
          version: 1,
          actorRole: 'Project Owner',
          note: 'Mortar alignment is uneven and bricks are cracked.',
          status: 'Open',
          isOwnerAction: true,
        ),
        RectificationHistoryEntry(
          id: 'hist-3',
          taskId: 'task-01',
          eventType: RectificationEventType.republished,
          timestamp: DateTime.now(),
          version: 2,
          actorRole: 'Contractor PM',
          note: 'Re-aligned bricks and applied fresh mortar.',
          status: 'Rectified',
        ),
      ];

      await tester.pumpWidget(buildTestableWidget(
        RectificationTimelineWidget(
          entries: entries,
          initialExpanded: true,
        ),
      ));

      expect(find.text('Rectification History'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      // Verify entries rendered
      expect(find.text('Initial Evidence Published (v1)'), findsOneWidget);
      expect(find.textContaining('Issue Flagged by Owner'), findsOneWidget);
      expect(find.text('Updated Evidence Published (v2)'), findsOneWidget);
      expect(find.textContaining('Mortar alignment is uneven'), findsOneWidget);
    });

    testWidgets('ReturnedCorrectionCard renders amber rework status and reason', (tester) async {
      await tester.pumpWidget(buildTestableWidget(
        const ReturnedCorrectionCard(
          returnReason: 'Supervisor photo resolution is insufficient to verify mortar quality.',
        ),
      ));

      expect(find.text('Correction Returned for Internal Rework'), findsOneWidget);
      expect(find.textContaining('Supervisor photo resolution is insufficient'), findsOneWidget);
      expect(find.byIcon(Icons.assignment_return_outlined), findsOneWidget);
    });

    testWidgets('ReinspectionActionPanel renders comparison and decision buttons', (tester) async {
      bool acceptTapped = false;
      bool flagTapped = false;
      bool compareTapped = false;

      await tester.pumpWidget(buildTestableWidget(
        ReinspectionActionPanel(
          currentVersion: 2,
          isLoading: false,
          onCompareEvidence: () => compareTapped = true,
          onAcceptReinspection: () => acceptTapped = true,
          onFlagFurtherIssue: () => flagTapped = true,
        ),
      ));

      expect(find.text('Reinspection Required — Revision v2'), findsOneWidget);
      expect(find.text('Compare with Previous Evidence'), findsOneWidget);
      expect(find.text('Accept Corrected Work'), findsOneWidget);
      expect(find.text('Flag Issue'), findsOneWidget);

      // Tap Accept
      await tester.tap(find.text('Accept Corrected Work'));
      await tester.pump();
      expect(acceptTapped, isTrue);

      // Tap Flag Issue
      await tester.tap(find.text('Flag Issue'));
      await tester.pump();
      expect(flagTapped, isTrue);

      // Tap Compare
      await tester.tap(find.text('Compare with Previous Evidence'));
      await tester.pump();
      expect(compareTapped, isTrue);
    });

    testWidgets('ReinspectionActionPanel shows loading spinner when action in progress', (tester) async {
      await tester.pumpWidget(buildTestableWidget(
        ReinspectionActionPanel(
          currentVersion: 2,
          isLoading: true,
          onCompareEvidence: () {},
          onAcceptReinspection: () {},
          onFlagFurtherIssue: () {},
        ),
      ));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Processing...'), findsOneWidget);
    });

    testWidgets('RevisionNotificationCard renders unread dot and triggers tap callback', (tester) async {
      bool cardTapped = false;
      final notif = PublishedRevisionNotification(
        id: 'notif-101',
        projectId: 'proj-1',
        milestoneId: 'ms-02',
        taskId: 'task-03',
        revisionNumber: 2,
        title: 'New Evidence Published (v2)',
        message: 'Contractor PM published rectified evidence for Brick Masonry.',
        createdAt: DateTime.now().subtract(const Duration(minutes: 45)),
        isRead: false,
        taskTitle: 'Brick Masonry',
      );

      await tester.pumpWidget(buildTestableWidget(
        RevisionNotificationCard(
          notification: notif,
          onTap: () => cardTapped = true,
        ),
      ));

      expect(find.text('New Evidence Published (v2)'), findsOneWidget);
      expect(find.textContaining('Brick Masonry'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_active), findsOneWidget);

      await tester.tap(find.byType(RevisionNotificationCard));
      await tester.pump();
      expect(cardTapped, isTrue);
    });

    testWidgets('EvidenceRevisionComparisonModal displays previous and current photos', (tester) async {
      final revisions = [
        PublishedEvidenceRevision(
          id: 'rev-1',
          taskId: 'task-03',
          revisionNumber: 1,
          publishedAt: DateTime.now().subtract(const Duration(days: 3)),
          publishedBy: 'Site Supervisor',
          description: 'Initial site foundation photos',
          photoUrls: const ['https://example.com/p1.jpg'],
          status: 'FlaggedDefect',
          isCurrent: false,
          defectNoteAtRevision: 'Mortar lines misaligned on section B',
        ),
        PublishedEvidenceRevision(
          id: 'rev-2',
          taskId: 'task-03',
          revisionNumber: 2,
          publishedAt: DateTime.now().subtract(const Duration(hours: 4)),
          publishedBy: 'Contractor PM',
          description: 'Corrected brick placement with repointing',
          photoUrls: const ['https://example.com/p2.jpg'],
          status: 'CurrentPublished',
          isCurrent: true,
        ),
      ];

      await tester.pumpWidget(buildTestableWidget(
        EvidenceRevisionComparisonModal(
          taskTitle: 'Brick Masonry',
          revisions: revisions,
          currentPhotos: const ['https://example.com/p2.jpg'],
          currentVersion: 2,
        ),
      ));

      expect(find.text('Evidence Revision Comparison'), findsOneWidget);
      expect(find.textContaining('Brick Masonry'), findsOneWidget);
      expect(find.text('Current Published Evidence (v2)'), findsOneWidget);
      expect(find.text('Previous Revision (v1)'), findsOneWidget);
      expect(find.textContaining('Mortar lines misaligned on section B'), findsOneWidget);
    });

    testWidgets('WorkspaceNotificationsScreen renders filter chips and list', (tester) async {
      await tester.pumpWidget(buildTestableWidget(
        const WorkspaceNotificationsScreen(
          projectId: 'proj-colombo-residence-01',
        ),
      ));

      await tester.pumpAndSettle();

      expect(find.text('Evidence Notifications'), findsOneWidget);
      expect(find.textContaining('All'), findsOneWidget);
      expect(find.textContaining('Unread'), findsOneWidget);

      // Verify notification cards are rendered
      expect(find.byType(RevisionNotificationCard), findsWidgets);
    });
  });
}
