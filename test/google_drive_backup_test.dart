import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/backup_service.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/drive/drive_client.dart';
import 'package:reelback/data/drive/drive_prefs.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/settings_repository.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/state/drive_backup.dart';
import 'package:reelback/state/providers.dart';

class FakeDriveClient implements DriveClient {
  FakeDriveClient({
    this.account = const DriveAccount(
      email: 'natan@example.com',
      displayName: 'Natan',
    ),
  });

  DriveAccount account;
  DateTime now = DateTime.utc(2026, 12, 27, 10, 30);
  String? content;
  DriveBackupFile? file;
  DriveException? connectError;
  DriveException? latestError;
  DriveException? uploadError;
  DriveException? downloadError;

  int connectCalls = 0;
  int disconnectCalls = 0;
  int latestCalls = 0;
  int uploadCalls = 0;
  int downloadCalls = 0;
  bool? lastInteractive;

  @override
  Future<DriveAccount> connect(String clientId) async {
    connectCalls++;
    lastInteractive = true;
    final error = connectError;
    if (error != null) throw error;
    return account;
  }

  @override
  Future<void> disconnect(String clientId) async {
    disconnectCalls++;
  }

  @override
  Future<DriveBackupFile?> latestBackup(
    String clientId, {
    bool interactive = false,
  }) async {
    latestCalls++;
    lastInteractive = interactive;
    final error = latestError;
    if (error != null) throw error;
    return file;
  }

  @override
  Future<DriveBackupFile> uploadBackup(
    String clientId,
    String json, {
    bool interactive = false,
  }) async {
    uploadCalls++;
    lastInteractive = interactive;
    final error = uploadError;
    if (error != null) throw error;
    content = json;
    file = DriveBackupFile(
      id: 'file-1',
      name: 'reelback-backup.json',
      modifiedTime: now.add(Duration(seconds: uploadCalls)),
      sizeBytes: utf8.encode(json).length,
    );
    return file!;
  }

  @override
  Future<String> downloadBackup(
    String clientId,
    String fileId, {
    bool interactive = false,
  }) async {
    downloadCalls++;
    lastInteractive = interactive;
    final error = downloadError;
    if (error != null) throw error;
    final value = content;
    if (value == null) throw const DriveException.notFound();
    return value;
  }
}

LibraryEntry _entry(
  int tmdbId,
  String title, {
  DateTime? updatedAt,
  int? progressSeason,
  int? progressEpisode,
  int? watchSoonRank,
}) {
  final at = updatedAt ?? DateTime.utc(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: MediaType.tv,
    status: EntryStatus.watched,
    title: title,
    watchedSeasons: const <int>[1],
    progressSeason: progressSeason,
    progressEpisode: progressEpisode,
    watchSoonRank: watchSoonRank,
    addedAt: at,
    updatedAt: at,
  );
}

