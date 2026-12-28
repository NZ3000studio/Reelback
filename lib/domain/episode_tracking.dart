import 'models.dart';

/// An exact episode position inside a TV show.
typedef EpisodePosition = ({int seasonNumber, int episodeNumber});

/// Episodes of a regular TV show, sorted by season number (Specials excluded
/// when the show has regular seasons).
List<SeasonInfo> regularSeasonsFor(Iterable<SeasonInfo> seasons) {
  final regular = seasons.where((s) => s.number > 0).toList();
  if (regular.isNotEmpty) {
    regular.sort((a, b) => a.number.compareTo(b.number));
    return regular;
  }
  final all = seasons.toList()..sort((a, b) => a.number.compareTo(b.number));
  return all;
}

int _seasonEpisodeCount(LibraryEntry entry, int seasonNumber) {
  for (final season in entry.seasons) {
    if (season.number == seasonNumber) return season.episodeCount;
  }
  return 0;
}

/// Whether an individual episode is ticked as watched.
bool isEpisodeWatched(LibraryEntry entry, int seasonNumber, int episodeNumber) {
  if (entry.mediaType != MediaType.tv ||
      entry.status != EntryStatus.watched ||
      episodeNumber <= 0) {
    return false;
  }
  if (!entry.hasExplicitSeasons) return true;
  if (entry.watchedSeasons!.contains(seasonNumber)) return true;
  final map = entry.watchedEpisodes;
  if (map != null && map.containsKey(seasonNumber)) {
    return map[seasonNumber]!.contains(episodeNumber);
  }
  if (entry.progressSeason == seasonNumber) {
    final count = _seasonEpisodeCount(entry, seasonNumber);
    final progress = entry.progressEpisode ?? 0;
    final limit = count > 0 ? count : progress;
    return episodeNumber >= 1 &&
        episodeNumber <= progress &&
        episodeNumber <= limit;
  }
  return false;
}

/// Watched episode numbers for [seasonNumber].
///
/// Whole-show watches and fully watched seasons return every episode of the
/// season. Partially watched seasons use [LibraryEntry.watchedEpisodes], or
/// the legacy linear cursor (`progressSeason` / `progressEpisode`) when no
/// per-episode map was stored yet.
Set<int> watchedEpisodesInSeason(
  LibraryEntry entry,
  int seasonNumber, {
  int? episodeCount,
}) {
  if (entry.mediaType != MediaType.tv || entry.status != EntryStatus.watched) {
    return <int>{};
  }
  final count = episodeCount ?? _seasonEpisodeCount(entry, seasonNumber);
  if (!entry.hasExplicitSeasons) {
    return _allEpisodes(count);
  }
  if (entry.watchedSeasons!.contains(seasonNumber)) {
    return _allEpisodes(count);
  }
  final map = entry.watchedEpisodes;
  Set<int> watched;
  if (map != null && map.containsKey(seasonNumber)) {
    watched = map[seasonNumber]!.where((e) => e > 0).toSet();
  } else {
    watched = <int>{};
    if (entry.progressSeason == seasonNumber) {
      final progress = entry.progressEpisode ?? 0;
      final limit = count > 0 ? count : progress;
      for (
        var episode = 1;
        episode <= progress && episode <= limit;
        episode++
      ) {
        watched.add(episode);
      }
    }
  }
  if (count > 0) watched.removeWhere((episode) => episode > count);
  return watched;
}

Set<int> _allEpisodes(int count) {
  if (count <= 0) return <int>{};
  return <int>{for (var episode = 1; episode <= count; episode++) episode};
}

/// How many episodes of the season are ticked (or all known episodes when the
/// season is fully/whole-show watched).
int watchedEpisodeCountInSeason(LibraryEntry entry, SeasonInfo season) {
  if (entry.mediaType != MediaType.tv || entry.status != EntryStatus.watched) {
    return 0;
  }
  if (!entry.hasExplicitSeasons ||
      entry.watchedSeasons!.contains(season.number)) {
    return season.episodeCount;
  }
  return watchedEpisodesInSeason(
    entry,
    season.number,
    episodeCount: season.episodeCount,
  ).length;
}

