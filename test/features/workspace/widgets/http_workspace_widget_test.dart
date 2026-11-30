import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/http_workspace_repository.dart';
import '../../../support/mock_workspace_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/project_workspace_shell.dart';
import 'package:buildzync_mobile_flutter/features/workspace/presentation/providers/workspace_providers.dart';
import '../repositories/http_workspace_repository_test.dart';

void main() {
  group('ProjectWorkspaceShell with HTTP Data Source Widget Tests (M4-10)', () {
    late Dio dio;

    setUp(() {
      dio = Dio();
    });

    testWidgets('renders Overview and Progress tabs using real HTTP DTO data', (tester) async {
      tester.view.physicalSize = const Size(1200, 3600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      dio.httpClientAdapter = MockDioAdapter((options) async {
        if (options.path.contains('/workspace/overview')) {
          final payload = {
            'projectId': 'proj-http-widget-001',
            'projectName': 'Seaside Luxury Villa',
            'siteLocation': 'Mirissa, Southern Province',
            'contractorName': 'Oceanic Builders Pvt Ltd',
            'contractorGrade': 'C1',
            'status': 'ACTIVE',
            'contractAmountMinorUnits': 1800000000,
            'claimedAmountMinorUnits': 600000000,
            'paidAmountMinorUnits': 540000000,
            'reportedProgress': 0.42,
            'acceptedProgress': 0.35,
            'startDate': '2026-02-01T08:00:00.000Z',
            'targetCompletionDate': '2026-11-30T17:00:00.000Z',
            'milestones': [
              {
                'milestoneId': 'ms-widget-01',
                'milestoneName': 'Foundation & Ground Work',
                'sequence': 1,
                'reported_progress': 100.0,
                'accepted_progress': 100.0,
                'status': 'Accepted',
                'target_amount_minor_units': 400000000,
                'tasks': [],
              }
            ],
            'notices': [],
          };
          return ResponseBody.fromString(
            jsonEncode(payload),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        } else if (options.path.contains('/workspace/progress')) {
          final payload = {
            'projectId': 'proj-http-widget-001',
            'milestones': [
              {
                'milestoneId': 'ms-widget-01',
                'milestoneName': 'Foundation & Ground Work',
                'sequence': 1,
                'reported_progress': 100.0,
                'accepted_progress': 100.0,
                'status': 'Accepted',
                'target_amount_minor_units': 400000000,
                'tasks': [],
              }
            ]
          };
          return ResponseBody.fromString(
            jsonEncode(payload),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString('Not Found', 404);
      });

      final httpRepo = HttpWorkspaceRepository(
        dio: dio,
        customAccessToken: 'widget_test_bearer_token',
        fallbackRepository: MockWorkspaceRepository(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(httpRepo),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-http-widget-001'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Project Header rendered HTTP DTO values
      expect(find.text('Seaside Luxury Villa'), findsWidgets);
      expect(find.text('Oceanic Builders Pvt Ltd'), findsOneWidget);
      expect(find.text('Mirissa, Southern Province'), findsOneWidget);

      // Verify Progress Breakdown rendered correctly
      expect(find.text('Progress Breakdown'), findsOneWidget);
      expect(find.text('42%'), findsWidgets);
      expect(find.text('35%'), findsWidgets);

      // Verify Tabs exist
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Progress'), findsOneWidget);
      expect(find.text('Documents'), findsOneWidget);
      expect(find.text('Finance'), findsOneWidget);
      expect(find.text('Actions'), findsOneWidget);

      // Switch to Progress tab
      await tester.tap(find.text('Progress'));
      await tester.pumpAndSettle();

      // Verify Milestone from HTTP DTO renders on Progress tab
      expect(find.text('Foundation & Ground Work'), findsOneWidget);
    });

    testWidgets('renders WorkspaceErrorView on 403 Forbidden error', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      dio.httpClientAdapter = MockDioAdapter((options) async {
        final errorPayload = {
          'type': 'urn:buildzync:error:forbidden',
          'title': 'Project Access Denied',
          'status': 403,
          'detail': 'You do not have permission to access this project.',
        };
        return ResponseBody.fromString(
          jsonEncode(errorPayload),
          403,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final httpRepo = HttpWorkspaceRepository(
        dio: dio,
        fallbackRepository: MockWorkspaceRepository(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(httpRepo),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-denied-001'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Error view renders without crashing or showing fake mock data
      expect(find.text('Project Not Available'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
      expect(find.text('Seaside Luxury Villa'), findsNothing);
      expect(find.text('Colombo Villa Renovation'), findsNothing);
    });

    testWidgets('clicking Try Again on error view triggers fresh fetch', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      int attemptCount = 0;
      bool retrySuccess = false;

      dio.httpClientAdapter = MockDioAdapter((options) async {
        attemptCount++;
        if (!retrySuccess) {
          final errorPayload = {
            'type': 'urn:buildzync:error:network-timeout',
            'title': 'Timeout Error',
            'status': 408,
            'detail': 'Server took too long to respond.',
          };
          return ResponseBody.fromString(
            jsonEncode(errorPayload),
            408,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        } else {
          final payload = {
            'projectId': 'proj-retry-001',
            'projectName': 'Recovered Project After Retry',
            'siteLocation': 'Negombo Beach Road',
            'contractorName': 'Negombo Builders Ltd',
            'contractorGrade': 'C2',
            'status': 'ACTIVE',
            'contractAmountMinorUnits': 900000000,
            'claimedAmountMinorUnits': 0,
            'paidAmountMinorUnits': 0,
            'reportedProgress': 0.15,
            'acceptedProgress': 0.10,
            'startDate': '2026-03-01T08:00:00.000Z',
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
        }
      });

      final httpRepo = HttpWorkspaceRepository(
        dio: dio,
        fallbackRepository: MockWorkspaceRepository(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workspaceRepositoryProvider.overrideWithValue(httpRepo),
          ],
          child: const MaterialApp(
            home: ProjectWorkspaceShell(projectId: 'proj-retry-001'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial load failed -> error view rendered
      expect(find.text('Project Not Available'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
      final initialAttempts = attemptCount;
      expect(initialAttempts, greaterThan(0));

      // Enable success for retry fetch
      retrySuccess = true;

      // Tap Try Again
      await tester.tap(find.text('Try Again'));
      await tester.pumpAndSettle();

      // Retry triggered fresh HTTP fetch and recovered
      expect(attemptCount, greaterThan(initialAttempts));
      expect(find.text('Recovered Project After Retry'), findsWidgets);
      expect(find.text('Negombo Builders Ltd'), findsOneWidget);
    });
  });
}

