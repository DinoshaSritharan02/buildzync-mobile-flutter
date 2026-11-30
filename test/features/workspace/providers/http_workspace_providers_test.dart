import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/active_project_models.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/repositories/i_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/core/network/dio_client.dart';
import 'package:buildzync_mobile_flutter/core/network/error_interceptor.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/http_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import '../repositories/http_workspace_repository_test.dart';

void main() {
  group('Workspace Provider Switching Tests (M4-10)', () {
    test('workspaceDataSourceProvider defaults to WorkspaceDataSource.mock', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final source = container.read(workspaceDataSourceProvider);
      expect(source, WorkspaceDataSource.mock);

      final repo = container.read(workspaceRepositoryProvider);
      expect(repo, isA<IWorkspaceRepository>());
    });

    test('switching workspaceDataSourceProvider to http resolves HttpWorkspaceRepository', () {
      final container = ProviderContainer(
        overrides: [
          workspaceDataSourceProvider.overrideWithValue(WorkspaceDataSource.http),
        ],
      );
      addTearDown(container.dispose);

      final source = container.read(workspaceDataSourceProvider);
      expect(source, WorkspaceDataSource.http);

      final repo = container.read(workspaceRepositoryProvider);
      expect(repo, isA<HttpWorkspaceRepository>());
    });

    test('workspaceProjectProvider loads real HTTP data via HttpWorkspaceRepository', () async {
      final dio = Dio();
      dio.httpClientAdapter = MockDioAdapter((options) async {
        final payload = {
          'projectId': 'proj-http-001',
          'projectName': 'Galle Ocean View Villa',
          'siteLocation': 'Galle Fort, Galle',
          'contractorName': 'Southern Builders Ltd',
          'contractorGrade': 'C1',
          'status': 'ACTIVE',
          'contractAmountMinorUnits': 1200000000,
          'claimedAmountMinorUnits': 400000000,
          'paidAmountMinorUnits': 300000000,
          'reportedProgress': 0.50,
          'acceptedProgress': 0.40,
          'startDate': '2026-01-15T08:00:00.000Z',
          'targetCompletionDate': '2026-10-31T17:00:00.000Z',
          'milestones': [],
          'notices': [],
        };
        return ResponseBody.fromString(
          jsonEncode(payload),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final container = ProviderContainer(
        overrides: [
          dioProvider.overrideWithValue(dio),
          workspaceDataSourceProvider.overrideWithValue(WorkspaceDataSource.http),
        ],
      );
      addTearDown(container.dispose);

      final projectAsync = await container.read(workspaceProjectProvider('proj-http-001').future);
      expect(projectAsync.id, 'proj-http-001');
      expect(projectAsync.title, 'Galle Ocean View Villa');
      expect(projectAsync.contractAmountMinorUnits, 1200000000);
      expect(projectAsync.reportedProgress, 0.50);
      expect(projectAsync.acceptedProgress, 0.40);
    });

    test('workspaceProjectProvider emits AsyncError on 403 Forbidden without falling back to mock', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.buildzync.com'));
      dio.interceptors.add(ErrorInterceptor());
      dio.httpClientAdapter = MockDioAdapter((options) async {
        final errorPayload = {
          'type': 'urn:buildzync:error:forbidden',
          'title': 'Forbidden',
          'status': 403,
          'detail': 'Access denied for project proj-unauthorized-999',
        };
        return ResponseBody.fromString(
          jsonEncode(errorPayload),
          403,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final container = ProviderContainer(
        overrides: [
          dioProvider.overrideWithValue(dio),
          workspaceDataSourceProvider.overrideWithValue(WorkspaceDataSource.http),
        ],
      );
      addTearDown(container.dispose);

      AsyncValue<ActiveProjectModel>? latestState;
      final completer = Completer<void>();

      final sub = container.listen<AsyncValue<ActiveProjectModel>>(
        workspaceProjectProvider('proj-unauthorized-999'),
        (previous, next) {
          latestState = next;
          if (next.hasError && !completer.isCompleted) {
            completer.complete();
          }
        },
        fireImmediately: true,
      );
      addTearDown(sub.close);

      await completer.future;

      expect(latestState, isNotNull);
      expect(latestState!.hasError, isTrue);
      expect(latestState!.error, isA<ForbiddenException>());
    });

    test('invalidating workspaceProjectProvider triggers fresh HTTP fetch', () async {
      int requestCount = 0;
      final dio = Dio();
      dio.httpClientAdapter = MockDioAdapter((options) async {
        requestCount++;
        final payload = {
          'projectId': 'proj-refresh-001',
          'projectName': 'Refresh Test Project (Call $requestCount)',
          'siteLocation': 'Colombo 03',
          'contractorName': 'Builder Corp',
          'contractorGrade': 'C1',
          'status': 'ACTIVE',
          'contractAmountMinorUnits': 1000000000,
          'claimedAmountMinorUnits': 0,
          'paidAmountMinorUnits': 0,
          'reportedProgress': 0.10 * requestCount,
          'acceptedProgress': 0.10 * requestCount,
          'startDate': '2026-01-01T08:00:00.000Z',
          'targetCompletionDate': '2026-12-31T17:00:00.000Z',
        };
        return ResponseBody.fromString(
          jsonEncode(payload),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final container = ProviderContainer(
        overrides: [
          dioProvider.overrideWithValue(dio),
          workspaceDataSourceProvider.overrideWithValue(WorkspaceDataSource.http),
        ],
      );
      addTearDown(container.dispose);

      final p1 = await container.read(workspaceProjectProvider('proj-refresh-001').future);
      expect(p1.title, 'Refresh Test Project (Call 1)');
      expect(requestCount, 1);

      container.invalidate(workspaceProjectProvider('proj-refresh-001'));

      final p2 = await container.read(workspaceProjectProvider('proj-refresh-001').future);
      expect(p2.title, 'Refresh Test Project (Call 2)');
      expect(requestCount, 2);
    });
  });
}

