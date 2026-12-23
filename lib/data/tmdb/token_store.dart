import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistence for the TMDB Read Access Token. The token never touches the
/// SQLite database, backups, logs, or source control.
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String storageKey = 'tmdb_read_access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() async {
    final value = await _storage.read(key: storageKey);
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  @override
  Future<void> write(String token) =>
      _storage.write(key: storageKey, value: token.trim());

  @override
  Future<void> clear() => _storage.delete(key: storageKey);
}

/// In-memory store for tests and previews.
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this._token]);

  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token.trim();

  @override
  Future<void> clear() async => _token = null;
}
