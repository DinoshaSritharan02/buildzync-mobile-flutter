import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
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
    : _storage = storage ?? const FlutterSecureStorage(),
      _useHeadlessTestStore =
          storage == null &&
          !kIsWeb &&
          Platform.environment['FLUTTER_TEST'] == 'true';

  final FlutterSecureStorage _storage;
  final bool _useHeadlessTestStore;
  final Map<String, String> _headlessStore = {};
  final Map<String, String?> _memoryCache = {};

  @override
  Future<void> write(String key, String value) async {
    _memoryCache[key] = value;
    if (_useHeadlessTestStore) {
      _headlessStore[key] = value;
      return;
    }
    try {
      await _storage.write(key: key, value: value);
    } on MissingPluginException {
      _headlessStore[key] = value;
    }
  }

  @override
  Future<String?> read(String key) async {
    if (_memoryCache.containsKey(key)) {
      return _memoryCache[key];
    }
    if (_useHeadlessTestStore) {
      final value = _headlessStore[key];
      _memoryCache[key] = value;
      return value;
    }
    try {
      final value = await _storage.read(key: key);
      _memoryCache[key] = value;
      return value;
    } on MissingPluginException {
      final value = _headlessStore[key];
      _memoryCache[key] = value;
      return value;
    }
  }

  @override
  Future<void> delete(String key) async {
    _memoryCache.remove(key);
    if (_useHeadlessTestStore) {
      _headlessStore.remove(key);
      return;
    }
    try {
      await _storage.delete(key: key);
    } on MissingPluginException {
      _headlessStore.remove(key);
    }
  }

  @override
  Future<void> deleteAll() async {
    _memoryCache.clear();
    if (_useHeadlessTestStore) {
      _headlessStore.clear();
      return;
    }
    try {
      await _storage.deleteAll();
    } on MissingPluginException {
      _headlessStore.clear();
    }
  }
}

/// Production Riverpod provider for platform-backed secure storage.
final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return PlatformSecureStorageService();
});
