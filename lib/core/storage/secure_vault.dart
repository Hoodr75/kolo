import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Hardware-backed key-value storage for secrets (MASVS-STORAGE-1):
/// the iOS Keychain (this device only, never synced to iCloud) and the
/// Android Keystore with AES-GCM.
abstract interface class SecureVault {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

class PlatformSecureVault implements SecureVault {
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accountName: 'com.portfolio.kolo.vault',
      accessibility: KeychainAccessibility.unlocked_this_device,
      synchronizable: false,
    ),
    aOptions: AndroidOptions(storageNamespace: 'kolo_vault'),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}

/// In-memory vault for tests.
class MemoryVault implements SecureVault {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<void> deleteAll() async => values.clear();
}
