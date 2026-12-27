import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'metadata_cache_database.g.dart';

/// Cached TMDB JSON payloads. Details/credits/collections live up to 180 days.
///
/// Kept in a separate disposable database outside the backed-up app documents
/// directory so TMDB responses never count against Android's 25 MB Auto Backup
/// quota and are re-fetched instead of restored on a new phone.
@DataClassName('MetadataRow')
class MetadataCache extends Table {
  TextColumn get key => text()();
  TextColumn get payload => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

@DriftDatabase(tables: <Type>[MetadataCache])
class MetadataCacheDatabase extends _$MetadataCacheDatabase {
  MetadataCacheDatabase(super.e);

  /// Opens the disposable TMDB cache in the app's cache directory.
  MetadataCacheDatabase.file()
    : super(
        driftDatabase(
          name: 'tmdb_cache',
          native: DriftNativeOptions(
            databaseDirectory: getApplicationCacheDirectory,
          ),
        ),
      );

  @override
  int get schemaVersion => 1;
}