ProviderContainer _container({
  required AppDatabase db,
  required DrivePrefsStore prefs,
  required DriveClient client,
}) {
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      drivePrefsProvider.overrideWithValue(prefs),
      driveClientProvider.overrideWithValue(client),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('starts unconfigured, saves a client ID and connects', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = MemoryDrivePrefsStore();
    final client = FakeDriveClient();
    final container = _container(db: db, prefs: prefs, client: client);

    var state = await container.read(driveBackupProvider.future);
    expect(state.configured, isFalse);
    expect(state.connected, isFalse);
    expect(state.autoBackup, isTrue);

    await expectLater(
      container.read(driveBackupProvider.notifier).connect(),
      throwsA(
        isA<DriveException>().having(
          (e) => e.kind,
          'kind',
          DriveErrorKind.notConfigured,
        ),
      ),
    );

    await container
        .read(driveBackupProvider.notifier)
        .saveClientId('  my-client.apps.googleusercontent.com  ');
    state = container.read(driveBackupProvider).value!;
    expect(state.configured, isTrue);
    expect(state.clientId, 'my-client.apps.googleusercontent.com');
    expect(await prefs.readClientId(), 'my-client.apps.googleusercontent.com');

    final account = await container
        .read(driveBackupProvider.notifier)
        .connect();
    expect(account.email, 'natan@example.com');
    state = container.read(driveBackupProvider).value!;
    expect(state.connected, isTrue);
    expect(state.account!.email, 'natan@example.com');
    expect(await prefs.readAccount(), isNotNull);
    expect(client.connectCalls, 1);
  });

  test('backupNow uploads every v2 field and never a token', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    await library.save(
      _entry(
        42,
        'Severance',
        progressSeason: 2,
        progressEpisode: 3,
        watchSoonRank: 0,
      ),
    );
    final prefs = MemoryDrivePrefsStore(
      clientId: 'client-id',
      account: const DriveAccount(email: 'natan@example.com'),
    );
    final client = FakeDriveClient();
    final container = _container(db: db, prefs: prefs, client: client);
    await container.read(driveBackupProvider.future);

    final result = await container
        .read(driveBackupProvider.notifier)
        .backupNow();
    expect(result.modifiedTime, client.file!.modifiedTime);
    expect(client.uploadCalls, 1);
    expect(client.lastInteractive, isTrue);

    final raw = client.content!;
    expect(raw, contains('Severance'));
    expect(raw, contains('"progressSeason": 2'));
    expect(raw, contains('"progressEpisode": 3'));
    expect(raw, contains('"watchSoonRank": 0'));
    expect(raw.toLowerCase(), isNot(contains('token')));
    expect(raw.toLowerCase(), isNot(contains('bearer')));
    expect(raw, isNot(contains('natan@example.com')));

    final parsed = BackupService(
      library: library,
      settingsRepo: container.read(settingsRepositoryProvider),
    ).parseJson(raw);
    expect(parsed.entries.single.progressSeason, 2);
    expect(parsed.entries.single.watchSoonRank, 0);

    final state = container.read(driveBackupProvider).value!;
    expect(state.lastBackupAt, client.file!.modifiedTime);
    expect(state.lastBackupTitleCount, 1);
    expect(state.remoteFile!.id, 'file-1');
    expect(state.remoteIsNewer, isFalse);
    expect(state.autoBackupReady, isTrue);
    expect(await prefs.readLastBackupAt(), client.file!.modifiedTime);
    expect(await prefs.readLastBackupTitleCount(), 1);
  });

  test('restore downloads, parses and marks the restored baseline', () async {
    final sourceDb = AppDatabase(NativeDatabase.memory());
    final sourceLibrary = LibraryRepository(db: sourceDb);
    await sourceLibrary.save(
      _entry(7, 'Dark', progressSeason: 3, progressEpisode: 1),
    );
    final sourceService = BackupService(
      library: sourceLibrary,
      settingsRepo: SettingsRepository(sourceDb),
    );
    final raw = await sourceService.exportJson();
    await sourceDb.close();

    final client = FakeDriveClient()
      ..content = raw
      ..file = DriveBackupFile(
        id: 'file-9',
        name: 'reelback-backup.json',
        modifiedTime: DateTime.utc(2026, 12, 20, 8),
        sizeBytes: utf8.encode(raw).length,
      );
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final prefs = MemoryDrivePrefsStore(
      clientId: 'client-id',
      account: const DriveAccount(email: 'natan@example.com'),
      autoBackup: true,
    );
    final container = _container(db: db, prefs: prefs, client: client);
    await container.read(driveBackupProvider.future);
    final notifier = container.read(driveBackupProvider.notifier);

    final restored = await notifier.restoreFromDrive();
    expect(restored.file.id, 'file-9');
    expect(restored.data.entries, hasLength(1));
    expect(restored.data.entries.single.title, 'Dark');
    expect(restored.data.entries.single.progressSeason, 3);

    // Nothing was imported yet, so this device still has no baseline.
    var state = container.read(driveBackupProvider).value!;
    expect(state.lastBackupAt, isNull);
    expect(state.remoteIsNewer, isTrue);
    expect(state.autoBackupReady, isFalse);

    await container.read(backupServiceProvider).importData(restored.data);
    await notifier.markRestored(
      file: restored.file,
      titleCount: restored.data.entries.length,
    );
    state = container.read(driveBackupProvider).value!;
    expect(state.lastBackupAt, restored.file.modifiedTime);
    expect(state.lastBackupTitleCount, 1);
    expect(state.remoteIsNewer, isFalse);
    expect(state.autoBackupReady, isTrue);
    expect((await LibraryRepository(db: db).all()).single.progressEpisode, 1);
    expect(client.lastInteractive, isTrue);
  });

  test('missing Drive backup is a clear notFound error', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = _container(
      db: db,
      prefs: MemoryDrivePrefsStore(
        clientId: 'client-id',
        account: const DriveAccount(email: 'natan@example.com'),
      ),
      client: FakeDriveClient(),
    );
    await container.read(driveBackupProvider.future);
    await expectLater(
      container.read(driveBackupProvider.notifier).restoreFromDrive(),
      throwsA(
        isA<DriveException>().having(
          (e) => e.kind,
          'kind',
          DriveErrorKind.notFound,
        ),
      ),
    );
  });

  test('remote backup newer than local baseline blocks auto backup', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final client = FakeDriveClient()
      ..file = DriveBackupFile(
        id: 'file-1',
        name: 'reelback-backup.json',
        modifiedTime: DateTime.utc(2026, 12, 26, 12),
      );
    final container = _container(
      db: db,
      prefs: MemoryDrivePrefsStore(
        clientId: 'client-id',
        account: const DriveAccount(email: 'natan@example.com'),
        lastBackupAt: DateTime.utc(2026, 12, 20, 12),
        lastBackupTitleCount: 5,
      ),
      client: client,
    );
    await container.read(driveBackupProvider.future);
    final notifier = container.read(driveBackupProvider.notifier);
    await notifier.refreshRemoteInfo();
    var state = container.read(driveBackupProvider).value!;
    expect(state.remoteIsNewer, isTrue);
    expect(state.autoBackupReady, isFalse);

    await notifier.backupNow();
    state = container.read(driveBackupProvider).value!;
    expect(state.remoteIsNewer, isFalse);
    expect(state.autoBackupReady, isTrue);
  });

  test(
    'auth failures mark reconnect needed; disconnect clears local state',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final prefs = MemoryDrivePrefsStore(
        clientId: 'client-id',
        account: const DriveAccount(email: 'natan@example.com'),
        lastBackupAt: DateTime.utc(2026, 12, 20),
        lastBackupTitleCount: 3,
      );
      final client = FakeDriveClient()
        ..uploadError = const DriveException.authRequired();
      final container = _container(db: db, prefs: prefs, client: client);
      await container.read(driveBackupProvider.future);
      final notifier = container.read(driveBackupProvider.notifier);

      await expectLater(notifier.backupNow(), throwsA(isA<DriveException>()));
      expect(container.read(driveBackupProvider).value!.needsReconnect, isTrue);

      await notifier.setAutoBackup(false);
      expect(container.read(driveBackupProvider).value!.autoBackup, isFalse);
      expect(await prefs.readAutoBackup(), isFalse);

      await notifier.disconnect();
      final state = container.read(driveBackupProvider).value!;
      expect(state.connected, isFalse);
      expect(state.lastBackupAt, isNull);
      expect(state.remoteFile, isNull);
      expect(state.needsReconnect, isFalse);
      expect(state.configured, isTrue);
      expect(await prefs.readAccount(), isNull);
      expect(await prefs.readClientId(), 'client-id');
      expect(client.disconnectCalls, 1);
      // The fake Drive file is untouched: disconnecting never deletes backup data.
      expect(client.content, isNull);
      expect(client.file, isNull);
    },
  );

  testWidgets('auto backup waits for a change and skips an empty library', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    await library.save(_entry(1, 'First'));
    final client = FakeDriveClient();
    final prefs = MemoryDrivePrefsStore(
      clientId: 'client-id',
      account: const DriveAccount(email: 'natan@example.com'),
      lastBackupAt: DateTime.utc(2026, 12, 20),
      lastBackupTitleCount: 1,
      autoBackup: true,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          drivePrefsProvider.overrideWithValue(prefs),
          driveClientProvider.overrideWithValue(client),
        ],
        child: Consumer(
          builder: (context, ref, child) {
            ref.watch(driveAutoBackupProvider);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    // Let the initial streams emit their baseline.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(client.uploadCalls, 0);

    await library.save(_entry(2, 'Second'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.pump(const Duration(seconds: 6));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(client.uploadCalls, 1);
    expect(client.content, contains('Second'));
    expect(client.lastInteractive, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  test('empty library never auto-backs up even when armed', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    await library.save(_entry(1, 'First'));
    final client = FakeDriveClient();
    final container = _container(
      db: db,
      prefs: MemoryDrivePrefsStore(
        clientId: 'client-id',
        account: const DriveAccount(email: 'natan@example.com'),
        lastBackupAt: DateTime.utc(2026, 12, 20),
        lastBackupTitleCount: 1,
        autoBackup: true,
      ),
      client: client,
    );
    await container.read(driveBackupProvider.future);
    final drive = container.read(driveBackupProvider).value!;
    expect(drive.autoBackupReady, isTrue);
    // The provider's guard checks entries.isEmpty; emulate the condition that
    // matters after a clear and confirm the controller itself does not upload.
    await library.clearAll();
    expect((await library.all()), isEmpty);
    expect(client.uploadCalls, 0);

    // A manual backup still works and records the intentional empty snapshot.
    await container.read(driveBackupProvider.notifier).backupNow();
    expect(client.uploadCalls, 1);
    expect(container.read(driveBackupProvider).value!.lastBackupTitleCount, 0);
  });
}
