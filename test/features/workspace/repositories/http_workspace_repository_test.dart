import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/core/network/error_interceptor.dart';
import 'package:buildzync_mobile_flutter/core/storage/secure_storage_service.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/http_workspace_repository.dart';
import '../../../support/mock_workspace_repository.dart';

/// Deterministic mock HTTP client adapter for Dio.
class MockDioAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  MockDioAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('HttpWorkspaceRepository Tests (M4-10)', () {
    late Dio dio;
    late InMemorySecureStorageService storageService;
    late MockWorkspaceRepository mockFallback;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'https://api.buildzync.com'));
      dio.interceptors.add(ErrorInterceptor());
      storageService = InMemorySecureStorageService();
      mockFallback = MockWorkspaceRepository();
    });

    test('getActiveProject sends GET to workspace overview and attaches Bearer token', () async {
      await storageService.write(
        'buildzync_owner_session',
        jsonEncode({
          'accessToken': 'jwt_test_token_456',
          'userId': 'usr-owner-001',
        }),
      );

      String? capturedPath;
      String? capturedMethod;
      String? capturedAuthHeader;
      String? capturedSyntheticUserHeader;

      dio.httpClientAdapter = MockDioAdapter((options) async {
        capturedPath = options.path;
        capturedMethod = options.method;
        capturedAuthHeader = options.headers['Authorization'] as String?;
        capturedSyntheticUserHeader = options.headers['X-BuildZync-Synthetic-UserId'] as String?;

        final payload = {
          'projectId': 'proj-active-001',
          'projectName': 'Colombo Villa Renovation',
          'siteLocation': 'No. 42, Havelock Road, Colombo 05',
          'contractorName': 'Apex Construction Pvt Ltd',
          'contractorGrade': 'C1',
          'status': 'ACTIVE',
          'contractAmountMinorUnits': 1500000000,
          'claimedAmountMinorUnits': 600000000,
          'paidAmountMinorUnits': 450000000,
          'reportedProgress': 0.42,
          'acceptedProgress': 0.35,
          'startDate': '2026-03-01T08:00:00.000Z',
          'targetCompletionDate': '2026-11-30T17:00:00.000Z',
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

      final repository = HttpWorkspaceRepository(
        dio: dio,
        storageService: storageService,
        fallbackRepository: mockFallback,
      );

      final project = await repository.getActiveProject('proj-active-001');

      expect(capturedMethod, 'GET');
      expect(capturedPath, '/v1/owner/projects/proj-active-001/workspace/overview');
      expect(capturedAuthHeader, 'Bearer jwt_test_token_456');
      expect(capturedSyntheticUserHeader, 'usr-owner-001');
      expect(project.id, 'proj-active-001');
      expect(project.title, 'Colombo Villa Renovation');
      expect(project.status, 'ACTIVE');
      expect(project.contractAmountMinorUnits, 1500000000);
      expect(project.reportedProgress, 0.42);
      expect(project.acceptedProgress, 0.35);
    });

    test('getMilestones sends GET to workspace progress and maps milestone list', () async {
      dio.httpClientAdapter = MockDioAdapter((options) async {
        expect(options.method, 'GET');
        expect(options.path, '/v1/owner/projects/proj-active-001/workspace/progress');

        final payload = {
          'projectId': 'proj-active-001',
          'milestones': [
            {
              'milestoneId': 'ms-001',
              'milestoneName': 'Foundation Phase',
              'sequence': 1,
              'reported_progress': 100.0,
              'accepted_progress': 100.0,
              'status': 'Accepted',
              'target_amount_minor_units': 300000000,
              'tasks': [
                {
                  'task_id': 't-01',
                  'title': 'Excavation',
                  'status': 'Accepted',
                  'published_to_owner': true,
                }
              ]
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
      });

      final repository = HttpWorkspaceRepository(
        dio: dio,
        customAccessToken: 'custom_token_abc',
        fallbackRepository: mockFallback,
      );

      final milestones = await repository.getMilestones('proj-active-001');
      expect(milestones.length, 1);
      expect(milestones.first.id, 'ms-001');
      expect(milestones.first.title, 'Foundation Phase');
      expect(milestones.first.reportedProgress, 1.0);
      expect(milestones.first.tasks.length, 1);
      expect(milestones.first.tasks.first.id, 't-01');
    });

    test('401 Unauthorized propagates UnauthorizedException and NEVER returns mock', () async {
      dio.httpClientAdapter = MockDioAdapter((options) async {
        final errorPayload = {
          'type': 'urn:buildzync:error:unauthorized',
          'title': 'Authentication Required',
          'status': 401,
          'detail': 'Your session has expired. Please sign in again.',
        };
        return ResponseBody.fromString(
          jsonEncode(errorPayload),
          401,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final repository = HttpWorkspaceRepository(
        dio: dio,
        fallbackRepository: mockFallback,
      );

      expect(
        () => repository.getActiveProject('proj-active-001'),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test('403 Forbidden propagates ForbiddenException and NEVER returns mock data', () async {
      dio.httpClientAdapter = MockDioAdapter((options) async {
        final errorPayload = {
          'type': 'urn:buildzync:error:forbidden',
          'title': 'Project Access Denied',
          'status': 403,
          'detail': 'You are not a registered project member for proj-foreign-999.',
        };
        return ResponseBody.fromString(
          jsonEncode(errorPayload),
          403,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final repository = HttpWorkspaceRepository(
        dio: dio,
        fallbackRepository: mockFallback,
      );

      expect(
        () => repository.getActiveProject('proj-foreign-999'),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('404 NotFound propagates NotFoundException', () async {
      dio.httpClientAdapter = MockDioAdapter((options) async {
        final errorPayload = {
          'type': 'urn:buildzync:error:not-found',
          'title': 'Project Not Found',
          'status': 404,
          'detail': 'Project with ID proj-missing-000 was not found.',
        };
        return ResponseBody.fromString(
          jsonEncode(errorPayload),
          404,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final repository = HttpWorkspaceRepository(
        dio: dio,
        fallbackRepository: mockFallback,
      );

      expect(
        () => repository.getActiveProject('proj-missing-000'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('delegates sibling milestone operations (M5/M6/M8) to fallback repository', () async {
      final repository = HttpWorkspaceRepository(
        dio: dio,
        fallbackRepository: mockFallback,
      );

      // M6 Finance
      final finance = await repository.getFinanceSummary('proj-active-001');
      expect(finance.baselineContractCents, greaterThan(0));

      // M8 Handover
      final handover = await repository.getDigitalHandoverPackage('proj-colombo-residence-01');
      expect(handover.id, isNotEmpty);
    });

    test('throws UnimplementedError when standalone without fallback repository', () async {
      final standalone = HttpWorkspaceRepository(
        dio: dio,
        fallbackRepository: null,
      );

      expect(
        () => standalone.getFinanceSummary('proj-active-001'),
        throwsA(isA<UnimplementedError>()),
      );
    });

    test('getProjectNotices fails closed and NEVER returns mock data on error', () async {
      dio.httpClientAdapter = MockDioAdapter((options) async {
        final errorPayload = {
          'type': 'urn:buildzync:error:internal',
          'title': 'Internal Server Error',
          'status': 500,
          'detail': 'Server encountered an error',
        };
        return ResponseBody.fromString(
          jsonEncode(errorPayload),
          500,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final repository = HttpWorkspaceRepository(
        dio: dio,
        fallbackRepository: mockFallback,
      );

      expect(
        () => repository.getProjectNotices('proj-active-001'),
        throwsA(isA<ApiException>()),
      );
    });

    test('getTaskDetail fails closed and throws NotFoundException when task not in HTTP response', () async {
      dio.httpClientAdapter = MockDioAdapter((options) async {
        final payload = {
          'projectId': 'proj-active-001',
          'milestones': [
            {
              'milestoneId': 'ms-01',
              'milestoneName': 'Earthwork',
              'tasks': [
                {'taskId': 'task-01', 'title': 'Excavation', 'published_to_owner': true}
              ],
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
      });

      final repository = HttpWorkspaceRepository(
        dio: dio,
        fallbackRepository: mockFallback,
      );

      final task = await repository.getTaskDetail('proj-active-001', 'task-01');
      expect(task.title, 'Excavation');

      expect(
        () => repository.getTaskDetail('proj-active-001', 'task-non-existent-999'),
        throwsA(isA<NotFoundException>()),
      );
    });

    group('M5 Field-to-Owner Inspection & Quality Sign-Off (M5-13)', () {
      final sampleProgressPayload = {
        'projectId': 'proj-active-001',
        'milestones': [
          {
            'milestoneId': 'ms-01',
            'milestoneName': 'Earthwork & Foundation',
            'tasks': [
              {
                'taskId': 'task-01',
                'title': 'Excavation & Shoring',
                'description': 'Excavate foundation trench to 1.5m depth',
                'status': 'Accepted',
                'completionPct': 100,
                'published_to_owner': true,
                'ownerAccepted': true,
                'ownerIssueStatus': 'None',
                'evidencePhotos': ['/v1/owner/projects/proj-active-001/tasks/task-01/evidence/ev-1/preview'],
                'version': 2
              }
            ]
          }
        ]
      };

      test('acceptTaskWork sends POST to /tasks/{taskId}/accept and returns updated task', () async {
        String? capturedPath;
        String? capturedMethod;
        Map<String, dynamic>? capturedBody;

        dio.httpClientAdapter = MockDioAdapter((options) async {
          if (options.method == 'POST' && options.path.contains('/accept')) {
            capturedPath = options.path;
            capturedMethod = options.method;
            capturedBody = options.data as Map<String, dynamic>?;

            return ResponseBody.fromString(
              jsonEncode({'id': 'task-01', 'ownerAccepted': true, 'version': 2}),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          } else {
            return ResponseBody.fromString(
              jsonEncode(sampleProgressPayload),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          }
        });

        final repository = HttpWorkspaceRepository(
          dio: dio,
          storageService: storageService,
        );

        final task = await repository.acceptTaskWork(
          projectId: 'proj-active-001',
          milestoneId: 'ms-01',
          taskId: 'task-01',
          version: 1,
        );

        expect(capturedMethod, 'POST');
        expect(capturedPath, '/v1/owner/projects/proj-active-001/tasks/task-01/accept');
        expect(capturedBody?['version'], 1);
        expect(task.title, 'Excavation & Shoring');
        expect(task.ownerAccepted, isTrue);
      });

      test('flagTaskIssue sends POST to /tasks/{taskId}/flag-issue with mandatory issueNote and version', () async {
        String? capturedPath;
        String? capturedMethod;
        Map<String, dynamic>? capturedBody;

        dio.httpClientAdapter = MockDioAdapter((options) async {
          if (options.method == 'POST' && options.path.contains('/flag-issue')) {
            capturedPath = options.path;
            capturedMethod = options.method;
            capturedBody = options.data as Map<String, dynamic>?;

            return ResponseBody.fromString(
              jsonEncode({'id': 'task-01', 'ownerIssueStatus': 'Flagged', 'version': 2}),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          } else {
            return ResponseBody.fromString(
              jsonEncode(sampleProgressPayload),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          }
        });

        final repository = HttpWorkspaceRepository(
          dio: dio,
          storageService: storageService,
        );

        final task = await repository.flagTaskIssue(
          projectId: 'proj-active-001',
          milestoneId: 'ms-01',
          taskId: 'task-01',
          version: 1,
          issueTitle: 'Shoring gap observed',
          issueNote: 'North trench wall missing timber shoring per structural spec',
        );

        expect(capturedMethod, 'POST');
        expect(capturedPath, '/v1/owner/projects/proj-active-001/tasks/task-01/flag-issue');
        expect(capturedBody?['version'], 1);
        expect(capturedBody?['issueTitle'], 'Shoring gap observed');
        expect(capturedBody?['issueNote'], 'North trench wall missing timber shoring per structural spec');
        expect(task.id, 'task-01');
      });

      test('acceptMilestoneQuality sends POST to /milestones/{milestoneId}/accept-quality', () async {
        String? capturedPath;
        String? capturedMethod;

        dio.httpClientAdapter = MockDioAdapter((options) async {
          if (options.method == 'POST' && options.path.contains('/accept-quality')) {
            capturedPath = options.path;
            capturedMethod = options.method;
            return ResponseBody.fromString(
              jsonEncode({'id': 'ms-01', 'status': 'Accepted'}),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          } else {
            return ResponseBody.fromString(
              jsonEncode(sampleProgressPayload),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          }
        });

        final repository = HttpWorkspaceRepository(
          dio: dio,
          storageService: storageService,
        );

        final milestone = await repository.acceptMilestoneQuality(
          projectId: 'proj-active-001',
          milestoneId: 'ms-01',
        );

        expect(capturedMethod, 'POST');
        expect(capturedPath, '/v1/owner/projects/proj-active-001/milestones/ms-01/accept-quality');
        expect(milestone.id, 'ms-01');
      });

      test('rejectMilestoneQuality sends POST to /milestones/{milestoneId}/reject-quality with reason', () async {
        String? capturedPath;
        Map<String, dynamic>? capturedBody;

        dio.httpClientAdapter = MockDioAdapter((options) async {
          if (options.method == 'POST' && options.path.contains('/reject-quality')) {
            capturedPath = options.path;
            capturedBody = options.data as Map<String, dynamic>?;
            return ResponseBody.fromString(
              jsonEncode({'id': 'ms-01', 'status': 'CorrectionRequired'}),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          } else {
            return ResponseBody.fromString(
              jsonEncode(sampleProgressPayload),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          }
        });

        final repository = HttpWorkspaceRepository(
          dio: dio,
          storageService: storageService,
        );

        final milestone = await repository.rejectMilestoneQuality(
          projectId: 'proj-active-001',
          milestoneId: 'ms-01',
          reason: 'Tasks pending rectification before milestone sign-off',
        );

        expect(capturedPath, '/v1/owner/projects/proj-active-001/milestones/ms-01/reject-quality');
        expect(capturedBody?['reason'], 'Tasks pending rectification before milestone sign-off');
        expect(milestone.id, 'ms-01');
      });

      test('getTaskRectificationHistory parses events timeline correctly', () async {
        dio.httpClientAdapter = MockDioAdapter((options) async {
          final payload = {
            'taskId': 'task-01',
            'items': [
              {
                'id': 'evt-01',
                'taskId': 'task-01',
                'eventType': 'issueFlagged',
                'timestamp': '2026-11-20T10:00:00.000Z',
                'version': 1,
                'actorRole': 'Project Owner',
                'note': 'Concrete honeycombing near column C3',
                'photoUrls': ['/evidence/photo1.jpg'],
                'status': 'Open',
                'isOwnerAction': true,
                'safeSummary': 'Defect flagged: Honeycombing'
              },
              {
                'id': 'evt-02',
                'taskId': 'task-01',
                'eventType': 'correctionSubmitted',
                'timestamp': '2026-11-22T14:30:00.000Z',
                'version': 2,
                'actorRole': 'Contractor PM',
                'note': 'Non-shrink grout patch applied per structural engineer memo',
                'photoUrls': ['/evidence/photo2_rectified.jpg'],
                'status': 'Rectified',
                'isOwnerAction': false,
                'safeSummary': 'Correction resubmitted with repair evidence'
              }
            ]
          };
          return ResponseBody.fromString(
            jsonEncode(payload),
            200,
            headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
          );
        });

        final repository = HttpWorkspaceRepository(dio: dio);
        final history = await repository.getTaskRectificationHistory(
          projectId: 'proj-active-001',
          milestoneId: 'ms-01',
          taskId: 'task-01',
        );

        expect(history.length, 2);
        expect(history[0].id, 'evt-01');
        expect(history[0].isOwnerAction, isTrue);
        expect(history[0].eventType.name, 'issueFlagged');
        expect(history[1].id, 'evt-02');
        expect(history[1].actorRole, 'Contractor PM');
        expect(history[1].eventType.name, 'correctionSubmitted');
      });

      test('getTaskEvidenceRevisions parses before/after photo revisions', () async {
        dio.httpClientAdapter = MockDioAdapter((options) async {
          final payload = {
            'taskId': 'task-01',
            'items': [
              {
                'id': 'rev-01',
                'taskId': 'task-01',
                'revisionNumber': 1,
                'publishedAt': '2026-11-18T09:00:00.000Z',
                'publishedBy': 'Contractor PM',
                'description': 'Initial pour photo',
                'photoUrls': ['/evidence/initial.jpg'],
                'status': 'Superseded',
                'isCurrent': false,
                'defectNoteAtRevision': 'Honeycombing defect'
              },
              {
                'id': 'rev-02',
                'taskId': 'task-01',
                'revisionNumber': 2,
                'publishedAt': '2026-11-23T11:00:00.000Z',
                'publishedBy': 'Contractor PM',
                'description': 'Rectified surface repair',
                'photoUrls': ['/evidence/repaired.jpg'],
                'status': 'CurrentPublished',
                'isCurrent': true,
                'defectNoteAtRevision': null
              }
            ]
          };
          return ResponseBody.fromString(
            jsonEncode(payload),
            200,
            headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
          );
        });

        final repository = HttpWorkspaceRepository(dio: dio);
        final revisions = await repository.getTaskEvidenceRevisions(
          projectId: 'proj-active-001',
          milestoneId: 'ms-01',
          taskId: 'task-01',
        );

        expect(revisions.length, 2);
        expect(revisions[0].revisionNumber, 1);
        expect(revisions[0].isCurrent, isFalse);
        expect(revisions[1].revisionNumber, 2);
        expect(revisions[1].isCurrent, isTrue);
      });

      test('reinspectTaskWork dispatches acceptTaskWork when accept=true', () async {
        String? capturedPath;
        dio.httpClientAdapter = MockDioAdapter((options) async {
          if (options.method == 'POST') {
            capturedPath = options.path;
            return ResponseBody.fromString(
              jsonEncode({'id': 'task-01', 'ownerAccepted': true, 'version': 2}),
              200,
              headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
            );
          }
          return ResponseBody.fromString(
            jsonEncode(sampleProgressPayload),
            200,
            headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
          );
        });

        final repository = HttpWorkspaceRepository(dio: dio);
        await repository.reinspectTaskWork(
          projectId: 'proj-active-001',
          milestoneId: 'ms-01',
          taskId: 'task-01',
          version: 2,
          accept: true,
        );

        expect(capturedPath, contains('/accept'));
      });

      test('cross-tenant request propagates 403 ForbiddenException', () async {
        dio.httpClientAdapter = MockDioAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'type': 'urn:buildzync:error:forbidden', 'title': 'Forbidden', 'status': 403}),
            403,
            headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
          );
        });

        final repository = HttpWorkspaceRepository(dio: dio);

        expect(
          () => repository.acceptTaskWork(
            projectId: 'proj-unauthorized-999',
            milestoneId: 'ms-01',
            taskId: 'task-01',
            version: 1,
          ),
          throwsA(isA<ForbiddenException>()),
        );
      });

      test('stale version conflict propagates 409 ConflictException', () async {
        dio.httpClientAdapter = MockDioAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'type': 'urn:buildzync:error:conflict', 'title': 'Version Conflict', 'status': 409}),
            409,
            headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
          );
        });

        final repository = HttpWorkspaceRepository(dio: dio);

        expect(
          () => repository.flagTaskIssue(
            projectId: 'proj-active-001',
            milestoneId: 'ms-01',
            taskId: 'task-01',
            version: 1,
            issueTitle: 'Stale flag',
            issueNote: 'Concurrently updated by PM',
          ),
          throwsA(isA<ConflictException>()),
        );
      });
    });
  });
}

