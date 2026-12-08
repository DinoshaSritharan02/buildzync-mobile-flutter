import 'package:buildzync_mobile_flutter/core/constants/api_endpoints.dart';
import 'package:buildzync_mobile_flutter/core/update/app_update_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBridge implements AppUpdatePlatformBridge {
  final InstalledAppVersion version;

  _FakeBridge(this.version);

  @override
  Future<bool> canInstallPackages() async => true;

  @override
  Future<InstalledAppVersion?> getAppVersion() async => version;

  @override
  Future<bool> installApk(String filePath) async => true;

  @override
  Future<void> openUnknownSourcesSettings() async {}
}

Dio _mockReleaseDio({
  required int remoteCode,
  required String remoteName,
}) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        if (options.path == ApiEndpoints.mobileReleaseAndroid) {
          return handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'available': true,
                'platform': 'android',
                'abi': 'arm64-v8a',
                'versionCode': remoteCode,
                'versionName': remoteName,
                'apkSizeBytes': 30309216,
                'releaseNotes': 'Update available',
                'mandatory': false,
                'downloadUrl': 'https://r2.example.test/app.apk',
              },
            ),
          );
        }
        return handler.reject(DioException(requestOptions: options));
      },
    ),
  );
  return dio;
}

void main() {
  test('detects update when split-ABI versionCode increases (2007 -> 2009)', () async {
    final service = AppUpdateService(
      apiDio: _mockReleaseDio(remoteCode: 2009, remoteName: '1.0.8'),
      bridge: _FakeBridge(
        const InstalledAppVersion(
          versionCode: 2007,
          versionName: '1.0.6',
          updatesDir: '/tmp/updates',
          primaryAbi: 'arm64-v8a',
        ),
      ),
    );

    final update = await service.checkForUpdate();
    expect(update, isNotNull);
    expect(update!.versionCode, 2009);
    expect(update.versionName, '1.0.8');
  });

  test('detects update via semver fallback when server reports unprefixed versionCode (2007 vs 9)', () async {
    final service = AppUpdateService(
      apiDio: _mockReleaseDio(remoteCode: 9, remoteName: '1.0.8'),
      bridge: _FakeBridge(
        const InstalledAppVersion(
          versionCode: 2007,
          versionName: '1.0.6',
          updatesDir: '/tmp/updates',
          primaryAbi: 'arm64-v8a',
        ),
      ),
    );

    final update = await service.checkForUpdate();
    expect(update, isNotNull);
    expect(update!.versionName, '1.0.8');
  });

  test('returns null when installed version matches remote version', () async {
    final service = AppUpdateService(
      apiDio: _mockReleaseDio(remoteCode: 2009, remoteName: '1.0.8'),
      bridge: _FakeBridge(
        const InstalledAppVersion(
          versionCode: 2009,
          versionName: '1.0.8',
          updatesDir: '/tmp/updates',
          primaryAbi: 'arm64-v8a',
        ),
      ),
    );

    final update = await service.checkForUpdate();
    expect(update, isNull);
  });
}
