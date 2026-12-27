import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/features/me/backup_screen.dart';
import 'package:reelback/state/providers.dart';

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

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Future<void> _cleanup(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

void main() {
  testWidgets('shows automatic Android backup and local JSON options', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await LibraryRepository(db: db).save(_entry(1, 'The Matrix'));

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.dark(), home: const BackupScreen()),
      ),
    );
    await _settle(tester);

    expect(find.byKey(const Key('backup-auto-card')), findsOneWidget);
    expect(find.text('Automatic Google backup'), findsOneWidget);
    expect(
      find.textContaining('usually once a day while your phone is idle'),
      findsOneWidget,
    );
    expect(find.textContaining('Settings → Google → Backup'), findsWidgets);
    expect(
      find.textContaining('restores it automatically when you reinstall'),
      findsWidgets,
    );
    // The GCP-dependent direct Drive flow was removed.
    expect(find.textContaining('Google Cloud'), findsNothing);
    expect(find.textContaining('Connect Google Drive'), findsNothing);
    expect(find.byKey(const Key('backup-export-card')), findsOneWidget);
    expect(find.byKey(const Key('backup-import-card')), findsOneWidget);
    expect(find.textContaining('1 title'), findsWidgets);

    await _cleanup(tester);
  });
}
