import 'episode_tracking.dart';
import 'models.dart';

/// A title in a TMDB collection, normalised so the domain stays pure.
class CollectionTitle {
  const CollectionTitle({
    required this.tmdbId,
    required this.title,
    this.year,
    this.posterPath,
    this.mediaType = MediaType.movie,
  });

  final int tmdbId;
  final String title;
  final int? year;
  final String? posterPath;
  final MediaType mediaType;

  String get key => '${mediaType.key}:$tmdbId';
}

/// A watched collection with the parts that are not in the library yet.
class MissingCollection {
  const MissingCollection({
    required this.collectionId,
    required this.name,
    this.posterPath,
    required this.missing,
    required this.totalParts,
  });

  final int collectionId;
  final String name;
  final String? posterPath;
  final List<CollectionTitle> missing;
  final int totalParts;

  int get watchedCount => totalParts - missing.length;
}

/// A watched TV show with seasons that are not ticked off yet.
class UnfinishedShow {
  const UnfinishedShow({required this.entry, required this.missingSeasons});

  final LibraryEntry entry;
  final List<SeasonInfo> missingSeasons;

  int get missingEpisodes => missingSeasons.fold<int>(0, (sum, season) {
    final watched = watchedEpisodesInSeason(
      entry,
      season.number,
      episodeCount: season.episodeCount,
    ).length;
    final remaining = season.episodeCount - watched;
    return sum + (remaining > 0 ? remaining : 0);
  });

  int get watchedSeasonCount => entry.regularSeasons
      .where((season) => entry.hasWatchedSeason(season.number))
      .length;

  int get totalSeasonCount => entry.regularSeasons.length;

  /// e.g. "1 of 3 seasons watched · 18 episodes left"
  String get progressLabel {
    final watchedLabel =
        '$watchedSeasonCount of $totalSeasonCount '
        '${totalSeasonCount == 1 ? 'season' : 'seasons'} watched';
    if (missingEpisodes <= 0) return watchedLabel;
    return '$watchedLabel · $missingEpisodes '
        '${missingEpisodes == 1 ? 'episode' : 'episodes'} left';
  }
}

/// Collection parts that have no answer in the library, sorted by release.
List<CollectionTitle> missingCollectionTitles({
  required Iterable<CollectionTitle> parts,
  required Set<String> answeredKeys,
}) {
  final missing = <CollectionTitle>[];
  final seen = <String>{};
  for (final part in parts) {
    if (part.tmdbId <= 0 || part.title.trim().isEmpty) continue;
    if (answeredKeys.contains(part.key)) continue;
    if (!seen.add(part.key)) continue;
    missing.add(part);
  }
  missing.sort((a, b) {
    final byYear = (a.year ?? 9999).compareTo(b.year ?? 9999);
    if (byYear != 0) return byYear;
    return a.title.compareTo(b.title);
  });
  return missing;
}

/// Groups collection parts by id, keeping only collections that are worth
/// looking at: at least one part watched and at least one part unanswered.
List<MissingCollection> buildMissingCollections({
  required Iterable<LibraryEntry> entries,
  required Map<
    int,
    ({String name, String? posterPath, List<CollectionTitle> parts})
  >
  collections,
}) {
  final all = entries.toList(growable: false);
  final answeredKeys = <String>{for (final entry in all) entry.key};
  final watchedCollections = <int, Set<String>>{};
  for (final entry in all) {
    if (entry.status != EntryStatus.watched) continue;
    if (entry.mediaType != MediaType.movie) continue;
    final id = entry.collectionId;
    if (id == null) continue;
    watchedCollections.putIfAbsent(id, () => <String>{}).add(entry.key);
  }

  final result = <MissingCollection>[];
  final ids = watchedCollections.keys.toList()..sort();
  for (final id in ids) {
    final collection = collections[id];
    if (collection == null) continue;
    final validParts = <String>{
      for (final part in collection.parts)
        if (part.tmdbId > 0 && part.title.trim().isNotEmpty) part.key,
    };
    final missing = missingCollectionTitles(
      parts: collection.parts,
      answeredKeys: answeredKeys,
    );
    if (missing.isEmpty) continue;
    result.add(
      MissingCollection(
        collectionId: id,
        name: collection.name,
        posterPath: collection.posterPath,
        missing: missing,
        totalParts: validParts.length,
      ),
    );
  }
  result.sort((a, b) => b.missing.length.compareTo(a.missing.length));
  return result;
}

/// Watched TV shows where the user ticked some seasons but not all.
List<UnfinishedShow> buildUnwatchedSeasons(
  Iterable<LibraryEntry> entries, {
  bool Function(LibraryEntry entry)? isAnswered,
}) {
  final shows = <UnfinishedShow>[];
  for (final entry in entries) {
    if (!entry.hasUnwatchedSeasons) continue;
    final missing =
        entry.regularSeasons
            .where((season) => !entry.hasWatchedSeason(season.number))
            .toList()
          ..sort((a, b) => a.number.compareTo(b.number));
    if (missing.isEmpty) continue;
    shows.add(UnfinishedShow(entry: entry, missingSeasons: missing));
  }
  shows.sort((a, b) {
    final byMissing = b.missingEpisodes.compareTo(a.missingEpisodes);
    if (byMissing != 0) return byMissing;
    return a.entry.title.compareTo(b.entry.title);
  });
  return shows;
}
