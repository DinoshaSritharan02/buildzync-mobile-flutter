import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/api_endpoints.dart';
import '../errors/exceptions.dart';
import '../network/dio_client.dart';

class PresignedUploadGrant {
  final String fileAssetId;
  final String objectKey;
  final String uploadMethod;
  final String uploadUrl;
  final Map<String, String> requiredHeaders;
  final String storageProvider;

  const PresignedUploadGrant({
    required this.fileAssetId,
    required this.objectKey,
    required this.uploadMethod,
    required this.uploadUrl,
    required this.requiredHeaders,
    required this.storageProvider,
  });

  factory PresignedUploadGrant.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['requiredHeaders'];
    final headers = <String, String>{};
    if (rawHeaders is Map) {
      for (final entry in rawHeaders.entries) {
        headers[entry.key.toString()] = entry.value.toString();
      }
    }
    return PresignedUploadGrant(
      fileAssetId: json['fileAssetId']?.toString() ?? '',
      objectKey: json['objectKey']?.toString() ?? '',
      uploadMethod: json['uploadMethod']?.toString() ?? 'PUT',
      uploadUrl: json['uploadUrl']?.toString() ?? '',
      requiredHeaders: headers,
      storageProvider: json['storageProvider']?.toString() ?? 'Unknown',
    );
  }
}

class CompletedUploadResult {
  final String fileAssetId;
  final String objectKey;
  final String fileName;
  final String mimeType;
  final int sizeBytes;
  final String sha256;
  final String storageState;
  final String storageProvider;
  final String downloadUrlEndpoint;

  const CompletedUploadResult({
    required this.fileAssetId,
    required this.objectKey,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
    required this.sha256,
    required this.storageState,
    required this.storageProvider,
    required this.downloadUrlEndpoint,
  });

  factory CompletedUploadResult.fromJson(Map<String, dynamic> json) =>
      CompletedUploadResult(
        fileAssetId: json['fileAssetId']?.toString() ?? '',
        objectKey: json['objectKey']?.toString() ?? '',
        fileName: json['fileName']?.toString() ?? '',
        mimeType: json['mimeType']?.toString() ?? 'application/pdf',
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        sha256: json['sha256']?.toString() ?? '',
        storageState: json['storageState']?.toString() ?? 'Active',
        storageProvider: json['storageProvider']?.toString() ?? 'Unknown',
        downloadUrlEndpoint: json['downloadUrlEndpoint']?.toString() ?? '',
      );
}

class PresignedDownloadGrant {
  final String fileAssetId;
  final String fileName;
  final String mimeType;
  final int sizeBytes;
  final String downloadUrl;
  final String storageProvider;

  const PresignedDownloadGrant({
    required this.fileAssetId,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
    required this.downloadUrl,
    required this.storageProvider,
  });

  factory PresignedDownloadGrant.fromJson(Map<String, dynamic> json) =>
      PresignedDownloadGrant(
        fileAssetId: json['fileAssetId']?.toString() ?? '',
        fileName: json['fileName']?.toString() ?? '',
        mimeType: json['mimeType']?.toString() ?? 'application/pdf',
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        downloadUrl: json['downloadUrl']?.toString() ?? '',
        storageProvider: json['storageProvider']?.toString() ?? 'Unknown',
      );
}

/// Option 2 Direct Cloudflare R2 Object Storage repository for BuildZync Mobile.
class FileStorageRepository {
  final Dio _apiDio;
  final Dio _directDio;

  FileStorageRepository(this._apiDio, [Dio? directDio])
      : _directDio = directDio ?? Dio();

  Future<PresignedUploadGrant> presignUpload({
    required String fileName,
    required String mimeType,
    required int sizeBytes,
    String category = 'ProjectDocument',
    String? projectId,
    String accessClass = 'OwnerShared',
  }) async {
    try {
      final res = await _apiDio.post(
        ApiEndpoints.presignUpload,
        data: {
          'fileName': fileName,
          'mimeType': mimeType,
          'sizeBytes': sizeBytes,
          'category': category,
          if (projectId != null) 'projectId': projectId,
          'accessClass': accessClass,
        },
      );
      return PresignedUploadGrant.fromJson(
        Map<String, dynamic>.from(res.data as Map),
      );
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  /// Uploads raw bytes via direct presigned PUT (omitting BuildZync Authorization
  /// headers for remote Cloudflare R2 URLs so SigV4 signatures validate cleanly),
  /// then calls /complete to verify %PDF- / SHA-256 and activate the FileAsset.
  Future<CompletedUploadResult> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String category = 'ProjectDocument',
    String? projectId,
    String accessClass = 'OwnerShared',
  }) async {
    final grant = await presignUpload(
      fileName: fileName,
      mimeType: mimeType,
      sizeBytes: bytes.length,
      category: category,
      projectId: projectId,
      accessClass: accessClass,
    );

    final putHeaders = <String, dynamic>{
      ...grant.requiredHeaders,
      'Content-Type': grant.requiredHeaders['Content-Type'] ?? mimeType,
    };

    try {
      final isAbsoluteRemote = grant.uploadUrl.startsWith('http://') ||
          grant.uploadUrl.startsWith('https://');
      final uploader = isAbsoluteRemote ? _directDio : _apiDio;
      await uploader.request<dynamic>(
        grant.uploadUrl,
        data: Stream.fromIterable([bytes]),
        options: Options(
          method: grant.uploadMethod,
          headers: {
            ...putHeaders,
            Headers.contentLengthHeader: bytes.length,
          },
        ),
      );

      final completeRes = await _apiDio.post(
        ApiEndpoints.completeFileUpload(grant.fileAssetId),
        data: const <String, dynamic>{},
      );
      return CompletedUploadResult.fromJson(
        Map<String, dynamic>.from(completeRes.data as Map),
      );
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  Future<PresignedDownloadGrant> getDownloadUrl(
    String fileAssetId, {
    bool inline = true,
  }) async {
    try {
      final res = await _apiDio.get(
        ApiEndpoints.fileDownloadUrl(fileAssetId),
        queryParameters: {'inline': inline},
      );
      return PresignedDownloadGrant.fromJson(
        Map<String, dynamic>.from(res.data as Map),
      );
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }

  Future<Uint8List> downloadBytesFromUrl(String downloadUrl) async {
    try {
      final isAbsolute = downloadUrl.startsWith('http://') ||
          downloadUrl.startsWith('https://');
      final client = isAbsolute ? _directDio : _apiDio;
      final res = await client.get<List<int>>(
        downloadUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(res.data ?? const <int>[]);
    } on DioException catch (e) {
      throw unwrapBuildZyncError(e);
    }
  }
}

final fileStorageRepositoryProvider = Provider<FileStorageRepository>((ref) {
  return FileStorageRepository(ref.watch(dioProvider));
});
