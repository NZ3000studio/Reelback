import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/backup_service.dart';
import 'package:reelback/data/custom_list_repository.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/settings_repository.dart';
import 'package:reelback/data/tmdb/tmdb_models.dart';
import 'package:reelback/data/tmdb/tmdb_repository.dart';
import 'package:reelback/domain/custom_lists.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/features/lists/list_detail_screen.dart';
import 'package:reelback/features/lists/lists_screen.dart';
import 'package:reelback/features/title/title_page.dart';
import 'package:reelback/state/providers.dart';

LibraryEntry _entry({
  required int tmdbId,
  required String title,
  MediaType mediaType = MediaType.movie,
  EntryStatus status = EntryStatus.watched,
  int? releaseYear = 2000,
  String? posterPath,
  List<SeasonInfo> seasons = const <SeasonInfo>[],
  List<int>? watchedSeasons,
  Map<int, List<int>>? watchedEpisodes,
}) {
  final at = DateTime.utc(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: mediaType,
    status: status,
    title: title,
    releaseYear: releaseYear,
    posterPath: posterPath,
    seasons: seasons,
    watchedSeasons: watchedSeasons,
    watchedEpisodes: watchedEpisodes,
    addedAt: at,
    updatedAt: at,
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Future<void> _cleanup(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

class _FakeMovieTmdb implements TmdbRepository {
  @override
  Future<TmdbDetails> details(
    MediaType type,
    int id, {
    bool forceRefresh = false,
  }) async {
    return TmdbDetails(
      summary: TmdbTitle(
        id: id,
        mediaType: MediaType.movie,
        title: 'Spooky Movie',
        posterPath: '/spooky.jpg',
        releaseDate: '1999-10-31',
      ),
      runtime: 100,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('custom list domain', () {
    test('computes movie and partial TV episode progress', () {
      final movieWatched = _entry(tmdbId: 1, title: 'Watched Movie');
      final movieWant = _entry(
        tmdbId: 2,
        title: 'Wanted Movie',
        status: EntryStatus.want,
      );
      final show = _entry(
        tmdbId: 3,
        title: 'Half Show',
        mediaType: MediaType.tv,
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, episodeCount: 2),
          SeasonInfo(number: 2, episodeCount: 2),
        ],
        watchedSeasons: const <int>[1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1],
        },
      );
      expect(customListItemProgress(null), 0);
      expect(customListItemProgress(movieWatched), 1);
      expect(customListItemProgress(movieWant), 0);
      expect(customListItemProgress(show), closeTo(0.75, 1e-9));

      final list = CustomList(
        id: 1,
        name: 'Halloween',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );
      final summary = buildCustomListSummaries(
        lists: <CustomList>[list],
        items: <CustomListItem>[
          CustomListItem(
            listId: 1,
            tmdbId: 1,
            mediaType: MediaType.movie,
            title: 'Watched Movie',
            position: 1,
            addedAt: DateTime(2026, 1, 1),
          ),
          CustomListItem(
            listId: 1,
            tmdbId: 2,
            mediaType: MediaType.movie,
            title: 'Wanted Movie',
            position: 2,
            addedAt: DateTime(2026, 1, 1),
          ),
          CustomListItem(
            listId: 1,
            tmdbId: 3,
            mediaType: MediaType.tv,
            title: 'Half Show',
            position: 0,
            addedAt: DateTime(2026, 1, 1),
          ),
        ],
        entries: <LibraryEntry>[movieWatched, movieWant, show],
      ).single;

      // Items are ordered by position, not insertion order.
      expect(summary.items.map((item) => item.tmdbId), <int>[3, 1, 2]);
      expect(summary.total, 3);
      expect(summary.completedCount, 1);
      expect(summary.startedCount, 2);
      expect(summary.progress, closeTo((0.75 + 1 + 0) / 3, 1e-9));
      expect(summary.percent, 58);
      expect(summary.progressLabel, '1 of 3 watched · 58%');
      expect(summary.items.first.statusLabel, '3 of 4 episodes');

      final allWatched = buildCustomListSummaries(
        lists: <CustomList>[list],
        items: <CustomListItem>[
          CustomListItem(
            listId: 1,
            tmdbId: 1,
            mediaType: MediaType.movie,
            title: 'Watched Movie',
            position: 0,
            addedAt: DateTime(2026, 1, 1),
          ),
        ],
        entries: <LibraryEntry>[movieWatched],
      ).single;
      expect(allWatched.progressLabel, 'All 1 watched');
      expect(allWatched.progress, 1);
    });

    test('backup JSON parsing tolerates missing lists and bad items', () {
      final parsed = CustomListWithItems.fromBackupJson(<String, dynamic>{
        'name': 'Top 100',
        'createdAt': '2026-02-01T00:00:00.000Z',
        'items': <dynamic>[
          <String, dynamic>{'tmdbId': 'bad', 'title': 'Broken'},
          <String, dynamic>{
            'tmdbId': 603,
            'mediaType': 'movie',
            'title': 'The Matrix',
            'posterPath': '/matrix.jpg',
            'releaseYear': 1999,
            'position': 5,
            'addedAt': '2026-02-01T00:00:00.000Z',
          },
          <String, dynamic>{
            'tmdbId': 603,
            'mediaType': 'movie',
            'title': 'Duplicate',
            'position': 9,
          },
        ],
      }, fallbackTime: DateTime(2026, 1, 1))!;
      expect(parsed.list.name, 'Top 100');
      expect(parsed.items, hasLength(1));
      expect(parsed.items.single.tmdbId, 603);
      expect(parsed.items.single.position, 0);
      expect(
        CustomListWithItems.fromBackupJson(<String, dynamic>{
          'name': '   ',
        }, fallbackTime: DateTime(2026, 1, 1)),
        isNull,
      );
    });
  });

  test(
    'repository creates, renames, reorders, removes and deletes lists',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = CustomListRepository(
        db: db,
        clock: () => DateTime.utc(2026, 3, 1),
      );

      final list = await repo.createList(' Halloween ');
      expect(list.id, isNotNull);
      expect(list.name, 'Halloween');
      await repo.renameList(list.id!, 'Spooky Season');
      expect((await repo.byId(list.id!))!.name, 'Spooky Season');

      expect(
        await repo.addItem(
          list.id!,
          tmdbId: 1,
          mediaType: MediaType.movie,
          title: 'One',
        ),
        isTrue,
      );
      expect(
        await repo.addItem(
          list.id!,
          tmdbId: 1,
          mediaType: MediaType.movie,
          title: 'One again',
        ),
        isFalse,
        reason: 'same title cannot be added twice to one list',
      );
      await repo.addItem(
        list.id!,
        tmdbId: 2,
        mediaType: MediaType.movie,
        title: 'Two',
      );
      await repo.addItem(
        list.id!,
        tmdbId: 3,
        mediaType: MediaType.tv,
        title: 'Three',
        posterPath: '/three.jpg',
        releaseYear: 2020,
      );

      var items = await repo.items(list.id!);
      expect(items.map((i) => i.tmdbId), <int>[1, 2, 3]);
      expect(items.last.posterPath, '/three.jpg');
      expect(items.last.releaseYear, 2020);

      await repo.reorderItems(list.id!, <({int tmdbId, MediaType mediaType})>[
        (tmdbId: 3, mediaType: MediaType.tv),
        (tmdbId: 1, mediaType: MediaType.movie),
        (tmdbId: 2, mediaType: MediaType.movie),
      ]);
      items = await repo.items(list.id!);
      expect(items.map((i) => i.tmdbId), <int>[3, 1, 2]);
      expect(items.map((i) => i.position), <int>[0, 1, 2]);

      await repo.removeItem(list.id!, 2, MediaType.movie);
      items = await repo.items(list.id!);
      expect(items.map((i) => i.tmdbId), <int>[3, 1]);

      await repo.deleteList(list.id!);
      expect(await repo.lists(), isEmpty);
      expect(await repo.watchItems().first, isEmpty);
    },
  );

  test('clearing the library also removes custom lists', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    final repo = CustomListRepository(db: db);
    await library.save(_entry(tmdbId: 1, title: 'One'));
    final list = await repo.createList('Saved');
    await repo.addItem(
      list.id!,
      tmdbId: 1,
      mediaType: MediaType.movie,
      title: 'One',
    );
    await library.clearAll();
    expect(await repo.lists(), isEmpty);
    expect(await repo.watchItems().first, isEmpty);
  });

  test(
    'replaces and imports lists with order and metadata preserved',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = CustomListRepository(db: db);
      final createdAt = DateTime.utc(2026, 4, 1);
      final source = CustomListWithItems(
        list: CustomList(
          name: 'Top 2',
          createdAt: createdAt,
          updatedAt: createdAt,
        ),
        items: <CustomListItem>[
          CustomListItem(
            listId: 0,
            tmdbId: 9,
            mediaType: MediaType.movie,
            title: 'Second',
            posterPath: '/two.jpg',
            releaseYear: 2002,
            position: 0,
            addedAt: createdAt,
          ),
          CustomListItem(
            listId: 0,
            tmdbId: 8,
            mediaType: MediaType.tv,
            title: 'First',
            position: 1,
            addedAt: createdAt,
          ),
        ],
      );
      final oldList = await repo.createList('Old');
      await repo.addItem(
        oldList.id!,
        tmdbId: 1,
        mediaType: MediaType.movie,
        title: 'Ignored',
      );
      await repo.replaceAll(<CustomListWithItems>[source]);
      final loaded = (await repo.allWithItems()).single;
      expect(loaded.list.name, 'Top 2');
      expect(loaded.list.createdAt.toUtc(), createdAt);
      expect(loaded.items.map((i) => i.tmdbId), <int>[9, 8]);
      expect(loaded.items.first.posterPath, '/two.jpg');

      final imported = await repo.importList(source);
      expect(imported.id, isNotNull);
      expect((await repo.allWithItems()), hasLength(2));
    },
  );

  test('settings include custom list tables when upgrading from v4', () async {
    final dir = await Directory.systemTemp.createTemp('reelback_v4_');
    addTearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });
    final dbFile = File(p.join(dir.path, 'reelback.sqlite'));
    final db = AppDatabase(
      NativeDatabase(
        dbFile,
        setup: (db) {
          final version = db.select('PRAGMA user_version').single.values.single;
          if (version != 0) return;
          db.execute('''
CREATE TABLE entries (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  tmdb_id INTEGER NOT NULL,
  media_type TEXT NOT NULL,
  status TEXT NOT NULL,
  title TEXT NOT NULL,
  original_title TEXT NULL,
  poster_path TEXT NULL,
  backdrop_path TEXT NULL,
  release_year INTEGER NULL,
  overview TEXT NULL,
  genres TEXT NOT NULL DEFAULT '[]',
  genre_ids TEXT NOT NULL DEFAULT '[]',
  original_language TEXT NULL,
  runtime INTEGER NULL,
  seasons TEXT NOT NULL DEFAULT '[]',
  collection_id INTEGER NULL,
  collection_name TEXT NULL,
  collection_poster_path TEXT NULL,
  director TEXT NULL,
  cast TEXT NOT NULL DEFAULT '[]',
  providers TEXT NOT NULL DEFAULT '[]',
  provider_ids TEXT NOT NULL DEFAULT ',',
  enriched INTEGER NOT NULL DEFAULT 0,
  rating REAL NULL,
  loved INTEGER NOT NULL DEFAULT 0,
  notes TEXT NULL,
  watch_year INTEGER NULL,
  watch_age INTEGER NULL,
  rewatch_count INTEGER NOT NULL DEFAULT 0,
  watched_seasons TEXT NULL,
  watched_episodes TEXT NULL,
  release_date TEXT NULL,
  next_episode TEXT NULL,
  last_episode TEXT NULL,
  show_status TEXT NULL,
  watch_soon_rank INTEGER NULL,
  progress_season INTEGER NULL,
  progress_episode INTEGER NULL,
  metadata_refreshed_at TEXT NULL,
  source TEXT NOT NULL DEFAULT 'manual',
  added_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE(tmdb_id, media_type)
)''');
          db.execute('''
CREATE TABLE settings (
  key TEXT NOT NULL PRIMARY KEY,
  value TEXT NOT NULL
)''');
          db.execute('''
CREATE TABLE saved_filters (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  filter_json TEXT NOT NULL,
  created_at TEXT NOT NULL
)''');
          db.execute(
            "INSERT INTO entries (tmdb_id, media_type, status, title, added_at, updated_at) "
            "VALUES (603, 'movie', 'watched', 'The Matrix', "
            "'2026-01-01T00:00:00.000Z', '2026-01-02T00:00:00.000Z')",
          );
          db.execute('PRAGMA user_version = 4');
        },
      ),
    );
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    final repo = CustomListRepository(db: db);
    expect((await library.byKey(603, MediaType.movie))!.title, 'The Matrix');
    final list = await repo.createList('After upgrade');
    await repo.addItem(
      list.id!,
      tmdbId: 603,
      mediaType: MediaType.movie,
      title: 'The Matrix',
    );
    expect((await repo.items(list.id!)).single.tmdbId, 603);
    expect(db.schemaVersion, 5);
  });

  group('custom lists in backups', () {
    late AppDatabase db;
    late LibraryRepository library;
    late CustomListRepository lists;
    late BackupService service;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      library = LibraryRepository(db: db);
      lists = CustomListRepository(db: db);
      service = BackupService(
        library: library,
        settingsRepo: SettingsRepository(db),
        customLists: lists,
        clock: () => DateTime.utc(2026, 12, 23, 10, 30),
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('export and replace import preserve lists and their order', () async {
      await library.save(_entry(tmdbId: 1, title: 'One'));
      await library.save(_entry(tmdbId: 2, title: 'Two'));
      final list = await lists.createList('Halloween');
      await lists.addItem(
        list.id!,
        tmdbId: 2,
        mediaType: MediaType.movie,
        title: 'Two',
        posterPath: '/two.jpg',
        releaseYear: 2002,
      );
      await lists.addItem(
        list.id!,
        tmdbId: 1,
        mediaType: MediaType.movie,
        title: 'One',
      );

      final exported = await service.exportData();
      expect(exported.lists, hasLength(1));
      expect(exported.lists.single.list.name, 'Halloween');
      expect(exported.lists.single.items.map((i) => i.tmdbId), <int>[2, 1]);
      final raw = service.encodeData(exported);
      expect(raw, contains('"lists"'));
      expect(raw, contains('Halloween'));

      await library.clearAll();
      expect(await lists.lists(), isEmpty);
      expect(await library.all(), isEmpty);

      final result = await service.importJson(
        raw,
        mode: BackupImportMode.replace,
      );
      expect(result.listsReplaced, 1);
      final restored = (await lists.allWithItems()).single;
      expect(restored.list.name, 'Halloween');
      expect(restored.items.map((i) => i.tmdbId), <int>[2, 1]);
      expect(restored.items.first.posterPath, '/two.jpg');
      expect(restored.items.first.releaseYear, 2002);
    });

    test(
      'merge adds new lists and appends missing items to existing ones',
      () async {
        final local = await lists.createList('Halloween');
        await lists.addItem(
          local.id!,
          tmdbId: 1,
          mediaType: MediaType.movie,
          title: 'One',
        );
        final now = DateTime.utc(2026, 2, 1);
        final backup = BackupData(
          exportedAt: now,
          entries: const <LibraryEntry>[],
          settings: const AppSettings(),
          presets: const <FilterPreset>[],
          lists: <CustomListWithItems>[
            CustomListWithItems(
              list: CustomList(
                name: 'Halloween',
                createdAt: now,
                updatedAt: now,
              ),
              items: <CustomListItem>[
                CustomListItem(
                  listId: 0,
                  tmdbId: 1,
                  mediaType: MediaType.movie,
                  title: 'One',
                  position: 0,
                  addedAt: now,
                ),
                CustomListItem(
                  listId: 0,
                  tmdbId: 2,
                  mediaType: MediaType.movie,
                  title: 'Two',
                  position: 1,
                  addedAt: now,
                ),
              ],
            ),
            CustomListWithItems(
              list: CustomList(name: 'Top 100', createdAt: now, updatedAt: now),
              items: <CustomListItem>[
                CustomListItem(
                  listId: 0,
                  tmdbId: 3,
                  mediaType: MediaType.movie,
                  title: 'Three',
                  position: 0,
                  addedAt: now,
                ),
              ],
            ),
          ],
        );

        final result = await service.importData(backup);
        expect(result.listsAdded, 1);
        final all = await lists.allWithItems();
        expect(all.map((l) => l.list.name).toSet(), <String>{
          'Halloween',
          'Top 100',
        });
        final halloween = all.firstWhere((l) => l.list.name == 'Halloween');
        expect(halloween.items.map((i) => i.tmdbId), <int>[1, 2]);
      },
    );

    test('old backups without lists parse with no lists', () {
      final raw = service.encodeData(
        BackupData(
          exportedAt: DateTime.utc(2026, 1, 1),
          entries: const <LibraryEntry>[],
          settings: const AppSettings(),
          presets: const <FilterPreset>[],
        ),
      );
      final stripped = raw.replaceAll(RegExp(r',\s*"lists": \[\]'), '');
      final parsed = service.parseJson(stripped);
      expect(parsed.lists, isEmpty);
    });
  });

  group('custom lists UI', () {
    testWidgets('lists screen creates, shows progress, renames and deletes', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(theme: AppTheme.dark(), home: const ListsScreen()),
        ),
      );
      await _settle(tester);
      expect(find.text('Make your first list'), findsOneWidget);

      await tester.tap(find.byKey(const Key('lists-create')));
      await _settle(tester);
      await tester.enterText(
        find.byKey(const Key('list-name-field')),
        'Halloween',
      );
      await tester.tap(find.byKey(const Key('list-name-save')));
      await _settle(tester);
      expect(find.text('Halloween'), findsOneWidget);
      expect(find.textContaining('No titles yet'), findsWidgets);

      final repo = CustomListRepository(db: db);
      final list = (await repo.lists()).single;
      await repo.addItem(
        list.id!,
        tmdbId: 1,
        mediaType: MediaType.movie,
        title: 'Spooky',
      );
      await _settle(tester);
      expect(find.textContaining('0 of 1 watched'), findsWidgets);

      await tester.tap(find.byKey(Key('list-menu-${list.id}')));
      await _settle(tester);
      await tester.tap(find.text('Rename'));
      await _settle(tester);
      await tester.enterText(
        find.byKey(const Key('list-name-field')),
        'Spooky Season',
      );
      await tester.tap(find.byKey(const Key('list-name-save')));
      await _settle(tester);
      expect(find.text('Spooky Season'), findsOneWidget);

      await tester.tap(find.byKey(Key('list-menu-${list.id}')));
      await _settle(tester);
      await tester.tap(find.text('Delete list'));
      await _settle(tester);
      await tester.tap(find.text('Delete list').last);
      await _settle(tester);
      expect(find.text('Spooky Season'), findsNothing);
      expect(find.text('Make your first list'), findsOneWidget);

      await _cleanup(tester);
    });

    testWidgets('list detail adds, reorders and removes titles', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final library = LibraryRepository(db: db);
      final repo = CustomListRepository(db: db);
      await library.save(_entry(tmdbId: 1, title: 'First Movie'));
      await library.save(
        _entry(tmdbId: 2, title: 'Second Movie', status: EntryStatus.want),
      );
      await library.save(
        _entry(tmdbId: 3, title: 'Third Movie', status: EntryStatus.want),
      );
      final list = await repo.createList('Halloween');
      await repo.addItem(
        list.id!,
        tmdbId: 1,
        mediaType: MediaType.movie,
        title: 'First Movie',
      );
      await repo.addItem(
        list.id!,
        tmdbId: 2,
        mediaType: MediaType.movie,
        title: 'Second Movie',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: CustomListDetailScreen(listId: list.id!),
          ),
        ),
      );
      await _settle(tester);
      expect(find.text('Halloween'), findsOneWidget);
      expect(find.text('1 of 2 watched'), findsOneWidget);

      // Reorder: drag the first item's handle down past the second item.
      final handle = find.byKey(const Key('list-item-drag-movie:1'));
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await _settle(tester);
      var items = await repo.items(list.id!);
      expect(items.map((i) => i.tmdbId), <int>[2, 1]);

      // Remove one item.
      await tester.tap(find.byKey(const Key('list-item-remove-movie:2')));
      await _settle(tester);
      items = await repo.items(list.id!);
      expect(items.map((i) => i.tmdbId), <int>[1]);
      expect(find.text('First Movie'), findsOneWidget);
      expect(find.text('Second Movie'), findsNothing);

      // Add a title from the library sheet.
      await tester.tap(find.byKey(const Key('list-detail-add')));
      await _settle(tester);
      expect(find.byKey(const Key('list-add-sheet')), findsOneWidget);
      await tester.tap(find.byKey(const Key('list-add-entry-movie:3')));
      await _settle(tester);
      items = await repo.items(list.id!);
      expect(items.map((i) => i.tmdbId).toSet(), <int>{1, 3});

      await _cleanup(tester);
    });

    testWidgets('title page adds and removes a title from custom lists', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = CustomListRepository(db: db);
      final list = await repo.createList('Halloween');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            tmdbRepositoryProvider.overrideWithValue(_FakeMovieTmdb()),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const TitlePage(mediaType: MediaType.movie, tmdbId: 42),
          ),
        ),
      );
      await _settle(tester);

      final addButton = find.byKey(const Key('title-add-to-list'));
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await _settle(tester);
      expect(find.byKey(const Key('title-lists-sheet')), findsOneWidget);
      expect(find.text('Halloween'), findsOneWidget);

      await tester.tap(find.byKey(Key('list-picker-toggle-${list.id}')));
      await _settle(tester);
      var items = await repo.items(list.id!);
      expect(items.single.tmdbId, 42);
      expect(items.single.title, 'Spooky Movie');
      expect(items.single.posterPath, '/spooky.jpg');
      expect(items.single.releaseYear, 1999);

      // Button label updates to show membership.
      await tester.tapAt(const Offset(400, 40));
      await _settle(tester);
      expect(find.text('In 1 list · Edit'), findsOneWidget);

      await tester.tap(addButton);
      await _settle(tester);
      await tester.tap(find.byKey(Key('list-picker-toggle-${list.id}')));
      await _settle(tester);
      items = await repo.items(list.id!);
      expect(items, isEmpty);

      // New list from the picker adds the title immediately.
      await tester.tap(find.byKey(const Key('list-picker-new')));
      await _settle(tester);
      await tester.enterText(
        find.byKey(const Key('list-name-field')),
        'Top 100',
      );
      await tester.tap(find.byKey(const Key('list-name-save')));
      await _settle(tester);
      final top = (await repo.lists()).firstWhere((l) => l.name == 'Top 100');
      expect((await repo.items(top.id!)).single.tmdbId, 42);

      await _cleanup(tester);
    });
  });
}
