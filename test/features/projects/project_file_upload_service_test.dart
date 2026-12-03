import 'dart:typed_data';

import 'package:buildzync_mobile_flutter/features/projects/data/services/project_file_upload_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('description upload completes before project attachment is registered', () async {
    final calls = <String>[];
    final api = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
    final uploader = Dio();

    api.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls.add('${options.method} ${options.path}');
      if (options.path == '/v1/files/presign-upload') {
        final data = options.data as Map;
        expect(data['mimeType'], 'text/plain');
        expect(data['projectId'], 'project_123');
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 201,
          data: {
            'fileAssetId': 'ast_123',
            'uploadUrl': '/upload/ast_123',
            'completeUrl': '/v1/files/uploads/ast_123/complete',
            'requiredHeaders': {'x-upload-token': 'test'},
          },
        ));
      } else if (options.path.endsWith('/complete')) {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'storageState': 'Active'},
        ));
      } else {
        expect(options.path, '/v1/owner/projects/project_123/attachments');
        final data = options.data as Map;
        expect(data['fileAssetId'], 'ast_123');
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 201,
          data: {
            'id': 'att_123',
            'fileName': 'tender-description.txt',
            'fileSizeBytes': data['fileSizeBytes'],
            'createdAt': '2026-11-30T10:00:00Z',
          },
        ));
      }
    }));
    uploader.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls.add('${options.method} ${options.path}');
      expect(options.path, 'https://api.example.test/upload/ast_123');
      expect(options.data, isA<Uint8List>());
      expect(options.headers['x-upload-token'], 'test');
      handler.resolve(Response(requestOptions: options, statusCode: 200));
    }));

    final attachment = await ProjectFileUploadService(api, uploadClient: uploader)
        .uploadDescription(
      projectId: 'project_123',
      description: 'Build a two storey villa.',
    );

    expect(attachment.id, 'att_123');
    expect(calls, [
      'POST /v1/files/presign-upload',
      'PUT https://api.example.test/upload/ast_123',
      'POST /v1/files/uploads/ast_123/complete',
      'POST /v1/owner/projects/project_123/attachments',
    ]);
  });

  test('cover photo uploads before project draft exists and attaches later', () async {
    final calls = <String>[];
    final api = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
    final uploader = Dio();

    api.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls.add('${options.method} ${options.path}');
      if (options.path == '/v1/files/presign-upload') {
        final data = options.data as Map;
        expect(data.containsKey('projectId'), isFalse);
        expect(data['category'], 'CoverPhoto');
        expect(data['mimeType'], 'image/jpeg');
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 201,
          data: {
            'fileAssetId': 'ast_cov_1',
            'uploadUrl': '/upload/ast_cov_1',
            'completeUrl': '/v1/files/uploads/ast_cov_1/complete',
            'requiredHeaders': <String, dynamic>{},
          },
        ));
      } else if (options.path.endsWith('/complete')) {
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'storageState': 'Active'},
        ));
      } else {
        expect(options.path, '/v1/owner/projects/proj_saved_9/attachments');
        final data = options.data as Map;
        expect(data['category'], 'CoverPhoto');
        expect(data['fileAssetId'], 'ast_cov_1');
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 201,
          data: {
            'id': 'att_cov_1',
            'fileName': 'plot.jpg',
            'fileSizeBytes': 4,
            'createdAt': '2026-12-03T10:00:00Z',
          },
        ));
      }
    }));
    uploader.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls.add('${options.method} ${options.path}');
      handler.resolve(Response(requestOptions: options, statusCode: 200));
    }));

    final service = ProjectFileUploadService(api, uploadClient: uploader);
    final uploaded = await service.uploadAssetOnly(
      fileName: 'plot.jpg',
      mimeType: 'image/jpeg',
      bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
      category: 'CoverPhoto',
    );
    expect(uploaded.fileAssetId, 'ast_cov_1');

    final attached = await service.attachUploadedAsset(
      projectId: 'proj_saved_9',
      asset: uploaded,
      category: 'CoverPhoto',
    );
    expect(attached.id, 'att_cov_1');
    expect(calls, [
      'POST /v1/files/presign-upload',
      'PUT https://api.example.test/upload/ast_cov_1',
      'POST /v1/files/uploads/ast_cov_1/complete',
      'POST /v1/owner/projects/proj_saved_9/attachments',
    ]);
  });
}
