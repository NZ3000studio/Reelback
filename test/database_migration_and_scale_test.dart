import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/settings_repository.dart';
import 'package:reelback/domain/life_in_movies.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/domain/taste.dart';

class _NoOpUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 2;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

LibraryEntry _makeEntry(int index) {
  final isTv = index % 5 == 0;
  final genresPool = <String>[
    'Action',
    'Drama',
    'Comedy',
    'Science Fiction',
    'Thriller',
    'Animation',
    'Documentary',
    'Horror',
  ];
  final langs = <String>['en', 'he', 'ja', 'fr', 'es', 'ko'];
  final genre = genresPool[index % genresPool.length];
  final secondGenre = genresPool[(index + 3) % genresPool.length];
  final year = 1970 + (index % 56);
  final watchYear = (year + (index % 10)).clamp(year, 2026);
  final at = DateTime.utc(2026, 1, 1).add(Duration(minutes: index));
  final rating = index % 3 == 0 ? 1.0 + (index % 9) * 0.5 : null;
  final loved = index % 7 == 0;

  return LibraryEntry(
    tmdbId: 10000 + index,
    mediaType: isTv ? MediaType.tv : MediaType.movie,
    status: EntryStatus.watched,
    title: 'Film Entry #$index ($year)',
    originalTitle: 'Original #$index',
    posterPath: '/poster_$index.jpg',
    backdropPath: '/backdrop_$index.jpg',
    releaseYear: year,
    genres: <String>{genre, secondGenre}.toList(),
    genreIds: <int>[28 + (index % 8)],
    originalLanguage: langs[index % langs.length],
    runtime: isTv ? 42 : 85 + (index % 90),
    seasons: isTv
        ? const <SeasonInfo>[
            SeasonInfo(number: 1, name: 'Season 1', episodeCount: 10),
            SeasonInfo(number: 2, name: 'Season 2', episodeCount: 8),
          ]
        : const <SeasonInfo>[],
    watchedSeasons: isTv && index % 10 == 0 ? const <int>[1] : null,
    director: 'Director ${index % 120}',
    cast: <String>['Actor ${index % 300}', 'Actor ${(index + 17) % 300}'],
    providers: index % 2 == 0
        ? const <WatchProvider>[WatchProvider(id: 8, name: 'Netflix')]
        : const <WatchProvider>[WatchProvider(id: 337, name: 'Disney Plus')],
    enriched: true,
    rating: rating,
    loved: loved,
    notes: index % 11 == 0 ? 'Memorable watch #$index' : null,
    watchYear: watchYear,
    watchAge: watchYear - 1990,
    rewatchCount: index % 13 == 0 ? 1 : 0,
    source: 'scale_test',
    addedAt: at,
    updatedAt: at,
  );
}

