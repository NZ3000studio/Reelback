import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// User answers and library snapshots. One row per (tmdbId, mediaType).
@DataClassName('EntryRow')
class Entries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get tmdbId => integer()();
  TextColumn get mediaType => text()();
  TextColumn get status => text()();
  TextColumn get title => text()();
  TextColumn get originalTitle => text().nullable()();
  TextColumn get posterPath => text().nullable()();
  TextColumn get backdropPath => text().nullable()();
  IntColumn get releaseYear => integer().nullable()();
  TextColumn get overview => text().nullable()();
  TextColumn get genres => text().withDefault(const Constant('[]'))();
  TextColumn get genreIds => text().withDefault(const Constant('[]'))();
  TextColumn get originalLanguage => text().nullable()();
  IntColumn get runtime => integer().nullable()();
  TextColumn get seasons => text().withDefault(const Constant('[]'))();
  IntColumn get collectionId => integer().nullable()();
  TextColumn get collectionName => text().nullable()();
  TextColumn get collectionPosterPath => text().nullable()();
  TextColumn get director => text().nullable()();
  TextColumn get cast => text().withDefault(const Constant('[]'))();
  TextColumn get providers => text().withDefault(const Constant('[]'))();

  /// Comma-wrapped provider ids (",8,119,") for fast SQL membership tests.
  TextColumn get providerIds => text().withDefault(const Constant(','))();
  BoolColumn get enriched => boolean().withDefault(const Constant(false))();
  RealColumn get rating => real().nullable()();
  BoolColumn get loved => boolean().withDefault(const Constant(false))();
  TextColumn get notes => text().nullable()();
  IntColumn get watchYear => integer().nullable()();
  IntColumn get watchAge => integer().nullable()();
  IntColumn get rewatchCount => integer().withDefault(const Constant(0))();
  TextColumn get watchedSeasons => text().nullable()();

  /// Partial-season episode map json: season number -> watched episodes.
  TextColumn get watchedEpisodes => text().nullable()();

  /// Exact release/first-air date (`YYYY-MM-DD`) for release radar and dates.
  TextColumn get releaseDate => text().nullable()();

  /// TV metadata snapshots: next/last episode json and TMDB show status.
  TextColumn get nextEpisode => text().nullable()();
  TextColumn get lastEpisode => text().nullable()();
  TextColumn get showStatus => text().nullable()();

  /// 0..2 when pinned to the three-title "Watch soon" queue.
  IntColumn get watchSoonRank => integer().nullable()();

  /// Current season episode progress (only for TV shows being watched).
  IntColumn get progressSeason => integer().nullable()();
  IntColumn get progressEpisode => integer().nullable()();

  /// When Up Next metadata (release dates, next episode) was last refreshed.
  DateTimeColumn get metadataRefreshedAt => dateTime().nullable()();

  TextColumn get source => text().withDefault(const Constant('manual'))();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{tmdbId, mediaType},
  ];
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

@DataClassName('SavedFilterRow')
class SavedFilters extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get filterJson => text()();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('CustomListRow')
class CustomLists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

@DataClassName('CustomListItemRow')
class CustomListItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get listId =>
      integer().references(CustomLists, #id, onDelete: KeyAction.cascade)();
  IntColumn get tmdbId => integer()();
  TextColumn get mediaType => text()();
  TextColumn get title => text()();
  TextColumn get posterPath => text().nullable()();
  IntColumn get releaseYear => integer().nullable()();
  IntColumn get position => integer()();
  DateTimeColumn get addedAt => dateTime()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{listId, tmdbId, mediaType},
  ];
}

@DriftDatabase(
  tables: <Type>[Entries, Settings, SavedFilters, CustomLists, CustomListItems],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the on-device SQLite file in the app documents directory.
  AppDatabase.file() : super(driftDatabase(name: 'reelback'));

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.addColumn(entries, entries.releaseDate);
          await m.addColumn(entries, entries.nextEpisode);
          await m.addColumn(entries, entries.lastEpisode);
          await m.addColumn(entries, entries.showStatus);
          await m.addColumn(entries, entries.watchSoonRank);
          await m.addColumn(entries, entries.progressSeason);
          await m.addColumn(entries, entries.progressEpisode);
          await m.addColumn(entries, entries.metadataRefreshedAt);
        }
        if (from < 3) {
          // TMDB payloads moved to the disposable cache database. Drop the old
          // table and compact the file once: SQLite keeps freed pages on disk,
          // and a multi-hundred-MB library file would exceed Auto Backup's
          // 25 MB per-app quota.
          await customStatement('DROP TABLE IF EXISTS metadata_cache');
          await customStatement('VACUUM');
        }
        if (from < 4) {
          await m.addColumn(entries, entries.watchedEpisodes);
        }
        if (from < 5) {
          await m.createTable(customLists);
          await m.createTable(customListItems);
        }
      },
      beforeOpen: (OpeningDetails details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }
}
