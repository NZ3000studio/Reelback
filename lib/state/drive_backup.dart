import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/backup_service.dart';
import '../data/drive/drive_client.dart';
import '../data/drive/drive_prefs.dart';
import '../data/drive/google_drive_client.dart';
import 'providers.dart';

/// Secure storage for the Google Drive connection (never part of backups).
final drivePrefsProvider = Provider<DrivePrefsStore>((ref) {
  return SecureDrivePrefsStore();
});

/// Google sign-in + Drive REST boundary. Overridden with a fake in tests.
final driveClientProvider = Provider<DriveClient>((ref) {
  return GoogleDriveClient();
});

/// Current Google Drive connection, last backup and auto-backup state.
class DriveBackupState {
  const DriveBackupState({
    this.clientId,
    this.account,
    this.lastBackupAt,
    this.lastBackupTitleCount,
    this.autoBackup = true,
    this.remoteFile,
    this.needsReconnect = false,
  });

  final String? clientId;
  final DriveAccount? account;
  final DateTime? lastBackupAt;
  final int? lastBackupTitleCount;
  final bool autoBackup;
  final DriveBackupFile? remoteFile;
  final bool needsReconnect;

  bool get configured => clientId != null && clientId!.trim().isNotEmpty;
  bool get connected => account != null;

  bool get hasBaseline => lastBackupAt != null;

  /// True when Drive holds a backup from another device/newer session that
  /// this device has not backed up or restored yet. Prevents auto backup from
  /// silently overwriting it before the user chooses.
  bool get remoteIsNewer {
    final remote = remoteFile;
    if (remote == null) return false;
    final local = lastBackupAt;
    if (local == null) return true;
    return remote.modifiedTime.isAfter(local.add(const Duration(seconds: 2)));
  }

  bool get autoBackupReady =>
      configured &&
      connected &&
      autoBackup &&
      !needsReconnect &&
      hasBaseline &&
      !remoteIsNewer;

  DriveBackupState copyWith({
    String? clientId,
    bool clearClientId = false,
    DriveAccount? account,
    bool clearAccount = false,
    DateTime? lastBackupAt,
    bool clearLastBackup = false,
    int? lastBackupTitleCount,
    bool clearLastBackupTitleCount = false,
    bool? autoBackup,
    DriveBackupFile? remoteFile,
    bool clearRemoteFile = false,
    bool? needsReconnect,
  }) {
    return DriveBackupState(
      clientId: clearClientId ? null : (clientId ?? this.clientId),
      account: clearAccount ? null : (account ?? this.account),
      lastBackupAt: clearLastBackup
          ? null
          : (lastBackupAt ?? this.lastBackupAt),
      lastBackupTitleCount: clearLastBackupTitleCount
          ? null
          : (lastBackupTitleCount ?? this.lastBackupTitleCount),
      autoBackup: autoBackup ?? this.autoBackup,
      remoteFile: clearRemoteFile ? null : (remoteFile ?? this.remoteFile),
      needsReconnect: needsReconnect ?? this.needsReconnect,
    );
  }
}

class DriveRestoreResult {
  const DriveRestoreResult({required this.data, required this.file});

  final BackupData data;
  final DriveBackupFile file;
}

final driveBackupProvider =
    AsyncNotifierProvider<DriveBackupController, DriveBackupState>(
      DriveBackupController.new,
    );

class DriveBackupController extends AsyncNotifier<DriveBackupState> {
  @override
  Future<DriveBackupState> build() async {
    final prefs = ref.watch(drivePrefsProvider);
    final storedClientId = await _safe(prefs.readClientId);
    final account = await _safe(prefs.readAccount);
    final lastBackupAt = await _safe(prefs.readLastBackupAt);
    final lastCount = await _safe(prefs.readLastBackupTitleCount);
    final autoBackup = await _safe(prefs.readAutoBackup);
    final builtIn = builtInGoogleClientId.trim();
    final clientId = storedClientId ?? (builtIn.isEmpty ? null : builtIn);
    return DriveBackupState(
      clientId: clientId,
      account: account,
      lastBackupAt: lastBackupAt,
      lastBackupTitleCount: lastCount,
      autoBackup: autoBackup ?? true,
    );
  }

