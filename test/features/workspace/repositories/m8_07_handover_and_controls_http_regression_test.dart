import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/exceptions.dart';
import 'package:buildzync_mobile_flutter/core/network/error_interceptor.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/workspace_repository_impl.dart';
import 'package:buildzync_mobile_flutter/features/workspace/domain/models/digital_handover_package.dart';

class _StubDioAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _StubDioAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object payload, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(payload),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('M8-07 Active-to-Handover HTTP Repository Regression Tests', () {
    late Dio dio;
    late WorkspaceRepositoryImpl repository;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'http://localhost:5090'));
      dio.interceptors.add(ErrorInterceptor());
      repository = WorkspaceRepositoryImpl(dio);
    });

    test('getDigitalHandoverPackage maps published package cleanly', () async {
      dio.httpClientAdapter = _StubDioAdapter((options) async {
        expect(options.method, 'GET');
        expect(options.path, '/v1/owner/projects/proj_active_colombo_horizon/handover');
        return _jsonResponse({
          'id': 'hnd_001',
          'projectId': 'proj_active_colombo_horizon',
          'version': 2,
          'status': 'Published',
          'title': 'Colombo Horizon Digital Handover Dossier',
          'dossierSummary': 'As-built drawings, warranties, and COC.',
          'isPublishedToOwner': true,
          'checklistItems': [],
          'warrantyDocuments': [],
          'asBuiltDrawings': [],
          'operationManuals': [],
          'outstandingDefects': [],
        }, 200);
      });

      final pkg = await repository.getDigitalHandoverPackage('proj_active_colombo_horizon');
      expect(pkg.id, 'hnd_001');
      expect(pkg.version, 2);
      expect(pkg.status, HandoverStatus.published);
      expect(pkg.isPublishedToOwner, isTrue);
    });

    test('getDigitalHandoverPackage fails closed with ForbiddenException for unpublished Draft', () async {
      dio.httpClientAdapter = _StubDioAdapter((options) async {
        return _jsonResponse({
          'id': 'hnd_draft_01',
          'projectId': 'proj_active_colombo_horizon',
          'version': 1,
          'status': 'Draft',
          'isPublishedToOwner': false,
        }, 200);
      });

      expect(
        () => repository.getDigitalHandoverPackage('proj_active_colombo_horizon'),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('acknowledgeHandoverPackage sends packageId, expectedVersion, and Idempotency-Key header', () async {
      Map<String, dynamic>? capturedBody;
      String? capturedIdempotencyHeader;
      String? capturedPath;

      dio.httpClientAdapter = _StubDioAdapter((options) async {
        if (options.method == 'POST') {
          capturedPath = options.path;
          capturedBody = Map<String, dynamic>.from(options.data as Map);
          capturedIdempotencyHeader = options.headers['Idempotency-Key']?.toString();
          return _jsonResponse({'id': 'hnd_001', 'status': 'Accepted'}, 200);
        }
        return _jsonResponse({
          'id': 'hnd_001',
          'projectId': 'proj_active_colombo_horizon',
          'version': 2,
          'status': 'Accepted',
          'isPublishedToOwner': true,
        }, 200);
      });

      final updated = await repository.acknowledgeHandoverPackage(
        projectId: 'proj_active_colombo_horizon',
        packageId: 'hnd_001',
        expectedVersion: 2,
        idempotencyKey: 'idem-ack-v2-001',
      );

      expect(capturedPath, '/v1/owner/projects/proj_active_colombo_horizon/handover/acknowledge');
      expect(capturedBody?['packageId'], 'hnd_001');
      expect(capturedBody?['expectedVersion'], 2);
      expect(capturedBody?['decision'], 'Acknowledge');
      expect(capturedIdempotencyHeader, 'idem-ack-v2-001');
      expect(updated.status, HandoverStatus.acknowledged);
    });

    test('returnHandoverForRectification rejects blank reason client-side before HTTP call', () async {
      var httpCalled = false;
      dio.httpClientAdapter = _StubDioAdapter((options) async {
        httpCalled = true;
        return _jsonResponse({}, 200);
      });

      await expectLater(
        () => repository.returnHandoverForRectification(
          projectId: 'proj_active_colombo_horizon',
          packageId: 'hnd_001',
          expectedVersion: 1,
          reason: '   ',
        ),
        throwsA(isA<ApiException>()),
      );
      expect(httpCalled, isFalse);
    });

    test('returnHandoverForRectification sends expectedVersion and returnReason', () async {
      Map<String, dynamic>? capturedBody;
      dio.httpClientAdapter = _StubDioAdapter((options) async {
        expect(options.method, 'POST');
        expect(options.path, '/v1/owner/projects/proj_active_colombo_horizon/handover/return-rectification');
        capturedBody = Map<String, dynamic>.from(options.data as Map);
        return _jsonResponse({
          'id': 'hnd_001',
          'projectId': 'proj_active_colombo_horizon',
          'version': 1,
          'status': 'ReturnedForRectification',
          'returnReason': 'Missing signed MEP as-built drawings.',
          'isPublishedToOwner': true,
        }, 200);
      });

      final returned = await repository.returnHandoverForRectification(
        projectId: 'proj_active_colombo_horizon',
        packageId: 'hnd_001',
        expectedVersion: 1,
        reason: 'Missing signed MEP as-built drawings.',
        idempotencyKey: 'idem-ret-v1-001',
      );

      expect(capturedBody?['packageId'], 'hnd_001');
      expect(capturedBody?['expectedVersion'], 1);
      expect(capturedBody?['returnReason'], 'Missing signed MEP as-built drawings.');
      expect(returned.status, HandoverStatus.returnedForCompletion);
      expect(returned.returnReason, 'Missing signed MEP as-built drawings.');
    });

    test('409 Conflict propagates ConflictException on stale handover version', () async {
      dio.httpClientAdapter = _StubDioAdapter((options) async {
        return _jsonResponse({
          'title': 'Stale handover version',
          'detail': 'Expected version 1 does not match current version 2.',
          'status': 409,
        }, 409);
      });

      expect(
        () => repository.acknowledgeHandoverPackage(
          projectId: 'proj_active_colombo_horizon',
          packageId: 'hnd_001',
          expectedVersion: 1,
        ),
        throwsA(isA<ConflictException>()),
      );
    });

    test('403 Forbidden propagates ForbiddenException on cross-tenant project', () async {
      dio.httpClientAdapter = _StubDioAdapter((options) async {
        return _jsonResponse({
          'title': 'Forbidden',
          'detail': 'Not authorized for project proj_active_galle_heritage.',
          'status': 403,
        }, 403);
      });

      expect(
        () => repository.getDigitalHandoverPackage('proj_active_galle_heritage'),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('401 Unauthorized propagates UnauthorizedException on missing/revoked session', () async {
      dio.httpClientAdapter = _StubDioAdapter((options) async {
        return _jsonResponse({
          'title': 'Unauthorized',
          'detail': 'Session revoked or expired.',
          'status': 401,
        }, 401);
      });

      expect(
        () => repository.getDigitalHandoverPackage('proj_active_colombo_horizon'),
        throwsA(isA<UnauthorizedException>()),
      );
    });
  });
}
