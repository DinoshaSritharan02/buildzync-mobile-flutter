import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/workspace_repository_impl.dart';

class _CountingStubAdapter implements HttpClientAdapter {
  int workspaceGetCount = 0;
  int claimVersion = 1;
  String claimStatus = 'Submitted';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.method == 'GET' && options.path.endsWith('/workspace')) {
      workspaceGetCount++;
      // Simulate slight network latency so concurrent calls coalesce in-flight
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return _json({
        'project': {
          'id': 'proj-1',
          'title': 'Villa Test',
          'status': 'Active',
          'contractAmountMinorUnits': 10000000,
          'paidAmountMinorUnits': 2000000,
        },
        'milestones': [],
        'notifications': [],
        'documents': [],
        'claims': [
          {
            'id': 'clm-1',
            'projectId': 'proj-1',
            'milestoneId': 'ms-1',
            'claimNumber': 'CLM-01',
            'title': 'Stage 1',
            'status': claimStatus,
            'amountMinorUnits': 1000000,
            'version': claimVersion,
          }
        ],
        'payments': [],
        'variations': [],
        'decisions': [],
        'chatThreads': [],
      }, 200);
    }

    if (options.method == 'POST' && options.path.endsWith('/claims/clm-1/approve')) {
      claimStatus = 'Approved';
      claimVersion = 2;
      return _json({'ok': true}, 200);
    }

    return _json({}, 200);
  }

  ResponseBody _json(Object payload, int code) => ResponseBody.fromString(
        jsonEncode(payload),
        code,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

void main() {
  test('WorkspaceRepositoryImpl deduplicates concurrent snapshot reads and invalidates on mutation', () async {
    final adapter = _CountingStubAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:5090'));
    dio.httpClientAdapter = adapter;
    final repo = WorkspaceRepositoryImpl(dio);

    // Concurrent calls on workspace open must coalesce into 1 HTTP GET
    await Future.wait([
      repo.getActiveProject('proj-1'),
      repo.getFinanceSummary('proj-1'),
      repo.getProjectClaims('proj-1'),
      repo.getPaymentHistory('proj-1'),
      repo.getProjectVariations('proj-1'),
      repo.getProjectDecisions('proj-1'),
    ]);
    expect(adapter.workspaceGetCount, 1);

    // Sequential read within TTL reuses cached snapshot
    await repo.getProjectClaims('proj-1');
    expect(adapter.workspaceGetCount, 1);

    // Mutation invalidates cache so immediate detail fetch reads fresh server state
    final approved = await repo.approveClaim(projectId: 'proj-1', claimId: 'clm-1', version: 1);
    expect(adapter.workspaceGetCount, 2);
    expect(approved.status.name, 'approved');
  });
}
