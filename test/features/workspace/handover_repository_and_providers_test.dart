import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/digital_handover_package.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  late MockWorkspaceRepository repository;
  const projectReady = 'proj-colombo-residence-01';
  const projectIncomplete = 'proj-incomplete-01';
  const projectReturned = 'proj-returned-01';
  const projectRevised = 'proj-revised-01';
  const projectCompleted = 'proj-completed-01';
  const projectRestricted = 'project-beta-restricted';

  setUp(() {
    repository = MockWorkspaceRepository();
  });

  group('M8-03 Handover Repository Contracts, State Invariants & Security', () {
    test('getDigitalHandoverPackage returns published ready package for Project A', () async {
      final package = await repository.getDigitalHandoverPackage(projectReady);
      expect(package.id, 'handover-colombo-01');
      expect(package.projectId, projectReady);
      expect(package.version, 1);
      expect(package.status, HandoverStatus.published);
      expect(package.checklistItems.length, 5);
      expect(package.warrantyDocuments.length, 2);
      expect(package.asBuiltDrawings.length, 2);
      expect(package.operationManuals.length, 2);
      expect(package.outstandingDefects, isEmpty);
      expect(package.areAllRequiredChecklistItemsComplete, isTrue);
      expect(package.canAcknowledge, isTrue);
    });

    test('getDigitalHandoverPackage returns incomplete package for Project B', () async {
      final package = await repository.getDigitalHandoverPackage(projectIncomplete);
      expect(package.id, 'handover-incomplete-01');
      expect(package.status, HandoverStatus.published);
      expect(package.checklistItems.any((c) => !c.isCompleted && c.isRequired), isTrue);
      expect(package.outstandingDefects.length, 1);
      expect(package.areAllRequiredChecklistItemsComplete, isFalse);
      expect(package.canAcknowledge, isFalse);
    });

    test('getDigitalHandoverPackage returns returned package with reason for Project C', () async {
      final package = await repository.getDigitalHandoverPackage(projectReturned);
      expect(package.id, 'handover-returned-01');
      expect(package.status, HandoverStatus.returnedForCompletion);
      expect(package.returnReason, isNotNull);
      expect(package.returnReason, contains('drainage inspection'));
    });

    test('getDigitalHandoverPackage returns revised package v2 for Project D', () async {
      final package = await repository.getDigitalHandoverPackage(projectRevised);
      expect(package.id, 'handover-revised-01');
      expect(package.version, 2);
      expect(package.status, HandoverStatus.published);

      final history = await repository.getHandoverHistory(projectRevised);
      expect(history.any((e) => e.eventType == HandoverEventType.returned), isTrue);
      expect(history.any((e) => e.eventType == HandoverEventType.revisedPublished), isTrue);
    });

    test('getDigitalHandoverPackage returns completed package with rating for Project E', () async {
      final package = await repository.getDigitalHandoverPackage(projectCompleted);
      expect(package.id, 'handover-completed-01');
      expect(package.status, HandoverStatus.completed);
      expect(package.acknowledgedAt, isNotNull);
      expect(package.ownerRating, 5.0);
      expect(package.ownerReviewComment, contains('Exceptional'));
    });

    test('throws ForbiddenException when accessing unauthorized restricted project', () async {
      expect(
        () => repository.getDigitalHandoverPackage(projectRestricted),
        throwsA(isA<ForbiddenException>()),
      );
      expect(
        () => repository.getHandoverHistory(projectRestricted),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('throws ForbiddenException when accessing unknown or unrelated project without explicit membership', () async {
      const unknownProject = 'unrelated-valid-project-999';
      expect(
        () => repository.getDigitalHandoverPackage(unknownProject),
        throwsA(isA<ForbiddenException>()),
      );
      expect(
        () => repository.getHandoverHistory(unknownProject),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('throws ForbiddenException when accessing unpublished draft package', () async {
      const projectDraft = 'proj-draft-01';
      expect(
        () => repository.getDigitalHandoverPackage(projectDraft),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('throws ForbiddenException after project membership is revoked', () async {
      // Initially authorized
      final initial = await repository.getDigitalHandoverPackage(projectReady);
      expect(initial.id, 'handover-colombo-01');

      // Revoke membership
      repository.revokeProjectMembership(projectReady);

      await expectLater(
        repository.getDigitalHandoverPackage(projectReady),
        throwsA(isA<ForbiddenException>()),
      );

      // Restore membership for subsequent tests
      repository.grantProjectMembership(projectReady);
    });

    test('enforces resource-level project binding: throws on forged packageId or foreign package', () async {
      // Forged packageId in acknowledgeHandoverPackage
      expect(
        () => repository.acknowledgeHandoverPackage(
          projectId: projectReady,
          packageId: 'forged-package-999',
          expectedVersion: 1,
        ),
        throwsA(isA<NotFoundException>()),
      );

      // Package belonging to another project passed in acknowledgeHandoverPackage
      expect(
        () => repository.acknowledgeHandoverPackage(
          projectId: projectReady,
          packageId: 'handover-incomplete-01',
          expectedVersion: 1,
        ),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('throws ConflictException on wrong-version acknowledgment attempt', () async {
      expect(
        () => repository.acknowledgeHandoverPackage(
          projectId: projectReady,
          packageId: 'handover-colombo-01',
          expectedVersion: 99,
        ),
        throwsA(isA<ConflictException>()),
      );
    });

    test('throws StateError on partial/incomplete package acknowledgment attempt', () async {
      expect(
        () => repository.acknowledgeHandoverPackage(
          projectId: projectIncomplete,
          packageId: 'handover-incomplete-01',
          expectedVersion: 1,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('throws ArgumentError on empty or whitespace return reason', () async {
      expect(
        () => repository.returnHandoverForRectification(
          projectId: projectReady,
          packageId: 'handover-colombo-01',
          expectedVersion: 1,
          reason: '',
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => repository.returnHandoverForRectification(
          projectId: projectReady,
          packageId: 'handover-colombo-01',
          expectedVersion: 1,
          reason: '   ',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('returnHandoverForRectification transitions status and records history event', () async {
      final updated = await repository.returnHandoverForRectification(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
        reason: 'Please provide certified structural compliance seal.',
      );

      expect(updated.status, HandoverStatus.returnedForCompletion);
      expect(updated.returnReason, 'Please provide certified structural compliance seal.');
      expect(updated.returnedAt, isNotNull);

      final history = await repository.getHandoverHistory(projectReady);
      final lastEvent = history.last;
      expect(lastEvent.eventType, HandoverEventType.returned);
      expect(lastEvent.actorRole, 'Project Owner');
      expect(lastEvent.summary, contains('returned Handover Package'));
      expect(lastEvent.details, contains('structural compliance seal'));
    });

    test('acknowledgeHandoverPackage transitions status to acknowledged with exact version', () async {
      final updated = await repository.acknowledgeHandoverPackage(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
      );

      expect(updated.status, HandoverStatus.acknowledged);
      expect(updated.acknowledgedAt, isNotNull);

      final history = await repository.getHandoverHistory(projectReady);
      final lastEvent = history.last;
      expect(lastEvent.eventType, HandoverEventType.acknowledged);
      expect(lastEvent.actorRole, 'Project Owner');
    });

    test('acknowledgeHandoverPackage handles duplicate acknowledgment idempotently', () async {
      // First ack
      await repository.acknowledgeHandoverPackage(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
        idempotencyKey: 'idemp-ack-01',
      );

      // Replay ack
      final replayed = await repository.acknowledgeHandoverPackage(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
        idempotencyKey: 'idemp-ack-01',
      );

      expect(replayed.status, HandoverStatus.acknowledged);
    });

    test('simulatePmPublishRevisedHandover increments version and updates checklist', () async {
      // Return package first
      await repository.returnHandoverForRectification(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
        reason: 'Minor rectifications required',
      );

      final current = await repository.getDigitalHandoverPackage(projectReady);
      await repository.simulatePmPublishRevisedHandover(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        newVersion: 2,
        revisedChecklist: current.checklistItems.map((c) => c.copyWith(isCompleted: true)).toList(),
        publicationNote: 'All rectifications verified by Lead PM.',
      );

      final revised = await repository.getDigitalHandoverPackage(projectReady);
      expect(revised.version, 2);
      expect(revised.status, HandoverStatus.published);
      expect(revised.areAllRequiredChecklistItemsComplete, isTrue);

      final history = await repository.getHandoverHistory(projectReady);
      expect(history.any((e) => e.eventType == HandoverEventType.revisedPublished), isTrue);
    });

    test('simulateBackendCompleteProject enforces completion business gates', () async {
      // Gate 1 Negative Test: Cannot complete unacknowledged package (Project A is still published)
      expect(
        () => repository.simulateBackendCompleteProject(
          projectId: projectReady,
          packageId: 'handover-colombo-01',
        ),
        throwsA(isA<StateError>()),
      );

      // Gate 2 Negative Test: Cannot complete package with outstanding defects
      expect(
        () => repository.simulateBackendCompleteProject(
          projectId: projectIncomplete,
          packageId: 'handover-incomplete-01',
        ),
        throwsA(isA<StateError>()),
      );

      // Gate 3 Positive Test: Complete acknowledged package with zero defects and complete checklist
      await repository.acknowledgeHandoverPackage(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
      );

      await repository.simulateBackendCompleteProject(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
      );

      final completed = await repository.getDigitalHandoverPackage(projectReady);
      expect(completed.status, HandoverStatus.completed);

      final history = await repository.getHandoverHistory(projectReady);
      expect(history.any((e) => e.eventType == HandoverEventType.projectCompleted), isTrue);
    });

    test('submitContractorReview enforces eligibility gates and persists API v2.4 ReviewCreateRequest DTO', () async {
      // Negative Test: Attempting review on unacknowledged package (Project D is in published state)
      expect(
        () => repository.submitContractorReview(
          projectId: projectRevised,
          packageId: 'handover-revised-01',
          overallRating: 5,
          reviewComment: 'Premature review',
        ),
        throwsA(isA<StateError>()),
      );

      // Positive Test on acknowledged package
      await repository.acknowledgeHandoverPackage(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
      );

      final updated = await repository.submitContractorReview(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        overallRating: 5,
        punctualityRating: 4,
        qualityRating: 5,
        budgetRating: 4,
        reviewComment: 'Outstanding execution and timely handover!',
      );

      expect(updated.ownerRating, 5.0);
      expect(updated.punctualityRating, 4);
      expect(updated.qualityRating, 5);
      expect(updated.budgetRating, 4);
      expect(updated.ownerReviewComment, 'Outstanding execution and timely handover!');
      // Platform verification is NOT assumed; starts as false until authoritative backend verification
      expect(updated.isReviewVerifiedByPlatform, isFalse);

      // Out of range validation
      expect(
        () => repository.submitContractorReview(
          projectId: projectReady,
          packageId: 'handover-colombo-01',
          overallRating: 0,
          reviewComment: 'Too low',
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => repository.submitContractorReview(
          projectId: projectReady,
          packageId: 'handover-colombo-01',
          overallRating: 6,
          reviewComment: 'Too high',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('M8-03 Handover Riverpod Providers & Action Notifier', () {
    test('workspaceHandoverStatusBadgeProvider returns correct badge for each status', () async {
      final containerRef = ProviderContainer(
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(containerRef.dispose);

      // Project A: Published
      await containerRef.read(workspaceHandoverProvider(projectReady).future);
      final badgeA = containerRef.read(workspaceHandoverStatusBadgeProvider(projectReady));
      expect(badgeA, 'Ready for Review');

      // Project C: Returned
      await containerRef.read(workspaceHandoverProvider(projectReturned).future);
      final badgeC = containerRef.read(workspaceHandoverStatusBadgeProvider(projectReturned));
      expect(badgeC, 'Returned for Correction');

      // Project E: Completed
      await containerRef.read(workspaceHandoverProvider(projectCompleted).future);
      final badgeE = containerRef.read(workspaceHandoverStatusBadgeProvider(projectCompleted));
      expect(badgeE, 'Completed');
    });

    test('WorkspaceHandoverActionNotifier manages loading, success and error states', () async {
      final containerRef = ProviderContainer(
        overrides: [
          workspaceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(containerRef.dispose);

      final notifier = containerRef.read(workspaceHandoverActionNotifierProvider.notifier);

      // Wrong version conflict
      final conflictSuccess = await notifier.acknowledgeHandover(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 99,
      );
      expect(conflictSuccess, isFalse);
      final stateErr = containerRef.read(workspaceHandoverActionNotifierProvider);
      expect(stateErr, isA<HandoverActionError>());
      expect((stateErr as HandoverActionError).isConflict, isTrue);

      // Successful return
      final returnSuccess = await notifier.returnHandoverForRectification(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
        reason: 'Missing engineering certifications',
      );
      expect(returnSuccess, isTrue);
      final stateSuccess = containerRef.read(workspaceHandoverActionNotifierProvider);
      expect(stateSuccess, isA<HandoverActionSuccess>());

      // Acknowledge package before review submission
      await notifier.acknowledgeHandover(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        expectedVersion: 1,
      );

      // Successful review submission
      final reviewSuccess = await notifier.submitContractorReview(
        projectId: projectReady,
        packageId: 'handover-colombo-01',
        overallRating: 5,
        reviewComment: 'High quality build',
      );
      expect(reviewSuccess, isTrue);
    });
  });
}
