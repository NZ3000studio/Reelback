import '../domain/models.dart';
import 'tmdb/tmdb_models.dart';

/// Builds a full library entry snapshot from TMDB details.
LibraryEntry buildEntryFromDetails(
  TmdbDetails details, {
  required EntryStatus status,
  String source = 'manual',
  String region = 'US',
  double? rating,
  bool loved = false,
  String? notes,
  int? watchYear,
  int? watchAge,
  int rewatchCount = 0,
  List<int>? watchedSeasons,
  Map<int, List<int>>? watchedEpisodes,
  DateTime? now,
  DateTime? metadataRefreshedAt,
}) {
  final timestamp = now ?? DateTime.now();
  final summary = details.summary;
  final seasons = details.seasons
      .where((s) => s.seasonNumber >= 0)
      .map((s) => s.toDomain())
      .toList();
  final effectiveSeasons = seasons.isNotEmpty
      ? seasons
      : _syntheticSeasons(details.numberOfSeasons);
  final providers =
      details.providersFor(region)?.allDomain ?? const <WatchProvider>[];

  return LibraryEntry(
    tmdbId: summary.id,
    mediaType: summary.mediaType,
    status: status,
    title: summary.title,
    originalTitle: summary.originalTitle,
    posterPath: summary.posterPath,
    backdropPath: summary.backdropPath,
    releaseYear: summary.releaseYear,
    overview: summary.overview,
    genres: details.genreNames,
    genreIds: details.genreIds.isNotEmpty ? details.genreIds : summary.genreIds,
    originalLanguage: summary.originalLanguage,
    runtime: details.runtime,
    seasons: effectiveSeasons,
    collectionId: details.collectionId,
    collectionName: details.collectionName,
    collectionPosterPath: details.collectionPosterPath,
    director: details.director,
    cast: details.cast.take(8).map((c) => c.name).toList(),
    providers: providers,
    enriched: true,
    rating: rating,
    loved: loved,
    notes: notes,
    watchYear: status == EntryStatus.watched ? watchYear : null,
    watchAge: status == EntryStatus.watched ? watchAge : null,
    rewatchCount: rewatchCount,
    watchedSeasons:
        summary.mediaType == MediaType.tv && status == EntryStatus.watched
        ? watchedSeasons
        : null,
    watchedEpisodes:
        summary.mediaType == MediaType.tv && status == EntryStatus.watched
        ? watchedEpisodes
        : null,
    releaseDate: details.releaseDateFor(region),
    nextEpisode: details.nextEpisodeToAir?.toDomain(),
    lastEpisode: details.lastEpisodeToAir?.toDomain(),
    showStatus: details.status,
    metadataRefreshedAt: metadataRefreshedAt ?? timestamp,
    source: source,
    addedAt: timestamp,
    updatedAt: timestamp,
  );
}

List<SeasonInfo> _syntheticSeasons(int? count) {
  if (count == null || count <= 0) return const <SeasonInfo>[];
  return List<SeasonInfo>.generate(
    count,
    (index) => SeasonInfo(number: index + 1, name: 'Season ${index + 1}'),
  );
}

/// Builds a lightweight entry from a feed/candidate summary. `enriched` stays
/// false so the background enricher fills cast, runtime, seasons and providers.
LibraryEntry buildEntryFromCandidate(
  FeedCandidate candidate, {
  required EntryStatus status,
  String source = 'feed',
  Map<int, String> genreMap = const <int, String>{},
  String? region,
  List<WatchProvider>? providers,
  int? watchYear,
  int? watchAge,
  double? rating,
  bool loved = false,
  List<int>? watchedSeasons,
  Map<int, List<int>>? watchedEpisodes,
  DateTime? now,
}) {
  final timestamp = now ?? DateTime.now();
  return LibraryEntry(
    tmdbId: candidate.tmdbId,
    mediaType: candidate.mediaType,
    status: status,
    title: candidate.title,
    originalTitle: candidate.originalTitle,
    posterPath: candidate.posterPath,
    backdropPath: candidate.backdropPath,
    releaseYear: candidate.releaseYear,
    overview: candidate.overview,
    genres: genreMap.isEmpty
        ? const <String>[]
        : candidate.genreIds
              .map((id) => genreMap[id])
              .whereType<String>()
              .toList(),
    genreIds: candidate.genreIds,
    originalLanguage: candidate.originalLanguage,
    collectionId: candidate.collectionId,
    providers: providers ?? const <WatchProvider>[],
    enriched: false,
    rating: status == EntryStatus.watched ? rating : null,
    loved: loved,
    watchYear: status == EntryStatus.watched ? watchYear : null,
    watchAge: status == EntryStatus.watched ? watchAge : null,
    watchedSeasons:
        status == EntryStatus.watched && candidate.mediaType == MediaType.tv
        ? watchedSeasons
        : null,
    watchedEpisodes:
        status == EntryStatus.watched && candidate.mediaType == MediaType.tv
        ? watchedEpisodes
        : null,
    source: source,
    addedAt: timestamp,
    updatedAt: timestamp,
  );
}

/// Merges fresh TMDB metadata into an existing entry while preserving every
/// piece of user data (status, rating, notes, dates, seasons, timestamps).
LibraryEntry enrichEntryWithDetails(
  LibraryEntry entry,
  TmdbDetails details, {
  String region = 'US',
  DateTime? refreshedAt,
}) {
  final refreshed = refreshedAt ?? DateTime.now();
  final fresh = buildEntryFromDetails(
    details,
    status: entry.status,
    source: entry.source,
    region: region,
    rating: entry.rating,
    loved: entry.loved,
    notes: entry.notes,
    watchYear: entry.watchYear,
    watchAge: entry.watchAge,
    rewatchCount: entry.rewatchCount,
    watchedSeasons: entry.watchedSeasons,
    watchedEpisodes: entry.watchedEpisodes,
    now: entry.addedAt,
    metadataRefreshedAt: refreshed,
  );
  return fresh.copyWith(
    id: entry.id,
    notes: entry.notes,
    clearNotes: entry.notes == null,
    rating: entry.rating,
    clearRating: entry.rating == null,
    watchYear: entry.watchYear,
    watchAge: entry.watchAge,
    clearWatchDate: entry.watchYear == null && entry.watchAge == null,
    watchedSeasons: entry.watchedSeasons,
    clearWatchedSeasons: entry.watchedSeasons == null,
    watchedEpisodes: entry.watchedEpisodes,
    clearWatchedEpisodes: entry.watchedEpisodes == null,
    watchSoonRank: entry.watchSoonRank,
    clearWatchSoonRank: entry.watchSoonRank == null,
    progressSeason: entry.progressSeason,
    progressEpisode: entry.progressEpisode,
    clearProgress:
        entry.progressSeason == null && entry.progressEpisode == null,
    metadataRefreshedAt: refreshed,
    addedAt: entry.addedAt,
    updatedAt: entry.updatedAt,
    source: entry.source,
  );
}
