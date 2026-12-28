import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/models.dart';
import 'db/app_database.dart';

/// All reads and writes of the user's library.
class LibraryRepository {
  LibraryRepository({required this.db, DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final AppDatabase db;
  final DateTime Function() _now;

  // ---------------------------------------------------------------------------
  // Row <-> domain mapping
  // ---------------------------------------------------------------------------

  LibraryEntry _fromRow(EntryRow row) {
    List<T> parseList<T>(String raw) {
      final decoded = decodeJsonOrNull(raw);
      if (decoded is! List) return <T>[];
      return decoded.cast<T>();
    }

    final seasons = <SeasonInfo>[];
    for (final item in parseList<dynamic>(row.seasons)) {
      if (item is Map) {
        seasons.add(SeasonInfo.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    final providers = <WatchProvider>[];
    for (final item in parseList<dynamic>(row.providers)) {
      if (item is Map) {
        providers.add(WatchProvider.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    final watchedRaw = decodeJsonOrNull(row.watchedSeasons);
    final watchedSeasons = watchedRaw is List
        ? watchedRaw
              .map((e) => e is num ? e.toInt() : int.tryParse('$e'))
              .whereType<int>()
              .toList()
        : null;
    final episodesRaw = decodeJsonOrNull(row.watchedEpisodes);
    Map<int, List<int>>? watchedEpisodes;
    if (episodesRaw is Map) {
      final parsed = <int, List<int>>{};
      episodesRaw.forEach((key, value) {
        final season = int.tryParse('$key');
        if (season == null || season <= 0 || value is! List) return;
        final episodes =
            value
                .map((e) => e is num ? e.toInt() : int.tryParse('$e'))
                .whereType<int>()
                .where((e) => e > 0)
                .toSet()
                .toList()
              ..sort();
        if (episodes.isNotEmpty) parsed[season] = episodes;
      });
      if (parsed.isNotEmpty) watchedEpisodes = parsed;
    }
    EpisodeInfo? parseEpisode(String? raw) {
      if (raw == null || raw.isEmpty) return null;
      final decoded = decodeJsonOrNull(raw);
      if (decoded is! Map) return null;
      return EpisodeInfo.fromJson(Map<String, dynamic>.from(decoded));
    }

    return LibraryEntry(
      id: row.id,
      tmdbId: row.tmdbId,
      mediaType: mediaTypeFromKey(row.mediaType),
      status: entryStatusFromKey(row.status),
      title: row.title,
      originalTitle: row.originalTitle,
      posterPath: row.posterPath,
      backdropPath: row.backdropPath,
      releaseYear: row.releaseYear,
      overview: row.overview,
      genres: parseList<String>(row.genres),
      genreIds: parseList<int>(row.genreIds),
      originalLanguage: row.originalLanguage,
      runtime: row.runtime,
      seasons: seasons,
      collectionId: row.collectionId,
      collectionName: row.collectionName,
      collectionPosterPath: row.collectionPosterPath,
      director: row.director,
      cast: parseList<String>(row.cast),
      providers: providers,
      enriched: row.enriched,
      rating: row.rating,
      loved: row.loved,
      notes: row.notes,
      watchYear: row.watchYear,
      watchAge: row.watchAge,
      rewatchCount: row.rewatchCount,
      watchedSeasons: watchedSeasons,
      watchedEpisodes: watchedEpisodes,
      releaseDate: row.releaseDate,
      nextEpisode: parseEpisode(row.nextEpisode),
      lastEpisode: parseEpisode(row.lastEpisode),
      showStatus: row.showStatus,
      watchSoonRank: row.watchSoonRank,
      progressSeason: row.progressSeason,
      progressEpisode: row.progressEpisode,
      metadataRefreshedAt: row.metadataRefreshedAt,
      source: row.source,
      addedAt: row.addedAt,
      updatedAt: row.updatedAt,
    );
  }

  String _providerIds(List<WatchProvider> providers) {
    if (providers.isEmpty) return ',';
    final ids = providers.map((p) => p.id).toSet().toList()..sort();
    return ',${ids.join(',')},';
  }

  EntryRow _toRow(LibraryEntry e) {
    return EntryRow(
      id: e.id ?? 0,
      tmdbId: e.tmdbId,
      mediaType: e.mediaType.key,
      status: e.status.key,
      title: e.title,
      originalTitle: e.originalTitle,
      posterPath: e.posterPath,
      backdropPath: e.backdropPath,
      releaseYear: e.releaseYear,
      overview: e.overview,
      genres: jsonEncode(e.genres),
      genreIds: jsonEncode(e.genreIds),
      originalLanguage: e.originalLanguage,
      runtime: e.runtime,
      seasons: jsonEncode(e.seasons.map((s) => s.toJson()).toList()),
      collectionId: e.collectionId,
      collectionName: e.collectionName,
      collectionPosterPath: e.collectionPosterPath,
      director: e.director,
      cast: jsonEncode(e.cast),
      providers: jsonEncode(e.providers.map((p) => p.toJson()).toList()),
      providerIds: _providerIds(e.providers),
      enriched: e.enriched,
      rating: e.rating,
      loved: e.loved,
      notes: e.notes,
      watchYear: e.watchYear,
      watchAge: e.watchAge,
      rewatchCount: e.rewatchCount,
      watchedSeasons: e.watchedSeasons == null
          ? null
          : jsonEncode(e.watchedSeasons),
      watchedEpisodes: e.watchedEpisodes == null
          ? null
          : jsonEncode(
              e.watchedEpisodes!.map((k, v) => MapEntry(k.toString(), v)),
            ),
      releaseDate: e.releaseDate,
      nextEpisode: e.nextEpisode == null ? null : jsonEncode(e.nextEpisode),
      lastEpisode: e.lastEpisode == null ? null : jsonEncode(e.lastEpisode),
      showStatus: e.showStatus,
      watchSoonRank: e.watchSoonRank,
      progressSeason: e.progressSeason,
      progressEpisode: e.progressEpisode,
      metadataRefreshedAt: e.metadataRefreshedAt,
      source: e.source,
      addedAt: e.addedAt,
      updatedAt: e.updatedAt,
    );
  }

  EntriesCompanion _toCompanion(LibraryEntry e) {
    return EntriesCompanion(
      id: const Value.absent(),
      tmdbId: Value(e.tmdbId),
      mediaType: Value(e.mediaType.key),
      status: Value(e.status.key),
      title: Value(e.title),
      originalTitle: Value(e.originalTitle),
      posterPath: Value(e.posterPath),
      backdropPath: Value(e.backdropPath),
      releaseYear: Value(e.releaseYear),
      overview: Value(e.overview),
      genres: Value(jsonEncode(e.genres)),
      genreIds: Value(jsonEncode(e.genreIds)),
      originalLanguage: Value(e.originalLanguage),
      runtime: Value(e.runtime),
      seasons: Value(jsonEncode(e.seasons.map((s) => s.toJson()).toList())),
      collectionId: Value(e.collectionId),
      collectionName: Value(e.collectionName),
      collectionPosterPath: Value(e.collectionPosterPath),
      director: Value(e.director),
      cast: Value(jsonEncode(e.cast)),
      providers: Value(jsonEncode(e.providers.map((p) => p.toJson()).toList())),
      providerIds: Value(_providerIds(e.providers)),
      enriched: Value(e.enriched),
      rating: Value(e.rating),
      loved: Value(e.loved),
      notes: Value(e.notes),
      watchYear: Value(e.watchYear),
      watchAge: Value(e.watchAge),
      rewatchCount: Value(e.rewatchCount),
      watchedSeasons: Value(
        e.watchedSeasons == null ? null : jsonEncode(e.watchedSeasons),
      ),
      watchedEpisodes: Value(
        e.watchedEpisodes == null
            ? null
            : jsonEncode(
                e.watchedEpisodes!.map((k, v) => MapEntry(k.toString(), v)),
              ),
      ),
      releaseDate: Value(e.releaseDate),
      nextEpisode: Value(
        e.nextEpisode == null ? null : jsonEncode(e.nextEpisode),
      ),
      lastEpisode: Value(
        e.lastEpisode == null ? null : jsonEncode(e.lastEpisode),
      ),
      showStatus: Value(e.showStatus),
      watchSoonRank: Value(e.watchSoonRank),
      progressSeason: Value(e.progressSeason),
      progressEpisode: Value(e.progressEpisode),
      metadataRefreshedAt: Value(e.metadataRefreshedAt),
      source: Value(e.source),
      addedAt: Value(e.addedAt),
      updatedAt: Value(e.updatedAt),
    );
  }

  // ---------------------------------------------------------------------------
  // CRUD
  // ---------------------------------------------------------------------------

  Future<LibraryEntry?> byKey(int tmdbId, MediaType mediaType) async {
    final row =
        await (db.select(db.entries)..where(
              (t) =>
                  t.tmdbId.equals(tmdbId) & t.mediaType.equals(mediaType.key),
            ))
            .getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  Stream<LibraryEntry?> watchByKey(int tmdbId, MediaType mediaType) {
    return (db.select(db.entries)..where(
          (t) => t.tmdbId.equals(tmdbId) & t.mediaType.equals(mediaType.key),
        ))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _fromRow(row));
  }

  Stream<List<LibraryEntry>> watchAll({bool onlyWatched = false}) {
    final query = db.select(db.entries)
      ..where(
        (t) => onlyWatched
            ? t.status.equals(EntryStatus.watched.key)
            : const Constant(true),
      )
      ..orderBy(<OrderClauseGenerator<$EntriesTable>>[
        (t) => OrderingTerm.desc(t.addedAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return query.watch().map((rows) => rows.map(_fromRow).toList());
  }

  Future<List<LibraryEntry>> all({bool onlyWatched = false}) async {
    final query = db.select(db.entries)
      ..where(
        (t) => onlyWatched
            ? t.status.equals(EntryStatus.watched.key)
            : const Constant(true),
      )
      ..orderBy(<OrderClauseGenerator<$EntriesTable>>[
        (t) => OrderingTerm.desc(t.addedAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    final rows = await query.get();
    return rows.map(_fromRow).toList();
  }

  Stream<List<LibraryEntry>> watchByStatus(EntryStatus status) {
    final query = db.select(db.entries)
      ..where((t) => t.status.equals(status.key))
      ..orderBy(<OrderClauseGenerator<$EntriesTable>>[
        (t) => OrderingTerm.desc(t.addedAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return query.watch().map((rows) => rows.map(_fromRow).toList());
  }

  Future<List<LibraryEntry>> byStatus(EntryStatus status) async {
    final rows =
        await (db.select(db.entries)
              ..where((t) => t.status.equals(status.key))
              ..orderBy(<OrderClauseGenerator<$EntriesTable>>[
                (t) => OrderingTerm.desc(t.addedAt),
              ]))
            .get();
    return rows.map(_fromRow).toList();
  }

  Future<List<LibraryEntry>> entriesNeedingEnrichment() async {
    final rows =
        await (db.select(db.entries)..where(
              (t) =>
                  t.enriched.equals(false) &
                  (t.status.equals(EntryStatus.watched.key) |
                      t.status.equals(EntryStatus.want.key)),
            ))
            .get();
    return rows.map(_fromRow).toList();
  }

  Future<List<LibraryEntry>> watchedWithCollections() async {
    final rows =
        await (db.select(db.entries)..where(
              (t) =>
                  t.status.equals(EntryStatus.watched.key) &
                  t.collectionId.isNotNull(),
            ))
            .get();
    return rows.map(_fromRow).toList();
  }

  /// Inserts or updates by (tmdbId, mediaType). Preserves the original
  /// `addedAt` for existing rows. Set [preserveTimestamps] when restoring
  /// backup data whose original `updatedAt` should be kept.
  Future<LibraryEntry> save(
    LibraryEntry entry, {
    bool preserveTimestamps = false,
  }) async {
    final now = _now();
    final existing =
        await (db.select(db.entries)..where(
              (t) =>
                  t.tmdbId.equals(entry.tmdbId) &
                  t.mediaType.equals(entry.mediaType.key),
            ))
            .getSingleOrNull();
    if (existing == null) {
      final prepared = preserveTimestamps
          ? entry
          : entry.copyWith(updatedAt: now);
      final id = await db.into(db.entries).insert(_toCompanion(prepared));
      return prepared.copyWith(id: id);
    }
    final merged = entry.copyWith(
      id: existing.id,
      addedAt: preserveTimestamps ? entry.addedAt : existing.addedAt,
      updatedAt: preserveTimestamps ? entry.updatedAt : now,
    );
    await db.update(db.entries).replace(_toRow(merged));
    return merged;
  }

  Future<void> saveAll(
    Iterable<LibraryEntry> entries, {
    bool preserveTimestamps = false,
  }) async {
    await db.transaction(() async {
      for (final entry in entries) {
        await save(entry, preserveTimestamps: preserveTimestamps);
      }
    });
  }

  Future<void> deleteById(int id) async {
    await (db.delete(db.entries)..where((t) => t.id.equals(id))).go();
  }

  Future<void> deleteByIds(Iterable<int> ids) async {
    final list = ids.toList();
    if (list.isEmpty) return;
    await (db.delete(db.entries)..where((t) => t.id.isIn(list))).go();
  }

  /// Removes every entry, saved filter preset and custom list (profile and
  /// prefs stay).
  Future<void> clearAll() async {
    await db.transaction(() async {
      await db.delete(db.customListItems).go();
      await db.delete(db.entries).go();
      await db.delete(db.savedFilters).go();
      await db.delete(db.customLists).go();
    });
  }

  Future<void> deleteByKey(int tmdbId, MediaType mediaType) async {
    await (db.delete(db.entries)..where(
          (t) => t.tmdbId.equals(tmdbId) & t.mediaType.equals(mediaType.key),
        ))
        .go();
  }

  // ---------------------------------------------------------------------------
  // Filtering, sorting, counting (SQL-side so 3,000 titles stay smooth)
  // ---------------------------------------------------------------------------

  String _likeSafe(String input) {
    return input
        .trim()
        .replaceAll('%', '')
        .replaceAll('_', '')
        .replaceAll('"', '');
  }

  Expression<bool> _buildWhere(
    $EntriesTable t,
    EntryFilter f, {
    required bool onlyWatched,
  }) {
    final conditions = <Expression<bool>>[];
    if (onlyWatched) {
      conditions.add(t.status.equals(EntryStatus.watched.key));
    }

    final q = _likeSafe(f.query);
    if (q.isNotEmpty) {
      final pattern = '%$q%';
      conditions.add(
        t.title.like(pattern) |
            t.originalTitle.like(pattern) |
            t.director.like(pattern) |
            t.cast.like(pattern),
      );
    }
    if (f.mediaType != null) {
      conditions.add(t.mediaType.equals(f.mediaType!.key));
    }
    if (f.genre != null && f.genre!.isNotEmpty) {
      final genre = _likeSafe(f.genre!);
      conditions.add(t.genres.like('%"$genre"%'));
    }
    if (f.decade != null) {
      conditions.add(t.releaseYear.isBetweenValues(f.decade!, f.decade! + 9));
    }
    if (f.releaseYear != null) {
      conditions.add(t.releaseYear.equals(f.releaseYear!));
    }
    if (f.watchedYearFrom != null) {
      conditions.add(t.watchYear.isBiggerOrEqualValue(f.watchedYearFrom!));
    }
    if (f.watchedYearTo != null) {
      conditions.add(t.watchYear.isSmallerOrEqualValue(f.watchedYearTo!));
    }
    if (f.minRating != null) {
      conditions.add(t.rating.isBiggerOrEqualValue(f.minRating!));
    }
    if (f.lovedOnly) {
      conditions.add(t.loved.equals(true));
    }
    if (f.language != null && f.language!.isNotEmpty) {
      conditions.add(t.originalLanguage.equals(f.language!));
    }
    if (f.minRuntime != null) {
      conditions.add(t.runtime.isBiggerOrEqualValue(f.minRuntime!));
    }
    if (f.maxRuntime != null) {
      conditions.add(t.runtime.isSmallerOrEqualValue(f.maxRuntime!));
    }
    if (f.actor != null) {
      final actor = _likeSafe(f.actor!);
      if (actor.isNotEmpty) {
        conditions.add(t.cast.like('%"$actor"%'));
      }
    }
    if (f.director != null) {
      final director = _likeSafe(f.director!);
      if (director.isNotEmpty) {
        conditions.add(t.director.like('%$director%'));
      }
    }
    if (f.providerId != null) {
      conditions.add(t.providerIds.like('%,${f.providerId},%'));
    }

    if (conditions.isEmpty) return const Constant(true);
    return conditions.reduce((a, b) => a & b);
  }

  List<OrderClauseGenerator<$EntriesTable>> _orderTerms(
    LibrarySort sort,
    bool ascending,
  ) {
    OrderingTerm directed(Expression expression) {
      return OrderingTerm(
        expression: expression,
        mode: ascending ? OrderingMode.asc : OrderingMode.desc,
        nulls: NullsOrder.last,
      );
    }

    final primary = <OrderClauseGenerator<$EntriesTable>>[
      switch (sort) {
        LibrarySort.dateAdded => (t) => directed(t.addedAt),
        LibrarySort.dateWatched => (t) => directed(t.watchYear),
        LibrarySort.releaseDate => (t) => directed(t.releaseYear),
        LibrarySort.myRating => (t) => directed(t.rating),
        LibrarySort.title => (t) => directed(t.title),
        LibrarySort.runtime => (t) => directed(t.runtime),
      },
    ];
    return <OrderClauseGenerator<$EntriesTable>>[
      ...primary,
      (t) => OrderingTerm.desc(t.id),
    ];
  }

  Future<List<LibraryEntry>> query(
    EntryFilter filter, {
    LibrarySort sort = LibrarySort.dateAdded,
    bool ascending = false,
    bool onlyWatched = true,
    int? limit,
    int? offset,
  }) async {
    final statement = db.select(db.entries)
      ..where((row) => _buildWhere(row, filter, onlyWatched: onlyWatched))
      ..orderBy(_orderTerms(sort, ascending));
    if (limit != null) statement.limit(limit, offset: offset);
    final rows = await statement.get();
    return rows.map(_fromRow).toList();
  }

  Stream<List<LibraryEntry>> watchQuery(
    EntryFilter filter, {
    LibrarySort sort = LibrarySort.dateAdded,
    bool ascending = false,
    bool onlyWatched = true,
    int? limit,
  }) {
    final statement = db.select(db.entries)
      ..where((row) => _buildWhere(row, filter, onlyWatched: onlyWatched))
      ..orderBy(_orderTerms(sort, ascending));
    if (limit != null) statement.limit(limit);
    return statement.watch().map((rows) => rows.map(_fromRow).toList());
  }

  Future<int> count(EntryFilter filter, {bool onlyWatched = true}) async {
    final t = db.entries;
    final countExpression = t.id.count();
    final query = db.selectOnly(t)
      ..addColumns(<Expression<Object>>[countExpression]);
    query.where(_buildWhere(t, filter, onlyWatched: onlyWatched));
    final row = await query.getSingle();
    return row.read(countExpression) ?? 0;
  }

  // ---------------------------------------------------------------------------
  // Facets for the filter sheet
  // ---------------------------------------------------------------------------

  Future<LibraryFacets> facets() async {
    final entries = await all();
    final genres = <String>{};
    final languages = <String>{};
    final actors = <String>{};
    final directors = <String>{};
    final providers = <int, WatchProvider>{};
    final decades = <int>{};
    final releaseYears = <int>{};
    final watchedYears = <int>{};
    for (final entry in entries) {
      genres.addAll(entry.genres);
      if (entry.originalLanguage != null) {
        languages.add(entry.originalLanguage!);
      }
      actors.addAll(entry.cast);
      if (entry.director != null && entry.director!.isNotEmpty) {
        directors.add(entry.director!);
      }
      for (final provider in entry.providers) {
        providers[provider.id] = provider;
      }
      if (entry.releaseYear != null) {
        decades.add(decadeOf(entry.releaseYear!));
        releaseYears.add(entry.releaseYear!);
      }
      if (entry.watchYear != null) watchedYears.add(entry.watchYear!);
    }
    final sortedGenres = genres.toList()..sort();
    final sortedActors = actors.toList()..sort();
    final sortedDirectors = directors.toList()..sort();
    final sortedProviders = providers.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return LibraryFacets(
      genres: sortedGenres,
      languages: languages.toList()..sort(),
      actors: sortedActors,
      directors: sortedDirectors,
      providers: sortedProviders,
      decades: decades.toList()..sort((a, b) => b.compareTo(a)),
      releaseYears: releaseYears.toList()..sort((a, b) => b.compareTo(a)),
      watchedYears: watchedYears.toList()..sort((a, b) => b.compareTo(a)),
    );
  }

  // ---------------------------------------------------------------------------
  // Saved filter presets
  // ---------------------------------------------------------------------------

  FilterPreset _presetFromRow(SavedFilterRow row) {
    final decoded = decodeJsonOrNull(row.filterJson);
    final filter = decoded is Map
        ? EntryFilter.fromJson(Map<String, dynamic>.from(decoded))
        : const EntryFilter();
    return FilterPreset(
      id: row.id,
      name: row.name,
      filter: filter,
      createdAt: row.createdAt,
    );
  }

  Stream<List<FilterPreset>> watchPresets() {
    final query = db.select(db.savedFilters)
      ..orderBy(<OrderClauseGenerator<$SavedFiltersTable>>[
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return query.watch().map((rows) => rows.map(_presetFromRow).toList());
  }

  Future<List<FilterPreset>> presets() async {
    final query = db.select(db.savedFilters)
      ..orderBy(<OrderClauseGenerator<$SavedFiltersTable>>[
        (t) => OrderingTerm.desc(t.createdAt),
      ]);
    final rows = await query.get();
    return rows.map(_presetFromRow).toList();
  }

  Future<FilterPreset> savePreset({
    required String name,
    required EntryFilter filter,
  }) async {
    final createdAt = _now();
    final cleanName = name.trim();
    final id = await db
        .into(db.savedFilters)
        .insert(
          SavedFiltersCompanion.insert(
            name: cleanName,
            filterJson: jsonEncode(filter.toJson()),
            createdAt: createdAt,
          ),
        );
    return FilterPreset(
      id: id,
      name: cleanName,
      filter: filter,
      createdAt: createdAt,
    );
  }

  Future<void> deletePreset(int id) async {
    await (db.delete(db.savedFilters)..where((t) => t.id.equals(id))).go();
  }

  Future<void> replacePresets(List<FilterPreset> presets) async {
    await db.transaction(() async {
      await db.delete(db.savedFilters).go();
      for (final preset in presets) {
        await db
            .into(db.savedFilters)
            .insert(
              SavedFiltersCompanion.insert(
                name: preset.name,
                filterJson: jsonEncode(preset.filter.toJson()),
                createdAt: preset.createdAt,
              ),
            );
      }
    });
  }
}
