import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:buildzync_mobile_flutter/core/constants/api_endpoints.dart';
import 'package:buildzync_mobile_flutter/core/storage/file_storage_repository.dart';
import 'package:buildzync_mobile_flutter/features/workspace/data/repositories/workspace_repository_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  _StubAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('FileStorageRepository (Cloudflare R2 Option 2)', () {
    test(
      'uploads bytes via presign-upload -> direct R2 PUT without Authorization -> complete',
      () async {
        final recordedCalls = <String>[];
        String? directAuthHeader = 'should-be-null';

        final apiDio = Dio(BaseOptions(baseUrl: 'https://api.buildzync.test'));
        apiDio.options.headers['Authorization'] = 'Bearer owner-jwt';
        apiDio.httpClientAdapter = _StubAdapter((options) async {
          recordedCalls.add('API:${options.method}:${options.path}');
          if (options.path == ApiEndpoints.presignUpload) {
            return ResponseBody.fromString(
              jsonEncode({
                'fileAssetId': 'ast_mob_01',
                'objectKey': 'projects/prj_1/ast_mob_01/plan.pdf',
                'uploadMethod': 'PUT',
                'uploadUrl':
                    'https://acct.r2.cloudflarestorage.com/buildzync-files/plan.pdf?X-Amz-Signature=sig',
                'requiredHeaders': {'Content-Type': 'application/pdf'},
                'storageProvider': 'CloudflareR2',
              }),
              201,
              headers: {
                Headers.contentTypeHeader: ['application/json'],
              },
            );
          }
          if (options.path == ApiEndpoints.completeFileUpload('ast_mob_01')) {
            return ResponseBody.fromString(
              jsonEncode({
                'fileAssetId': 'ast_mob_01',
                'objectKey': 'projects/prj_1/ast_mob_01/plan.pdf',
                'fileName': 'plan.pdf',
                'mimeType': 'application/pdf',
                'sizeBytes': 9,
                'sha256': 'abc123',
                'storageState': 'Active',
                'storageProvider': 'CloudflareR2',
                'downloadUrlEndpoint': '/v1/files/ast_mob_01/download-url',
              }),
              200,
              headers: {
                Headers.contentTypeHeader: ['application/json'],
              },
            );
          }
          return ResponseBody.fromString('Not found', 404);
        });

        final directDio = Dio();
        directDio.httpClientAdapter = _StubAdapter((options) async {
          recordedCalls.add('DIRECT:${options.method}:${options.uri}');
          directAuthHeader = options.headers['Authorization']?.toString();
          return ResponseBody.fromString('', 200);
        });

        final repo = FileStorageRepository(apiDio, directDio);
        final pdfBytes = Uint8List.fromList('%PDF-1.4\n'.codeUnits);

        final completed = await repo.uploadBytes(
          bytes: pdfBytes,
          fileName: 'plan.pdf',
          mimeType: 'application/pdf',
          projectId: 'prj_1',
        );

        expect(completed.fileAssetId, equals('ast_mob_01'));
        expect(completed.storageProvider, equals('CloudflareR2'));
        expect(directAuthHeader, isNull);
        expect(recordedCalls.length, equals(3));
        expect(recordedCalls[0], equals('API:POST:/v1/files/presign-upload'));
        expect(recordedCalls[1], contains('DIRECT:PUT:https://acct.r2.cloudflarestorage.com'));
        expect(recordedCalls[2], equals('API:POST:/v1/files/uploads/ast_mob_01/complete'));
      },
    );

    test(
      'WorkspaceRepositoryImpl.downloadDocumentRevision fetches binary PDF from presigned downloadUrl',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('bz_r2_dl_');
        addTearDown(() {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });

        final apiDio = Dio(BaseOptions(baseUrl: 'https://api.buildzync.test'));
        apiDio.httpClientAdapter = _StubAdapter((options) async {
          if (options.path.endsWith('/workspace')) {
            return ResponseBody.fromString(
              jsonEncode({
                'project': {'id': 'prj_1', 'title': 'Villa'},
                'documents': [
                  {
                    'id': 'doc_1',
                    'projectId': 'prj_1',
                    'title': 'Structural Drawing',
                    'category': 'Structural',
                    'revisions': [
                      {
                        'id': 'rev_1',
                        'revision': 'v1.0',
                        'fileName': 'slab.pdf',
                        'uploadedAt': '2026-11-29T00:00:00Z',
                        'isPublishedToOwner': true,
                      },
                    ],
                  },
                ],
              }),
              200,
              headers: {
                Headers.contentTypeHeader: ['application/json'],
              },
            );
          }
          if (options.path.endsWith('/revision-history')) {
            return ResponseBody.fromString(
              jsonEncode({
                'items': [
                  {
                    'id': 'rev_1',
                    'documentId': 'doc_1',
                    'revisionNumber': 1,
                    'versionLabel': 'v1.0',
                    'publishedAt': '2026-11-29T00:00:00Z',
                    'publishedToOwner': true,
                    'isCurrent': true,
                  },
                ],
              }),
              200,
              headers: {
                Headers.contentTypeHeader: ['application/json'],
              },
            );
          }
          if (options.path.endsWith('/download')) {
            return ResponseBody.fromString(
              jsonEncode({
                'fileName': 'slab.pdf',
                'downloadUrl':
                    'https://acct.r2.cloudflarestorage.com/buildzync-files/slab.pdf?X-Amz-Signature=ok',
              }),
              200,
              headers: {
                Headers.contentTypeHeader: ['application/json'],
              },
            );
          }
          return ResponseBody.fromString('Not found', 404);
        });

        final directDio = Dio();
        directDio.httpClientAdapter = _StubAdapter((options) async {
          final pdf = Uint8List.fromList('%PDF-1.7-R2-BYTES'.codeUnits);
          return ResponseBody.fromBytes(pdf, 200);
        });

        final workspaceRepo = WorkspaceRepositoryImpl(apiDio, directDio);
        final savedPath = await workspaceRepo.downloadDocumentRevision(
          projectId: 'prj_1',
          documentId: 'doc_1',
          revisionNumber: 1,
          targetDirectoryPath: tempDir.path,
        );

        final savedBytes = File(savedPath).readAsBytesSync();
        expect(String.fromCharCodes(savedBytes), equals('%PDF-1.7-R2-BYTES'));
      },
    );
  });
}
