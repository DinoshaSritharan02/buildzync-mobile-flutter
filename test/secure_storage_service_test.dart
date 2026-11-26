import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:buildzync_mobile_flutter/core/storage/secure_storage_service.dart';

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
}
