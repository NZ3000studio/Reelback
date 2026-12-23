import 'models.dart';
import 'profile_options.dart';

/// One slice of a Taste DNA breakdown (genre, actor, director, decade…).
class TasteSlice {
  const TasteSlice({
    required this.label,
    required this.count,
    required this.share,
  });

  final String label;
  final int count;

  /// Fraction of the total occurrences in this breakdown (0..1).
  final double share;

  int get percent => (share * 100).round();
}

/// Pure aggregation behind the Taste DNA screen: hours watched, top genres,
/// actors, directors, decades and languages.
class TasteDna {
  const TasteDna({
    this.watchedCount = 0,
    this.movieCount = 0,
    this.tvCount = 0,
    this.episodeCount = 0,
    this.totalHours = 0,
    this.movieHours = 0,
    this.tvHours = 0,
    this.averageRating,
    this.ratedCount = 0,
    this.lovedCount = 0,
    this.rewatchCount = 0,
    this.topGenres = const <TasteSlice>[],
    this.topActors = const <TasteSlice>[],
    this.topDirectors = const <TasteSlice>[],
    this.decades = const <TasteSlice>[],
    this.topLanguages = const <TasteSlice>[],
  });

  factory TasteDna.fromEntries(
    Iterable<LibraryEntry> entries, {
    int limit = 6,
  }) {
    final watched = entries
        .where((entry) => entry.status == EntryStatus.watched)
        .toList(growable: false);
    if (watched.isEmpty) return const TasteDna();

    var movieCount = 0;
    var tvCount = 0;
    var episodeCount = 0;
    var movieHours = 0.0;
    var tvHours = 0.0;
    var lovedCount = 0;
    var rewatchCount = 0;
    var ratingSum = 0.0;
    var ratedCount = 0;

    final genreCounts = <String, int>{};
    final actorCounts = <String, int>{};
    final directorCounts = <String, int>{};
    final decadeCounts = <int, int>{};
    final languageCounts = <String, int>{};

    for (final entry in watched) {
      final hours = entry.watchedHours;
      if (entry.mediaType == MediaType.movie) {
        movieCount++;
        movieHours += hours;
      } else {
        tvCount++;
        tvHours += hours;
        episodeCount += entry.watchedEpisodeCount;
      }
      if (entry.loved) lovedCount++;
      rewatchCount += entry.rewatchCount;
      if (entry.rating != null) {
        ratingSum += entry.rating!;
        ratedCount++;
      }

      for (final genre in entry.genres.toSet()) {
        if (genre.trim().isEmpty) continue;
        genreCounts[genre] = (genreCounts[genre] ?? 0) + 1;
      }
      for (final actor in entry.cast.toSet()) {
        if (actor.trim().isEmpty) continue;
        actorCounts[actor] = (actorCounts[actor] ?? 0) + 1;
      }
      final director = entry.director?.trim();
      if (director != null && director.isNotEmpty) {
        directorCounts[director] = (directorCounts[director] ?? 0) + 1;
      }
      if (entry.releaseYear != null) {
        final decade = decadeOf(entry.releaseYear!);
        decadeCounts[decade] = (decadeCounts[decade] ?? 0) + 1;
      }
      final language = entry.originalLanguage?.trim();
      if (language != null && language.isNotEmpty) {
        final key = language.toLowerCase();
        languageCounts[key] = (languageCounts[key] ?? 0) + 1;
      }
    }

    final decades =
        _sortedSlices(decadeCounts.map((k, v) => MapEntry('$k', v)))
            .map(
              (slice) => TasteSlice(
                label: _decadeLabel(int.parse(slice.label)),
                count: slice.count,
                share: slice.share,
              ),
            )
            .toList()
          ..sort((a, b) => a.label.compareTo(b.label));

    final languages = _sortedSlices(
      languageCounts.map(
        (key, value) => MapEntry(languageDisplayName(key), value),
      ),
    );

    return TasteDna(
      watchedCount: watched.length,
      movieCount: movieCount,
      tvCount: tvCount,
      episodeCount: episodeCount,
      totalHours: movieHours + tvHours,
      movieHours: movieHours,
      tvHours: tvHours,
      averageRating: ratedCount == 0 ? null : ratingSum / ratedCount,
      ratedCount: ratedCount,
      lovedCount: lovedCount,
      rewatchCount: rewatchCount,
      topGenres: _sortedSlices(genreCounts, limit: limit),
      topActors: _sortedSlices(actorCounts, limit: limit),
      topDirectors: _sortedSlices(directorCounts, limit: limit),
      decades: decades,
      topLanguages: languages.take(limit).toList(),
    );
  }

  final int watchedCount;
  final int movieCount;
  final int tvCount;
  final int episodeCount;
  final double totalHours;
  final double movieHours;
  final double tvHours;
  final double? averageRating;
  final int ratedCount;
  final int lovedCount;
  final int rewatchCount;
  final List<TasteSlice> topGenres;
  final List<TasteSlice> topActors;
  final List<TasteSlice> topDirectors;

  /// Every decade present, chronological.
  final List<TasteSlice> decades;
  final List<TasteSlice> topLanguages;

  bool get isEmpty => watchedCount == 0;

  String? get topGenre => topGenres.isEmpty ? null : topGenres.first.label;
  String? get topDecade {
    if (decades.isEmpty) return null;
    final best = decades.reduce((a, b) => b.count > a.count ? b : a);
    return best.label;
  }

  String? get topActor => topActors.isEmpty ? null : topActors.first.label;
  String? get topDirector =>
      topDirectors.isEmpty ? null : topDirectors.first.label;

  static List<TasteSlice> _sortedSlices(Map<String, int> counts, {int? limit}) {
    final total = counts.values.fold<int>(0, (sum, value) => sum + value);
    if (total == 0) return const <TasteSlice>[];
    final slices =
        counts.entries
            .map(
              (entry) => TasteSlice(
                label: entry.key,
                count: entry.value,
                share: entry.value / total,
              ),
            )
            .toList()
          ..sort((a, b) {
            final byCount = b.count.compareTo(a.count);
            if (byCount != 0) return byCount;
            return a.label.compareTo(b.label);
          });
    if (limit != null && slices.length > limit) {
      return slices.sublist(0, limit);
    }
    return slices;
  }

  static String _decadeLabel(int decade) => '${decade}s';
}