void main() {
  test(
    'file-backed database persists entries, settings and presets across restarts',
    () async {
      final dir = await Directory.systemTemp.createTemp('reelback_persist_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });
      final dbFile = File(p.join(dir.path, 'reelback.sqlite'));

      // Session 1: write data and close.
      final db1 = AppDatabase(NativeDatabase(dbFile));
      final lib1 = LibraryRepository(db: db1);
      final settings1 = SettingsRepository(db1);

      final createdAt = DateTime.utc(2026, 6, 15, 12, 30, 45, 123);
      await lib1.save(
        LibraryEntry(
          tmdbId: 603,
          mediaType: MediaType.movie,
          status: EntryStatus.watched,
          title: 'The Matrix',
          releaseYear: 1999,
          genres: const <String>['Action', 'Science Fiction'],
          originalLanguage: 'en',
          runtime: 136,
          rating: 5.0,
          loved: true,
          notes: 'Still iconic',
          watchYear: 1999,
          watchAge: 9,
          providers: const <WatchProvider>[
            WatchProvider(id: 8, name: 'Netflix'),
          ],
          enriched: true,
          addedAt: createdAt,
          updatedAt: createdAt,
        ),
        preserveTimestamps: true,
      );
      await lib1.savePreset(
        name: 'Loved 90s',
        filter: const EntryFilter(decade: 1990, lovedOnly: true),
      );
      await settings1.saveProfile(
        const UserProfile(
          birthYear: 1990,
          countryCode: 'IL',
          languageCodes: <String>['en', 'he'],
          favoriteGenreIds: <int>[28],
          favoriteGenreNames: <String>['Action'],
        ),
      );
      await settings1.saveThemeMode('black');
      await settings1.saveGridDensity(4);

      final userVersionRows = await db1
          .customSelect('PRAGMA user_version')
          .get();
      expect(userVersionRows.single.data.values.single, db1.schemaVersion);
      final integrityRows = await db1
          .customSelect('PRAGMA integrity_check')
          .get();
      expect(integrityRows.single.data.values.single, 'ok');

      await db1.close();

      // Session 2: reopen from the same file and verify everything survived.
      final db2 = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db2.close);
      final lib2 = LibraryRepository(db: db2);
      final settings2 = SettingsRepository(db2);

      final tables = await db2
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
          .get();
      final tableNames = tables.map((r) => r.read<String>('name')).toSet();
      expect(
        tableNames,
        containsAll(<String>{'entries', 'settings', 'saved_filters'}),
      );
      expect(tableNames, isNot(contains('metadata_cache')));

      final reloaded = await lib2.byKey(603, MediaType.movie);
      expect(reloaded, isNotNull);
      expect(reloaded!.title, 'The Matrix');
      expect(reloaded.rating, 5.0);
      expect(reloaded.loved, isTrue);
      expect(reloaded.notes, 'Still iconic');
      expect(reloaded.providers.single.name, 'Netflix');
      expect(reloaded.addedAt.toUtc(), createdAt);
      expect(reloaded.updatedAt.toUtc(), createdAt);

      final presets = await lib2.presets();
      expect(presets, hasLength(1));
      expect(presets.single.name, 'Loved 90s');
      expect(presets.single.filter.decade, 1990);
      expect(presets.single.filter.lovedOnly, isTrue);

      final settings = await settings2.load();
      expect(settings.profile.birthYear, 1990);
      expect(settings.profile.countryCode, 'IL');
      expect(settings.themeModeKey, 'black');
      expect(settings.gridDensity, 4);
    },
  );

  test('migrates a v1 library to v4 and keeps every existing entry intact', () async {
    final dir = await Directory.systemTemp.createTemp('reelback_v1_');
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
  source TEXT NOT NULL DEFAULT 'manual',
  added_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE(tmdb_id, media_type)
)''');
          db.execute('''
CREATE TABLE metadata_cache (
  key TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  fetched_at TEXT NOT NULL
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
            "INSERT INTO entries (tmdb_id, media_type, status, title, release_year, genres, rating, loved, added_at, updated_at) "
            "VALUES (77, 'movie', 'watched', 'Old Favourite', 1999, '[\"Drama\"]', 4.5, 1, "
            "'2026-01-01T00:00:00.000Z', '2026-01-02T00:00:00.000Z')",
          );
          db.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(db.close);
    final library = LibraryRepository(db: db);

    final migrated = await library.byKey(77, MediaType.movie);
    expect(migrated, isNotNull);
    expect(migrated!.title, 'Old Favourite');
    expect(migrated.status, EntryStatus.watched);
    expect(migrated.releaseYear, 1999);
    expect(migrated.rating, 4.5);
    expect(migrated.loved, isTrue);
    expect(migrated.genres, <String>['Drama']);
    // New v2 columns start empty and are writable right away.
    expect(migrated.releaseDate, isNull);
    expect(migrated.nextEpisode, isNull);
    expect(migrated.watchSoonRank, isNull);
    expect(migrated.progressSeason, isNull);
    expect(migrated.watchedEpisodes, isNull);
    expect(migrated.metadataRefreshedAt, isNull);
    final leftoverCache = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'metadata_cache'",
        )
        .get();
    expect(leftoverCache, isEmpty);

    final updated = await library.save(
      migrated.copyWith(
        releaseDate: '2026-12-25',
        watchSoonRank: 1,
        progressSeason: 1,
        progressEpisode: 2,
        watchedEpisodes: const <int, List<int>>{
          1: <int>[1, 2],
        },
        metadataRefreshedAt: DateTime.utc(2026, 6, 1),
      ),
    );
    final reloaded = await library.byKey(77, MediaType.movie);
    expect(reloaded!.releaseDate, '2026-12-25');
    expect(reloaded.watchSoonRank, 1);
    expect(reloaded.progressSeason, 1);
    expect(reloaded.progressEpisode, 2);
    expect(reloaded.watchedEpisodes, const <int, List<int>>{
      1: <int>[1, 2],
    });
    expect(reloaded.metadataRefreshedAt, updated.metadataRefreshedAt);
    expect(reloaded.title, 'Old Favourite');
  });

  test(
    'v2 migration drops the old TMDB cache table and shrinks the database file',
    () async {
      final dir = await Directory.systemTemp.createTemp('reelback_v2_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });
      final dbFile = File(p.join(dir.path, 'reelback.sqlite'));

      final legacy = NativeDatabase(
        dbFile,
        setup: (db) {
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
CREATE TABLE metadata_cache (
  key TEXT NOT NULL PRIMARY KEY,
  payload TEXT NOT NULL,
  fetched_at TEXT NOT NULL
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
            "VALUES (77, 'movie', 'watched', 'Old Favourite', "
            "'2026-01-01T00:00:00.000Z', '2026-01-02T00:00:00.000Z')",
          );
          final hugePayload = List<String>.filled(2 * 1024 * 1024, 'x').join();
          db.execute(
            'INSERT INTO metadata_cache (key, payload, fetched_at) VALUES (?, ?, ?)',
            <Object>[
              'movie:details:999',
              hugePayload,
              '2026-01-01T00:00:00.000Z',
            ],
          );
          db.execute('PRAGMA user_version = 2');
        },
      );
      // Force the setup callback to run so the legacy file exists on disk.
      await legacy.ensureOpen(_NoOpUser());
      await legacy.close();
      final sizeBefore = dbFile.lengthSync();
      expect(sizeBefore, greaterThan(1024 * 1024));

      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);
      final library = LibraryRepository(db: db);
      final migrated = await library.byKey(77, MediaType.movie);
      expect(migrated, isNotNull);
      expect(migrated!.title, 'Old Favourite');

      final tables = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
          .get();
      expect(
        tables.map((r) => r.read<String>('name')),
        isNot(contains('metadata_cache')),
      );
      expect(dbFile.lengthSync(), lessThan(512 * 1024));
    },
  );

  test('v3 migration adds watched_episodes without losing legacy progress', () async {
    final dir = await Directory.systemTemp.createTemp('reelback_v3_');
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
            "INSERT INTO entries (tmdb_id, media_type, status, title, seasons, watched_seasons, progress_season, progress_episode, added_at, updated_at) "
            "VALUES (1396, 'tv', 'watched', 'Legacy Show', "
            "'[{\"number\":1,\"episodeCount\":2},{\"number\":2,\"episodeCount\":4}]', "
            "'[1]', 2, 1, '2026-01-01T00:00:00.000Z', '2026-01-02T00:00:00.000Z')",
          );
          db.execute('PRAGMA user_version = 3');
        },
      ),
    );
    addTearDown(db.close);
    final library = LibraryRepository(db: db);

    final migrated = await library.byKey(1396, MediaType.tv);
    expect(migrated, isNotNull);
    expect(migrated!.watchedSeasons, <int>[1]);
    expect(migrated.progressSeason, 2);
    expect(migrated.progressEpisode, 1);
    expect(migrated.watchedEpisodes, isNull);
    expect(migrated.watchedEpisodeCount, 3);

    await library.save(
      migrated.copyWith(
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 3],
        },
      ),
    );
    final updated = await library.byKey(1396, MediaType.tv);
    expect(updated!.watchedEpisodes, const <int, List<int>>{
      2: <int>[1, 3],
    });
  });

  test(
    '3,000-title library inserts, filters, sorts and aggregates quickly',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final library = LibraryRepository(db: db);

      final entries = List<LibraryEntry>.generate(3000, _makeEntry);

      final insertSw = Stopwatch()..start();
      await library.saveAll(entries, preserveTimestamps: true);
      insertSw.stop();
      expect(await library.count(const EntryFilter()), 3000);

      final allSw = Stopwatch()..start();
      final all = await library.query(
        const EntryFilter(),
        sort: LibrarySort.dateAdded,
        ascending: false,
      );
      allSw.stop();
      expect(all, hasLength(3000));

      final filterSw = Stopwatch()..start();
      final filtered = await library.query(
        const EntryFilter(
          query: 'Film Entry',
          genre: 'Action',
          decade: 1990,
          providerId: 8,
        ),
        sort: LibrarySort.myRating,
        ascending: false,
      );
      filterSw.stop();
      expect(filtered, isNotEmpty);
      for (final e in filtered) {
        expect(e.genres, contains('Action'));
        expect(e.releaseYear, inInclusiveRange(1990, 1999));
        expect(e.providers.any((p) => p.id == 8), isTrue);
      }

      final lovedRated = await library.query(
        const EntryFilter(minRating: 3.0, lovedOnly: true),
        sort: LibrarySort.title,
        ascending: true,
      );
      expect(lovedRated, isNotEmpty);
      for (final e in lovedRated) {
        expect(e.rating, greaterThanOrEqualTo(3.0));
        expect(e.loved, isTrue);
      }

      final tasteSw = Stopwatch()..start();
      final dna = TasteDna.fromEntries(all);
      tasteSw.stop();
      expect(dna.watchedCount, 3000);
      expect(dna.totalHours, greaterThan(0));
      expect(dna.topGenres, isNotEmpty);
      expect(dna.topActors, isNotEmpty);
      expect(dna.topDirectors, isNotEmpty);

      final lifeSw = Stopwatch()..start();
      final timeline = LifeInMovies.fromEntries(all, birthYear: 1990);
      lifeSw.stop();
      expect(timeline.moments, isNotEmpty);

      // Generous ceilings so CI/slower machines stay green while still catching
      // accidental O(n²) regressions.
      expect(allSw.elapsedMilliseconds, lessThan(2000));
      expect(filterSw.elapsedMilliseconds, lessThan(1000));
      expect(tasteSw.elapsedMilliseconds, lessThan(1000));
      expect(lifeSw.elapsedMilliseconds, lessThan(1000));

      // ignore: avoid_print
      print(
        '3,000-title bench: insert=${insertSw.elapsedMilliseconds}ms '
        'loadAll=${allSw.elapsedMilliseconds}ms '
        'filter=${filterSw.elapsedMilliseconds}ms '
        'taste=${tasteSw.elapsedMilliseconds}ms '
        'timeline=${lifeSw.elapsedMilliseconds}ms',
      );
    },
  );
}
