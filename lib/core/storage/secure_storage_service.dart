import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Riverpod provider for secure storage service
final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return InMemorySecureStorageService();
});
