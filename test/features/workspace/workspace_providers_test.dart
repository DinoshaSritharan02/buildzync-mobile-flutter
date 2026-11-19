import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';

void main() {
  group('Workspace Providers (Dev6 M0-14) Tests', () {
    test('workspaceProjectProvider loads ActiveProjectModel on success', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final future = container.read(workspaceProjectProvider('proj-colombo-residence-01').future);
      final project = await future;

      expect(project.id, equals('proj-colombo-residence-01'));
      expect(project.status, equals('ACTIVE'));
      expect(project.milestones, isNotEmpty);
    });

    test('workspaceProjectProvider yields AsyncError on missing project', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        () => container.read(workspaceProjectProvider('missing-project-123').future),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('workspaceMilestonesProvider loads milestone list', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final milestones =
          await container.read(workspaceMilestonesProvider('proj-colombo-residence-01').future);

      expect(milestones.length, equals(5));
      expect(milestones[0].title, equals('Foundation & Substructure'));
      expect(milestones[2].tasks.length, equals(3));
    });
  });
}
