import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/api_endpoints.dart';
import '../network/dio_client.dart';

class InstalledAppVersion {
  final int versionCode;
  final String versionName;
  final String updatesDir;
  final String? primaryAbi;

  const InstalledAppVersion({
    required this.versionCode,
    required this.versionName,
    required this.updatesDir,
    this.primaryAbi,
  });
}

class AppUpdateInfo {
  final int versionCode;
  final String versionName;
  final String downloadUrl;
  final String releaseNotes;
  final int apkSizeBytes;
  final String? sha256;
  final bool mandatory;

  const AppUpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.downloadUrl,
    required this.releaseNotes,
    required this.apkSizeBytes,
    this.sha256,
    this.mandatory = false,
  });

  double get sizeMb => apkSizeBytes > 0 ? apkSizeBytes / (1024 * 1024) : 0;
}

abstract interface class AppUpdatePlatformBridge {
  Future<InstalledAppVersion?> getAppVersion();
  Future<bool> canInstallPackages();
  Future<void> openUnknownSourcesSettings();
  Future<bool> installApk(String filePath);
}

class MethodChannelAppUpdateBridge implements AppUpdatePlatformBridge {
  static const MethodChannel _channel = MethodChannel('com.buildzync/app_updater');

  @override
  Future<InstalledAppVersion?> getAppVersion() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      if (raw == null) return null;
      final code = (raw['versionCode'] as num?)?.toInt();
      final name = raw['versionName']?.toString();
      final dir = raw['updatesDir']?.toString();
      final abi = raw['primaryAbi']?.toString().trim();
      if (code == null || name == null || dir == null || dir.isEmpty) {
        return null;
      }
      return InstalledAppVersion(
        versionCode: code,
        versionName: name,
        updatesDir: dir,
        primaryAbi: (abi != null && abi.isNotEmpty) ? abi : null,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<bool> canInstallPackages() async {
    try {
      final res = await _channel.invokeMethod<bool>('canInstallPackages');
      return res ?? true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> openUnknownSourcesSettings() async {
    try {
      await _channel.invokeMethod<bool>('openUnknownSourcesSettings');
    } on MissingPluginException {
      // Unsupported platform
    } on PlatformException {
      // Ignore
    }
  }

  @override
  Future<bool> installApk(String filePath) async {
    try {
      final res = await _channel.invokeMethod<bool>('installApk', {'path': filePath});
      return res ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}

class AppUpdateService {
  final Dio _apiDio;
  final AppUpdatePlatformBridge _bridge;
  final Dio Function() _downloadDioFactory;

  AppUpdateService({
    required Dio apiDio,
    AppUpdatePlatformBridge? bridge,
    Dio Function()? downloadDioFactory,
  })  : _apiDio = apiDio,
        _bridge = bridge ?? MethodChannelAppUpdateBridge(),
        _downloadDioFactory =
            downloadDioFactory ??
            (() => Dio(
                  BaseOptions(
                    connectTimeout: const Duration(seconds: 20),
                    receiveTimeout: const Duration(minutes: 5),
                  ),
                ));

  Future<InstalledAppVersion?> getInstalledVersion() => _bridge.getAppVersion();

  Future<AppUpdateInfo?> checkForUpdate() async {
    final installed = await _bridge.getAppVersion();
    if (installed == null) return null;

    final abi = installed.primaryAbi?.trim();
    final response = await _apiDio.get(
      ApiEndpoints.mobileReleaseAndroid,
      queryParameters: abi != null && abi.isNotEmpty ? {'abi': abi} : null,
    );
    final data = response.data;
    if (data is! Map) return null;
    if (data['available'] != true) return null;

    final remoteCode = (data['versionCode'] as num?)?.toInt() ?? 0;
    final remoteName = data['versionName']?.toString().trim() ?? '';
    final downloadUrl = data['downloadUrl']?.toString().trim() ?? '';

    if (remoteName.isEmpty ||
        downloadUrl.isEmpty ||
        !_isRemoteNewer(
          remoteCode,
          remoteName,
          installed.versionCode,
          installed.versionName,
        )) {
      return null;
    }

    return AppUpdateInfo(
      versionCode: remoteCode,
      versionName: remoteName,
      downloadUrl: downloadUrl,
      releaseNotes: data['releaseNotes']?.toString().trim() ?? 'Bug fixes and improvements.',
      apkSizeBytes: (data['apkSizeBytes'] as num?)?.toInt() ?? 0,
      sha256: data['sha256']?.toString(),
      mandatory: data['mandatory'] == true,
    );
  }

  static bool _isRemoteNewer(
    int remoteCode,
    String remoteName,
    int installedCode,
    String installedName,
  ) {
    if (remoteCode > installedCode) {
      return true;
    }
    final remoteParts = _parseSemverParts(remoteName);
    final installedParts = _parseSemverParts(installedName);
    if (remoteParts == null || installedParts == null) {
      return false;
    }
    final maxLen = remoteParts.length > installedParts.length
        ? remoteParts.length
        : installedParts.length;
    for (var i = 0; i < maxLen; i++) {
      final r = i < remoteParts.length ? remoteParts[i] : 0;
      final inst = i < installedParts.length ? installedParts[i] : 0;
      if (r > inst) return true;
      if (r < inst) return false;
    }
    return false;
  }

  static List<int>? _parseSemverParts(String versionName) {
    final core = versionName.trim().split('+').first.split('-').first;
    if (core.isEmpty) return null;
    final segments = core.split('.');
    final parsed = <int>[];
    for (final s in segments) {
      final n = int.tryParse(s.trim());
      if (n == null) return null;
      parsed.add(n);
    }
    return parsed;
  }

  Future<bool> canInstallPackages() => _bridge.canInstallPackages();

  Future<void> openUnknownSourcesSettings() => _bridge.openUnknownSourcesSettings();

  Future<bool> downloadAndInstall(
    AppUpdateInfo info, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final installed = await _bridge.getAppVersion();
    if (installed == null) return false;

    final savePath =
        '${installed.updatesDir}/buildzync-owner-v${info.versionName}-b${info.versionCode}.apk';

    // Fresh Dio without Authorization header so Cloudflare R2 presigned URL signature remains intact.
    final downloader = _downloadDioFactory();
    await downloader.download(
      info.downloadUrl,
      savePath,
      cancelToken: cancelToken,
      deleteOnError: true,
      onReceiveProgress: onProgress,
    );

    return _bridge.installApk(savePath);
  }
}

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService(apiDio: ref.watch(dioProvider));
});

/// Holds the latest discovered Android update so Account & Settings can badge it
/// if the user dismissed the launch prompt with "Later".
class AvailableAppUpdateNotifier extends Notifier<AppUpdateInfo?> {
  @override
  AppUpdateInfo? build() => null;

  void setUpdate(AppUpdateInfo? update) => state = update;
}

final availableAppUpdateProvider =
    NotifierProvider<AvailableAppUpdateNotifier, AppUpdateInfo?>(
  AvailableAppUpdateNotifier.new,
);