  Future<T?> _safe<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } catch (_) {
      return null;
    }
  }

  Future<void> _ignore(Future<void> Function() write) async {
    try {
      await write();
    } catch (_) {
      // Connection/preferences still work in memory if secure storage is
      // unavailable; the next operation retries.
    }
  }

  DriveBackupState? get _current => state.value;

  DriveException _notReady() => const DriveException(
    'Google Drive settings are still loading. Try again.',
  );

  /// Saves the Web OAuth client ID so the user can set up Drive without
  /// rebuilding the APK. A compile-time `GOOGLE_OAUTH_CLIENT_ID` is used when
  /// nothing was saved here.
  Future<void> saveClientId(String clientId) async {
    final trimmed = clientId.trim();
    if (trimmed.isEmpty) {
      throw const DriveException(
        'Paste your Google OAuth Web Client ID first.',
        kind: DriveErrorKind.configuration,
      );
    }
    await ref.read(drivePrefsProvider).writeClientId(trimmed);
    final current = _current;
    if (current != null) {
      state = AsyncData(current.copyWith(clientId: trimmed));
    }
  }

  /// Interactive Google sign-in. Stored locally only after success.
  Future<DriveAccount> connect() async {
    final current = _current;
    if (current == null) throw _notReady();
    final clientId = current.clientId?.trim();
    if (clientId == null || clientId.isEmpty) {
      throw const DriveException.notConfigured();
    }
    final account = await ref.read(driveClientProvider).connect(clientId);
    await _ignore(() => ref.read(drivePrefsProvider).writeAccount(account));
    final latest = _current ?? current;
    final sameAccount =
        latest.account != null && latest.account!.email == account.email;
    state = AsyncData(
      latest.copyWith(
        account: account,
        needsReconnect: false,
        clearRemoteFile: true,
        clearLastBackup: !sameAccount,
        clearLastBackupTitleCount: !sameAccount,
      ),
    );
    return account;
  }

  /// Fetches metadata for the backup currently in Drive. Silent unless
  /// [interactive] is true.
  Future<DriveBackupFile?> refreshRemoteInfo({bool interactive = false}) async {
    final current = _current;
    if (current == null || !current.connected) return null;
    final clientId = current.clientId?.trim();
    if (clientId == null || clientId.isEmpty) {
      throw const DriveException.notConfigured();
    }
    try {
      final file = await ref
          .read(driveClientProvider)
          .latestBackup(clientId, interactive: interactive);
      final latest = _current ?? current;
      state = AsyncData(
        latest.copyWith(
          remoteFile: file,
          clearRemoteFile: file == null,
          needsReconnect: false,
        ),
      );
      return file;
    } on DriveException catch (e) {
      if (e.isAuthRequired) _markNeedsReconnect();
      rethrow;
    }
  }

  /// Uploads the whole current library/settings snapshot to Drive.
  Future<DriveBackupFile> backupNow({bool interactive = true}) async {
    final current = _current;
    if (current == null) throw _notReady();
    final clientId = current.clientId?.trim();
    if (clientId == null || clientId.isEmpty) {
      throw const DriveException.notConfigured();
    }
    if (!current.connected) {
      throw const DriveException.authRequired(
        'Connect Google Drive before backing up.',
      );
    }
    final service = ref.read(backupServiceProvider);
    final data = await service.exportData();
    final json = service.encodeData(data);
    try {
      final file = await ref
          .read(driveClientProvider)
          .uploadBackup(clientId, json, interactive: interactive);
      final prefs = ref.read(drivePrefsProvider);
      await _ignore(() => prefs.writeLastBackupAt(file.modifiedTime));
      await _ignore(() => prefs.writeLastBackupTitleCount(data.entries.length));
      final latest = _current ?? current;
      state = AsyncData(
        latest.copyWith(
          lastBackupAt: file.modifiedTime,
          lastBackupTitleCount: data.entries.length,
          remoteFile: file,
          needsReconnect: false,
        ),
      );
      return file;
    } on DriveException catch (e) {
      if (e.isAuthRequired) _markNeedsReconnect();
      rethrow;
    }
  }

  /// Downloads and validates the backup in Drive so the screen can show the
  /// usual merge/replace preview before changing anything locally.
  Future<DriveRestoreResult> restoreFromDrive() async {
    final current = _current;
    if (current == null) throw _notReady();
    final clientId = current.clientId?.trim();
    if (clientId == null || clientId.isEmpty) {
      throw const DriveException.notConfigured();
    }
    if (!current.connected) {
      throw const DriveException.authRequired(
        'Connect Google Drive before restoring.',
      );
    }
    final client = ref.read(driveClientProvider);
    try {
      final file = await client.latestBackup(clientId, interactive: true);
      if (file == null) throw const DriveException.notFound();
      final raw = await client.downloadBackup(
        clientId,
        file.id,
        interactive: true,
      );
      final BackupData data;
      try {
        data = ref.read(backupServiceProvider).parseJson(raw);
      } on FormatException catch (e) {
        throw DriveException(e.message);
      }
      final latest = _current ?? current;
      state = AsyncData(
        latest.copyWith(remoteFile: file, needsReconnect: false),
      );
      return DriveRestoreResult(data: data, file: file);
    } on DriveException catch (e) {
      if (e.isAuthRequired) _markNeedsReconnect();
      rethrow;
    }
  }

  /// Called after a Drive backup preview is imported locally, arming
  /// auto-backup from this restored baseline.
  Future<void> markRestored({
    required DriveBackupFile file,
    required int titleCount,
  }) async {
    final current = _current;
    if (current == null) return;
    final prefs = ref.read(drivePrefsProvider);
    await _ignore(() => prefs.writeLastBackupAt(file.modifiedTime));
    await _ignore(() => prefs.writeLastBackupTitleCount(titleCount));
    state = AsyncData(
      current.copyWith(
        lastBackupAt: file.modifiedTime,
        lastBackupTitleCount: titleCount,
        remoteFile: file,
      ),
    );
  }

  Future<void> setAutoBackup(bool value) async {
    final current = _current;
    await _ignore(() => ref.read(drivePrefsProvider).writeAutoBackup(value));
    if (current != null) {
      state = AsyncData(current.copyWith(autoBackup: value));
    }
  }

  Future<void> disconnect() async {
    final current = _current;
    if (current == null) return;
    final clientId = current.clientId?.trim();
    try {
      if (clientId != null && clientId.isNotEmpty) {
        await ref.read(driveClientProvider).disconnect(clientId);
      }
    } catch (_) {
      // Still clear the local connection below.
    }
    final prefs = ref.read(drivePrefsProvider);
    await _ignore(() => prefs.writeAccount(null));
    await _ignore(() => prefs.writeLastBackupAt(null));
    await _ignore(() => prefs.writeLastBackupTitleCount(null));
    final latest = _current ?? current;
    state = AsyncData(
      latest.copyWith(
        clearAccount: true,
        clearLastBackup: true,
        clearLastBackupTitleCount: true,
        clearRemoteFile: true,
        needsReconnect: false,
      ),
    );
  }

  void _markNeedsReconnect() {
    final current = _current;
    if (current == null || current.needsReconnect) return;
    state = AsyncData(current.copyWith(needsReconnect: true));
  }
}

