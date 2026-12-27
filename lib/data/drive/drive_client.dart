import 'drive_prefs.dart';

enum DriveErrorKind {
  notConfigured,
  canceled,
  authRequired,
  configuration,
  network,
  server,
  notFound,
  unknown,
}

/// A user-readable failure from Google Drive sign-in or the Drive API.
class DriveException implements Exception {
  const DriveException(
    this.message, {
    this.kind = DriveErrorKind.unknown,
    this.statusCode,
  });

  const DriveException.notConfigured([
    String message =
        'Google Drive isn’t set up yet. Add your Google OAuth client ID first.',
  ]) : this(message, kind: DriveErrorKind.notConfigured);

  const DriveException.canceled([
    String message = 'Google Drive connection was canceled.',
  ]) : this(message, kind: DriveErrorKind.canceled);

  const DriveException.authRequired([
    String message =
        'Google Drive access expired. Reconnect Google Drive to continue.',
  ]) : this(message, statusCode: 401, kind: DriveErrorKind.authRequired);

  const DriveException.network([
    String message =
        'Couldn’t reach Google Drive. Check your connection and try again.',
  ]) : this(message, kind: DriveErrorKind.network);

  const DriveException.notFound([
    String message = 'No Reelback backup was found in your Google Drive yet.',
  ]) : this(message, statusCode: 404, kind: DriveErrorKind.notFound);

  final String message;
  final DriveErrorKind kind;
  final int? statusCode;

  bool get isAuthRequired => kind == DriveErrorKind.authRequired;
  bool get isCanceled => kind == DriveErrorKind.canceled;

  @override
  String toString() => 'DriveException(${kind.name}, $statusCode): $message';
}

/// Metadata for the single Reelback backup file kept in Drive.
class DriveBackupFile {
  const DriveBackupFile({
    required this.id,
    required this.name,
    required this.modifiedTime,
    this.sizeBytes,
  });

  final String id;
  final String name;
  final DateTime modifiedTime;
  final int? sizeBytes;
}

/// High-level boundary around Google sign-in and the Drive REST calls. The
/// Backup screen and controller depend on this instead of platform plugins so
/// everything except the live OAuth handshake is testable with a fake.
abstract interface class DriveClient {
  /// Interactive Google sign-in plus Drive-file authorization.
  Future<DriveAccount> connect(String clientId);

  /// Revokes this app's Google authorization and clears the cached account.
  Future<void> disconnect(String clientId);

  /// Returns the current backup file metadata, or null if none exists yet.
  Future<DriveBackupFile?> latestBackup(
    String clientId, {
    bool interactive = false,
  });

  /// Creates or updates `reelback-backup.json` inside the Reelback folder.
  Future<DriveBackupFile> uploadBackup(
    String clientId,
    String json, {
    bool interactive = false,
  });

  /// Downloads the JSON content of a Reelback backup file.
  Future<String> downloadBackup(
    String clientId,
    String fileId, {
    bool interactive = false,
  });
}
