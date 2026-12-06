import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:buildzync_mobile_flutter/core/constants/api_endpoints.dart';
import 'package:buildzync_mobile_flutter/core/update/app_update_service.dart';

class _FakeBridge implements AppUpdatePlatformBridge {
  final InstalledAppVersion? version;
  bool canInstall = true;
  String? lastInstalledPath;

  _FakeBridge(this.version);

  @override
  Future<InstalledAppVersion?> getAppVersion() async => version;

  @override
  Future<bool> canInstallPackages() async => canInstall;

  @override
  Future<void> openUnknownSourcesSettings() async {}

  @override
  Future<bool> installApk(String filePath) async {
    lastInstalledPath = filePath;
    return true;
  }
}

class _StubHttpAdapter implements HttpClientAdapter {
  final dynamic payload;
  String? lastPath;

  _StubHttpAdapter(this.payload);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastPath = options.path;
    return ResponseBody.fromString(
      payload as String,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  test('checkForUpdate returns update info when remote versionCode is newer', () async {
    final dio = Dio()
      ..httpClientAdapter = _StubHttpAdapter(
        '{"available":true,"versionCode":2,"versionName":"1.0.1","apkSizeBytes":70000000,"releaseNotes":"Online OTA support","downloadUrl":"https://r2.example.test/apk"}',
      );
    final bridge = _FakeBridge(
      const InstalledAppVersion(versionCode: 1, versionName: '1.0.0', updatesDir: '/tmp/updates'),
    );
    final service = AppUpdateService(apiDio: dio, bridge: bridge);

    final update = await service.checkForUpdate();
    expect(update, isNotNull);
    expect(update!.versionCode, 2);
    expect(update.versionName, '1.0.1');
    expect(dio.httpClientAdapter, isA<_StubHttpAdapter>());
    expect((dio.httpClientAdapter as _StubHttpAdapter).lastPath, ApiEndpoints.mobileReleaseAndroid);
  });

  test('checkForUpdate returns null when already on latest version or unavailable', () async {
    final dio = Dio()
      ..httpClientAdapter = _StubHttpAdapter(
        '{"available":true,"versionCode":2,"versionName":"1.0.1","downloadUrl":"https://r2.example.test/apk"}',
      );
    final sameVersionBridge = _FakeBridge(
      const InstalledAppVersion(versionCode: 2, versionName: '1.0.1', updatesDir: '/tmp/updates'),
    );
    expect(await AppUpdateService(apiDio: dio, bridge: sameVersionBridge).checkForUpdate(), isNull);

    final unavailableDio = Dio()..httpClientAdapter = _StubHttpAdapter('{"available":false}');
    final olderBridge = _FakeBridge(
      const InstalledAppVersion(versionCode: 1, versionName: '1.0.0', updatesDir: '/tmp/updates'),
    );
    expect(await AppUpdateService(apiDio: unavailableDio, bridge: olderBridge).checkForUpdate(), isNull);
  });
}