/// First episode in `1..episodeCount` that is not ticked, or null when the
/// episode count is unknown or every episode is watched.
int? firstUnwatchedEpisode(Set<int> watched, int episodeCount) {
  if (episodeCount <= 0) return null;
  for (var episode = 1; episode <= episodeCount; episode++) {
    if (!watched.contains(episode)) return episode;
  }
  return null;
}

/// The next unwatched episode across regular seasons, skipping completed
/// seasons. Returns null when everything in the known season list is watched.
EpisodePosition? nextUnwatchedEpisode(LibraryEntry entry) {
  if (entry.mediaType != MediaType.tv ||
      entry.status != EntryStatus.watched ||
      !entry.hasExplicitSeasons) {
    return null;
  }
  final seasons = entry.regularSeasons;
  for (final season in seasons) {
    if (entry.hasWatchedSeason(season.number)) continue;
    final watched = watchedEpisodesInSeason(
      entry,
      season.number,
      episodeCount: season.episodeCount,
    );
    final next = firstUnwatchedEpisode(watched, season.episodeCount);
    return (
      seasonNumber: season.number,
      episodeNumber: next ?? season.episodeCount + 1,
    );
  }
  return null;
}

/// Ticks or unticks a single episode. Whole-show watches are converted into
/// explicit season/episode state when an episode is unticked.
LibraryEntry toggleEpisodeWatched(
  LibraryEntry entry, {
  required List<SeasonInfo> seasons,
  required int seasonNumber,
  required int episodeNumber,
  bool? watched,
  DateTime? now,
}) {
  if (entry.mediaType != MediaType.tv || episodeNumber <= 0) return entry;
  final regular = _regularList(entry, seasons);
  final season = _seasonFor(regular, seasonNumber);
  if (season == null) return entry;
  final current = isEpisodeWatched(entry, seasonNumber, episodeNumber);
  final desired = watched ?? !current;
  if (desired == current) return entry;

  final state = _stateFromEntry(entry, regular);
  final full = state.full;
  final partial = state.partial;
  final count = season.episodeCount;

  if (desired) {
    full.remove(seasonNumber);
    final set = partial.putIfAbsent(seasonNumber, () => <int>{});
    set.add(episodeNumber);
    if (count > 0) {
      set.removeWhere((episode) => episode < 1 || episode > count);
      if (_coversSeason(set, count)) {
        full.add(seasonNumber);
        partial.remove(seasonNumber);
      }
    }
  } else {
    if (full.contains(seasonNumber)) {
      full.remove(seasonNumber);
      if (count > 0) {
        final rest = <int>{
          for (var episode = 1; episode <= count; episode++)
            if (episode != episodeNumber) episode,
        };
        if (rest.isNotEmpty) {
          partial[seasonNumber] = rest;
        } else {
          partial.remove(seasonNumber);
        }
      } else {
        partial.remove(seasonNumber);
      }
    } else {
      final set = partial[seasonNumber];
      if (set != null) {
        set.remove(episodeNumber);
        if (set.isEmpty) partial.remove(seasonNumber);
      }
    }
  }

  return _withState(
    entry,
    seasons: regular,
    full: full,
    partial: partial,
    now: now,
  );
}

/// Ticks or unticks a whole season. Unticking clears any episode-level
/// progress in that season.
LibraryEntry toggleSeasonWatched(
  LibraryEntry entry, {
  required List<SeasonInfo> seasons,
  required int seasonNumber,
  required bool watched,
  DateTime? now,
}) {
  if (entry.mediaType != MediaType.tv) return entry;
  final regular = _regularList(entry, seasons);
  if (!regular.any((s) => s.number == seasonNumber)) return entry;
  final current = entry.hasWatchedSeason(seasonNumber);
  if (watched == current) return entry;

  final state = _stateFromEntry(entry, regular);
  final full = state.full;
  final partial = state.partial;
  if (watched) {
    full.add(seasonNumber);
    partial.remove(seasonNumber);
  } else {
    full.remove(seasonNumber);
    partial.remove(seasonNumber);
  }
  return _withState(
    entry,
    seasons: regular,
    full: full,
    partial: partial,
    now: now,
  );
}

