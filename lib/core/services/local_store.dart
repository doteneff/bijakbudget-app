import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small settings kept in the platform keystore. Tests substitute an in-memory one.
abstract class LocalStore {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

class SecureStore implements LocalStore {
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      // Unreadable after a device restore: treat it as absent and sign in again.
      await _storage.delete(key: key);
      return null;
    }
  }

  @override
  Future<void> write(String key, String? value) => value == null
      ? _storage.delete(key: key)
      : _storage.write(key: key, value: value);
}
