import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstract contract for secure credential and token storage (Keychain/Keystore).
abstract interface class SecureStorageService {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

/// In-memory implementation of [SecureStorageService] for testing and initial bootstrap.
class InMemorySecureStorageService implements SecureStorageService {
  final Map<String, String> _storage = {};

  @override
  Future<void> write(String key, String value) async {
    _storage[key] = value;
  }

  @override
  Future<String?> read(String key) async {
    return _storage[key];
  }

  @override
  Future<void> delete(String key) async {
    _storage.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    _storage.clear();
  }
}

/// Platform-backed credential storage for the running application.
/// Uses Apple Keychain on iOS/macOS and Android Keystore-backed storage on Android.
/// Keep [InMemorySecureStorageService] for tests only.
class PlatformSecureStorageService implements SecureStorageService {
  PlatformSecureStorageService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}

/// Production Riverpod provider for platform-backed secure storage.
final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return PlatformSecureStorageService();
});
