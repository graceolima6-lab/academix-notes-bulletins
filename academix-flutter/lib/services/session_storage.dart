import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Ce que l'application retient entre deux ouvertures.
abstract class SessionStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String? value);
}

/// Stockage chiffré par le téléphone (Keystore Android, Keychain iOS).
class SecureSessionStorage implements SessionStorage {
  const SecureSessionStorage();

  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      // Donnée illisible (après une restauration, par exemple) : on repart à zéro.
      return null;
    }
  }

  @override
  Future<void> write(String key, String? value) => value == null
      ? _storage.delete(key: key)
      : _storage.write(key: key, value: value);
}