/// Watches library/preference changes while the signed-in shell is mounted and
/// quietly backs up to Drive after a short debounce. Never runs before the
/// first explicit backup/restore of the connected Drive, and never uploads an
/// empty library, so a new phone cannot wipe an existing Drive backup.
final driveAutoBackupProvider = Provider<void>((ref) {
  Timer? timer;
  var running = false;
  var pending = false;
  int? lastSignature;

  int? computeSignature() {
    final entries = ref.read(allEntriesProvider).value;
    final settings = ref.read(appSettingsProvider).value;
    final presets = ref.read(filterPresetsProvider).value;
    if (entries == null || settings == null || presets == null) return null;
    return Object.hash(
      Object.hashAll(
        entries.map(
          (e) => Object.hash(
            e.key,
            e.updatedAt,
            e.status,
            e.rating,
            e.loved,
            e.notes,
            e.watchYear,
            e.watchedSeasons?.join(','),
            e.watchSoonRank,
            e.progressSeason,
            e.progressEpisode,
          ),
        ),
      ),
      Object.hashAll(presets.map((p) => Object.hash(p.name, p.createdAt))),
      Object.hash(
        settings.profile.birthYear,
        settings.profile.countryCode,
        settings.profile.languageCodes.join(','),
        settings.profile.favoriteGenreIds.join(','),
        settings.onboarding.completed,
        settings.onboarding.eraIndex,
        settings.weights.answers,
        settings.themeModeKey,
        settings.gridDensity,
        settings.listView,
      ),
    );
  }

  Future<void> run() async {
    if (running) {
      pending = true;
      return;
    }
    running = true;
    try {
      do {
        pending = false;
        final drive = ref.read(driveBackupProvider).value;
        final entries = ref.read(allEntriesProvider).value;
        if (drive == null || !drive.autoBackupReady) break;
        if (entries == null || entries.isEmpty) break;
        try {
          await ref
              .read(driveBackupProvider.notifier)
              .backupNow(interactive: false);
        } on DriveException {
          break;
        } catch (_) {
          break;
        }
      } while (pending);
    } finally {
      running = false;
    }
  }

  void schedule() {
    timer?.cancel();
    timer = Timer(const Duration(seconds: 5), () {
      unawaited(run());
    });
  }

  void onChange() {
    final signature = computeSignature();
    if (signature == null) return;
    if (lastSignature == null) {
      lastSignature = signature;
      return;
    }
    if (signature == lastSignature) return;
    lastSignature = signature;
    schedule();
  }

  // Keep the connection state loaded and alive for background backups.
  ref.listen(driveBackupProvider, (_, _) {});
  ref.listen(allEntriesProvider, (_, _) => onChange());
  ref.listen(appSettingsProvider, (_, _) => onChange());
  ref.listen(filterPresetsProvider, (_, _) => onChange());
  ref.onDispose(() => timer?.cancel());
});
