// ignore_for_file: prefer_initializing_formals

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Optional compile-time Google OAuth **web** client ID. A runtime value saved
/// from the Backup screen takes precedence. The client ID is public, not a
/// secret; no client secret or token is ever bundled with the app.
const String builtInGoogleClientId = String.fromEnvironment(
  'GOOGLE_OAUTH_CLIENT_ID',
);

/// The Google account connected to Drive, shown in Backup & restore.
class DriveAccount {
  const DriveAccount({required this.email, this.displayName, this.photoUrl});

  factory DriveAccount.fromJson(Map<String, dynamic> json) {
    return DriveAccount(
      email: json['email']?.toString() ?? '',
      displayName: json['displayName']?.toString(),
      photoUrl: json['photoUrl']?.toString(),
    );
  }

  final String email;
  final String? displayName;
  final String? photoUrl;

  bool get isValid => email.trim().isNotEmpty;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'email': email,
    'displayName': displayName,
    'photoUrl': photoUrl,
  };
}

/// Persistence for Google Drive connection details. Kept out of the SQLite
/// settings table on purpose so a backup never carries another account's
/// connection state, and the account email is stored in secure storage.
abstract interface class DrivePrefsStore {
  Future<String?> readClientId();
  Future<void> writeClientId(String? clientId);
  Future<DriveAccount?> readAccount();
  Future<void> writeAccount(DriveAccount? account);
  Future<DateTime?> readLastBackupAt();
  Future<void> writeLastBackupAt(DateTime? at);
  Future<int?> readLastBackupTitleCount();
  Future<void> writeLastBackupTitleCount(int? count);
  Future<bool?> readAutoBackup();
  Future<void> writeAutoBackup(bool value);
}

class SecureDrivePrefsStore implements DrivePrefsStore {
  SecureDrivePrefsStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String clientIdKey = 'google_drive_oauth_client_id';
  static const String accountKey = 'google_drive_account';
  static const String lastBackupAtKey = 'google_drive_last_backup_at';
  static const String lastBackupCountKey = 'google_drive_last_backup_count';
  static const String autoBackupKey = 'google_drive_auto_backup';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readClientId() async {
    final value = await _storage.read(key: clientIdKey);
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  @override
  Future<void> writeClientId(String? clientId) {
    final trimmed = clientId?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return _storage.delete(key: clientIdKey);
    }
    return _storage.write(key: clientIdKey, value: trimmed);
  }

  @override
  Future<DriveAccount?> readAccount() async {
    final raw = await _storage.read(key: accountKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final account = DriveAccount.fromJson(Map<String, dynamic>.from(decoded));
      return account.isValid ? account : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeAccount(DriveAccount? account) {
    if (account == null) return _storage.delete(key: accountKey);
    return _storage.write(key: accountKey, value: jsonEncode(account.toJson()));
  }

  @override
  Future<DateTime?> readLastBackupAt() async {
    final raw = await _storage.read(key: lastBackupAtKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  @override
  Future<void> writeLastBackupAt(DateTime? at) {
    if (at == null) return _storage.delete(key: lastBackupAtKey);
    return _storage.write(
      key: lastBackupAtKey,
      value: at.toUtc().toIso8601String(),
    );
  }

  @override
  Future<int?> readLastBackupTitleCount() async {
    final raw = await _storage.read(key: lastBackupCountKey);
    return raw == null ? null : int.tryParse(raw);
  }

  @override
  Future<void> writeLastBackupTitleCount(int? count) {
    if (count == null) return _storage.delete(key: lastBackupCountKey);
    return _storage.write(key: lastBackupCountKey, value: '$count');
  }

  @override
  Future<bool?> readAutoBackup() async {
    final raw = await _storage.read(key: autoBackupKey);
    if (raw == null) return null;
    return raw == 'true';
  }

  @override
  Future<void> writeAutoBackup(bool value) =>
      _storage.write(key: autoBackupKey, value: '$value');
}

/// In-memory preferences for tests and previews.
class MemoryDrivePrefsStore implements DrivePrefsStore {
  MemoryDrivePrefsStore({
    String? clientId,
    DriveAccount? account,
    DateTime? lastBackupAt,
    int? lastBackupTitleCount,
    bool? autoBackup,
  }) : _clientId = clientId,
       _account = account,
       _lastBackupAt = lastBackupAt,
       _lastBackupTitleCount = lastBackupTitleCount,
       _autoBackup = autoBackup;

  String? _clientId;
  DriveAccount? _account;
  DateTime? _lastBackupAt;
  int? _lastBackupTitleCount;
  bool? _autoBackup;

  @override
  Future<String?> readClientId() async => _clientId;

  @override
  Future<void> writeClientId(String? clientId) async {
    final trimmed = clientId?.trim();
    _clientId = trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  @override
  Future<DriveAccount?> readAccount() async => _account;

  @override
  Future<void> writeAccount(DriveAccount? account) async {
    _account = account;
  }

  @override
  Future<DateTime?> readLastBackupAt() async => _lastBackupAt;

  @override
  Future<void> writeLastBackupAt(DateTime? at) async {
    _lastBackupAt = at;
  }

  @override
  Future<int?> readLastBackupTitleCount() async => _lastBackupTitleCount;

  @override
  Future<void> writeLastBackupTitleCount(int? count) async {
    _lastBackupTitleCount = count;
  }

  @override
  Future<bool?> readAutoBackup() async => _autoBackup;

  @override
  Future<void> writeAutoBackup(bool value) async {
    _autoBackup = value;
  }
}
