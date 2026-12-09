import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:buildzync_mobile_flutter/core/storage/secure_storage_service.dart';
import 'package:buildzync_mobile_flutter/shared/utils/image_cache_helper.dart';

class _CountingFlutterSecureStorage extends FlutterSecureStorage {
  int readCalls = 0;
  int writeCalls = 0;
  int deleteCalls = 0;
  final Map<String, String> backing = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    readCalls++;
    return backing[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    writeCalls++;
    if (value == null) {
      backing.remove(key);
    } else {
      backing[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deleteCalls++;
    backing.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    backing.clear();
  }
}

void main() {
  test('application provider uses platform secure storage by default', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(secureStorageProvider),
      isA<PlatformSecureStorageService>(),
    );
    expect(
      container.read(secureStorageProvider),
      isNot(isA<InMemorySecureStorageService>()),
    );
  });

  test('PlatformSecureStorageService caches reads in memory and invalidates on write/delete', () async {
    final backing = _CountingFlutterSecureStorage();
    final service = PlatformSecureStorageService(storage: backing);

    expect(await service.read('token'), isNull);
    expect(await service.read('token'), isNull);
    expect(backing.readCalls, 1);

    await service.write('token', 'abc-123');
    expect(await service.read('token'), 'abc-123');
    expect(backing.readCalls, 1);
    expect(backing.writeCalls, 1);

    await service.delete('token');
    expect(await service.read('token'), isNull);
    expect(backing.deleteCalls, 1);
    expect(backing.readCalls, 2);
  });

  testWidgets('resolveImageCacheDimension safely skips infinite/non-positive dimensions', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(devicePixelRatio: 2.5),
        child: Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(resolveImageCacheDimension(ctx, null), isNull);
    expect(resolveImageCacheDimension(ctx, double.infinity), isNull);
    expect(resolveImageCacheDimension(ctx, double.nan), isNull);
    expect(resolveImageCacheDimension(ctx, 0), isNull);
    expect(resolveImageCacheDimension(ctx, -10), isNull);
    expect(resolveImageCacheDimension(ctx, 76), 190);
    expect(resolveImageCacheDimension(ctx, 2000), 1440);
  });
}