List<SeasonInfo> _regularList(LibraryEntry entry, List<SeasonInfo> seasons) {
  final regular = seasons.where((s) => s.number > 0).toList()
    ..sort((a, b) => a.number.compareTo(b.number));
  if (regular.isNotEmpty) return regular;
  return entry.regularSeasons;
}

SeasonInfo? _seasonFor(List<SeasonInfo> seasons, int seasonNumber) {
  for (final season in seasons) {
    if (season.number == seasonNumber) return season;
  }
  return null;
}

bool _coversSeason(Set<int> watched, int episodeCount) {
  if (episodeCount <= 0) return false;
  for (var episode = 1; episode <= episodeCount; episode++) {
    if (!watched.contains(episode)) return false;
  }
  return true;
}

({Set<int> full, Map<int, Set<int>> partial}) _stateFromEntry(
  LibraryEntry entry,
  List<SeasonInfo> seasons,
) {
  final full = <int>{};
  final partial = <int, Set<int>>{};
  if (!entry.hasExplicitSeasons) {
    full.addAll(seasons.map((s) => s.number));
    return (full: full, partial: partial);
  }
  final watchedSeasons = (entry.watchedSeasons ?? const <int>[]).toSet();
  for (final season in seasons) {
    if (watchedSeasons.contains(season.number)) {
      full.add(season.number);
      continue;
    }
    final watched = watchedEpisodesInSeason(
      entry,
      season.number,
      episodeCount: season.episodeCount,
    );
    if (watched.isEmpty) continue;
    if (season.episodeCount > 0 &&
        _coversSeason(watched, season.episodeCount)) {
      full.add(season.number);
    } else {
      partial[season.number] = watched;
    }
  }
  return (full: full, partial: partial);
}

LibraryEntry _withState(
  LibraryEntry entry, {
  required List<SeasonInfo> seasons,
  required Set<int> full,
  required Map<int, Set<int>> partial,
  DateTime? now,
}) {
  final timestamp = now ?? DateTime.now();
  final regularNumbers = seasons.map((s) => s.number).toList()..sort();
  final fullSorted = full.where(regularNumbers.contains).toList()..sort();
  final partialSorted = <int, List<int>>{};
  for (final season in seasons) {
    final set = partial[season.number];
    if (set == null || set.isEmpty) continue;
    final episodes = set.toList()..sort();
    partialSorted[season.number] = episodes;
  }
  final allRegularWatched =
      regularNumbers.isNotEmpty &&
      regularNumbers.every(fullSorted.contains) &&
      partialSorted.isEmpty;

  if (allRegularWatched) {
    if (entry.nextEpisode != null) {
      // Stay explicit so a newly announced season is not swallowed by the
      // whole-show shortcut.
      return entry.copyWith(
        watchedSeasons: fullSorted,
        watchedEpisodes: null,
        clearWatchedEpisodes: true,
        clearProgress: true,
        updatedAt: timestamp,
      );
    }
    return entry.copyWith(
      clearWatchedSeasons: true,
      clearWatchedEpisodes: true,
      clearProgress: true,
      updatedAt: timestamp,
    );
  }

  final episodesMap = partialSorted.isEmpty ? null : partialSorted;
  var nextEntry = entry.copyWith(
    watchedSeasons: fullSorted,
    watchedEpisodes: episodesMap,
    clearWatchedEpisodes: episodesMap == null,
    updatedAt: timestamp,
  );

  if (entry.progressSeason != null) {
    final nextSeason = seasons.firstWhere(
      (season) => !fullSorted.contains(season.number),
      orElse: () => const SeasonInfo(number: 0),
    );
    if (nextSeason.number == 0) {
      nextEntry = nextEntry.copyWith(clearProgress: true);
    } else {
      final watched = partialSorted[nextSeason.number]?.length ?? 0;
      nextEntry = nextEntry.copyWith(
        progressSeason: nextSeason.number,
        progressEpisode: watched,
      );
    }
  }
  return nextEntry;
}
