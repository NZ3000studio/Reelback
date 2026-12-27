import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/backup_service.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/drive/drive_client.dart';
import 'package:reelback/data/drive/drive_prefs.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/features/me/backup_screen.dart';
import 'package:reelback/state/drive_backup.dart';
import 'package:reelback/state/providers.dart';

class _FakeDriveClient implements DriveClient {
  DateTime now = DateTime.utc(2026, 12, 27, 10, 30);
  String? content;
  DriveBackupFile? file;
  int connectCalls = 0;
  int uploadCalls = 0;
  int downloadCalls = 0;
  int latestCalls = 0;

  @override
  Future<DriveAccount> connect(String clientId) async {
    connectCalls++;
    return const DriveAccount(email: 'natan@example.com', displayName: 'Natan');
  }

  @override
  Future<void> disconnect(String clientId) async {}

  @override
  Future<DriveBackupFile?> latestBackup(
    String clientId, {
    bool interactive = false,
  }) async {
    latestCalls++;
    return file;
  }

  @override
  Future<DriveBackupFile> uploadBackup(
    String clientId,
    String json, {
    bool interactive = false,
  }) async {
    uploadCalls++;
    content = json;
    file = DriveBackupFile(
      id: 'file-1',
      name: 'reelback-backup.json',
      modifiedTime: now.add(Duration(minutes: uploadCalls)),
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
    final value = content;
    if (value == null) throw const DriveException.notFound();
    return value;
  }
}

LibraryEntry _entry(int tmdbId, String title) {
  final at = DateTime.utc(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: MediaType.movie,
    status: EntryStatus.watched,
    title: title,
    addedAt: at,
    updatedAt: at,
  );
}

String _backupJson(List<LibraryEntry> entries, {DateTime? exportedAt}) {
  return const JsonEncoder.withIndent('  ').convert(
    BackupData(
      exportedAt: exportedAt ?? DateTime.utc(2026, 12, 20, 10),
      entries: entries,
      settings: AppSettings(),
      presets: <FilterPreset>[],
    ).toJson(),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 14; i++) {
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required AppDatabase db,
  required DrivePrefsStore prefs,
  required _FakeDriveClient client,
}) async {
  tester.view.physicalSize = const Size(800, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        drivePrefsProvider.overrideWithValue(prefs),
        driveClientProvider.overrideWithValue(client),
      ],
      child: MaterialApp(theme: AppTheme.dark(), home: const BackupScreen()),
    ),
  );
  await _settle(tester);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tap(finder);
  await _settle(tester);
}

Future<void> _cleanup(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

void main() {
  testWidgets('sets up, connects and backs up from the Backup screen', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await LibraryRepository(db: db).save(_entry(1, 'The Matrix'));
    final prefs = MemoryDrivePrefsStore();
    final client = _FakeDriveClient();

    await _pumpScreen(tester, db: db, prefs: prefs, client: client);
    expect(find.byKey(const Key('drive-setup')), findsOneWidget);
    expect(find.byKey(const Key('drive-connect')), findsNothing);

    await tester.enterText(
      find.byKey(const Key('drive-client-id')),
      'my-client.apps.googleusercontent.com',
    );
    await _tapVisible(tester, find.byKey(const Key('drive-client-id-save')));
    expect(await prefs.readClientId(), 'my-client.apps.googleusercontent.com');
    expect(find.byKey(const Key('drive-connect')), findsOneWidget);

    await _tapVisible(tester, find.byKey(const Key('drive-connect')));
    expect(client.connectCalls, 1);
    expect(find.byKey(const Key('drive-account-email')), findsOneWidget);
    expect(find.text('natan@example.com'), findsOneWidget);
    expect(
      find.textContaining('No backup in Google Drive yet'),
      findsOneWidget,
    );

    await _tapVisible(tester, find.byKey(const Key('drive-backup')));
    expect(client.uploadCalls, 1);
    expect(client.content, contains('The Matrix'));
    expect(client.content, isNot(contains('token')));
    expect(find.textContaining('Last backed up'), findsOneWidget);
    expect(await prefs.readLastBackupTitleCount(), 1);

    await _cleanup(tester);
  });

  testWidgets('restores a Drive backup through the merge preview', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final raw = _backupJson(<LibraryEntry>[_entry(7, 'Dark')]);
    final client = _FakeDriveClient()
      ..content = raw
      ..file = DriveBackupFile(
        id: 'file-7',
        name: 'reelback-backup.json',
        modifiedTime: DateTime.utc(2026, 12, 20, 10),
        sizeBytes: utf8.encode(raw).length,
      );
    final prefs = MemoryDrivePrefsStore(
      clientId: 'client-id',
      account: const DriveAccount(email: 'natan@example.com'),
    );

    await _pumpScreen(tester, db: db, prefs: prefs, client: client);
    expect(
      find.textContaining('Google Drive has a backup from'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('drive-restore')), findsOneWidget);
    expect(client.latestCalls, greaterThanOrEqualTo(1));

    await _tapVisible(tester, find.byKey(const Key('drive-restore')));
    expect(client.downloadCalls, 1);
    expect(find.byKey(const Key('backup-preview')), findsOneWidget);
    expect(find.text('reelback-backup.json · Google Drive'), findsOneWidget);

    await _tapVisible(tester, find.byKey(const Key('backup-import-confirm')));
    final entries = await LibraryRepository(db: db).all();
    expect(entries.single.title, 'Dark');
    expect(await prefs.readLastBackupAt(), client.file!.modifiedTime);
    expect(await prefs.readLastBackupTitleCount(), 1);
    expect(find.textContaining('Last backed up'), findsOneWidget);

    await _cleanup(tester);
  });

  testWidgets('confirms before replacing a newer Drive backup', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await LibraryRepository(db: db).save(_entry(1, 'The Matrix'));
    final client = _FakeDriveClient()
      ..content = _backupJson(<LibraryEntry>[_entry(7, 'Dark')])
      ..file = DriveBackupFile(
        id: 'file-7',
        name: 'reelback-backup.json',
        modifiedTime: DateTime.utc(2026, 12, 20, 10),
      );
    final prefs = MemoryDrivePrefsStore(
      clientId: 'client-id',
      account: const DriveAccount(email: 'natan@example.com'),
    );

    await _pumpScreen(tester, db: db, prefs: prefs, client: client);
    await _tapVisible(tester, find.byKey(const Key('drive-backup')));
    expect(find.text('Replace the Drive backup?'), findsOneWidget);
    expect(client.uploadCalls, 0);

    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(client.uploadCalls, 0);

    await _tapVisible(tester, find.byKey(const Key('drive-backup')));
    await tester.tap(find.text('Replace backup'));
    await _settle(tester);
    expect(client.uploadCalls, 1);
    expect(client.content, contains('The Matrix'));

    await _cleanup(tester);
  });
}
