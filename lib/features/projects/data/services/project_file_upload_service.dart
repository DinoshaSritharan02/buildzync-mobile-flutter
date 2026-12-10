import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../domain/models/project_draft.dart';

/// Uploads bytes before registering a project attachment. No placeholder
/// attachment is created when an upload fails.
class ProjectFileUploadService {
  final Dio _api;
  final Dio _uploadClient;

  ProjectFileUploadService(this._api, {Dio? uploadClient})
      : _uploadClient = uploadClient ?? Dio();

  Future<ProjectAttachment> upload({
    required String projectId,
    required PlatformFile file,
    String category = 'ScopeDocument',
  }) async {
    final extension = file.name.split('.').last.toLowerCase();
    final mimeType = switch (extension) {
      'pdf' => 'application/pdf',
      'dwg' => 'application/acad',
      'dxf' => 'application/dxf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      _ => throw ArgumentError('Choose a PDF, drawing, or image file.'),
    };
    final Uint8List bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw ArgumentError('The selected file is empty.');

    return uploadBytes(
      projectId: projectId,
      fileName: file.name,
      mimeType: mimeType,
      bytes: bytes,
      category: category,
    );
  }

  Future<UploadedFileAsset> uploadAssetOnly({
    String? projectId,
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    String category = 'ScopeDocument',
  }) async {
    if (bytes.isEmpty) throw ArgumentError('The selected file is empty.');

    final presign = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.presignFileUpload,
      data: {
        'fileName': fileName,
        'mimeType': mimeType,
        'sizeBytes': bytes.length,
        'category': category,
        if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
        'accessClass': 'ProjectPrivate',
      },
    );
    final details = presign.data!;
    final assetId = details['fileAssetId'] as String;
    final uploadUrl = Uri.parse(_api.options.baseUrl)
        .resolve(details['uploadUrl'] as String)
        .toString();
    final requiredHeaders = Map<String, dynamic>.from(
      details['requiredHeaders'] as Map? ?? const {},
    );
    await _uploadClient.put<void>(
      uploadUrl,
      data: bytes,
      options: Options(headers: {
        ...requiredHeaders,
        'Content-Type': mimeType,
      }),
    );
    await _api.post<dynamic>(
      (details['completeUrl'] as String?) ??
          '/v1/files/uploads/$assetId/complete',
    );
    return UploadedFileAsset(
      fileAssetId: assetId,
      fileName: fileName,
      mimeType: mimeType,
      sizeBytes: bytes.length,
    );
  }

  Future<ProjectAttachment> attachUploadedAsset({
    required String projectId,
    required UploadedFileAsset asset,
    String category = 'ScopeDocument',
  }) async {
    final extension = asset.fileName.split('.').last.toUpperCase();
    final attachment = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.ownerProjectAttachments(projectId),
      data: {
        'fileName': asset.fileName,
        'mimeType': asset.mimeType,
        'fileSizeBytes': asset.sizeBytes,
        'category': category,
        'fileAssetId': asset.fileAssetId,
      },
    );
    final item = attachment.data!;
    return ProjectAttachment(
      id: item['id'] as String,
      fileAssetId: asset.fileAssetId,
      name: item['fileName'] as String,
      fileType: extension,
      sizeBytes: (item['fileSizeBytes'] as num).toInt(),
      uploadedAt: DateTime.parse(item['createdAt'] as String),
    );
  }

  Future<ProjectAttachment> uploadBytes({
    required String projectId,
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    String category = 'ScopeDocument',
  }) async {
    final asset = await uploadAssetOnly(
      projectId: projectId,
      fileName: fileName,
      mimeType: mimeType,
      bytes: bytes,
      category: category,
    );
    return attachUploadedAsset(
      projectId: projectId,
      asset: asset,
      category: category,
    );
  }

  Future<ProjectAttachment> uploadDescription({
    required String projectId,
    required String description,
  }) => uploadBytes(
        projectId: projectId,
        fileName: 'tender-description.txt',
        mimeType: 'text/plain',
        bytes: Uint8List.fromList(utf8.encode(description.trim())),
        category: 'ScopeDescription',
      );

  Future<String> downloadUrl(String fileAssetId) async {
    final response = await _api.get<Map<String, dynamic>>(
      '/v1/files/$fileAssetId/download-url',
    );
    return Uri.parse(_api.options.baseUrl)
        .resolve(response.data!['downloadUrl'] as String)
        .toString();
  }

  Future<void> delete({
    required String projectId,
    required String attachmentId,
  }) async {
    await _api.delete<void>(
      '${ApiEndpoints.ownerProjectAttachments(projectId)}/$attachmentId',
    );
  }
}

class UploadedFileAsset {
  final String fileAssetId;
  final String fileName;
  final String mimeType;
  final int sizeBytes;

  const UploadedFileAsset({
    required this.fileAssetId,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
  });
}
