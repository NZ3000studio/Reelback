import 'models.dart';

/// The "Watch soon" queue is intentionally tiny: at most three titles.
const int watchSoonLimit = 3;

/// How far back a release still counts as "Out now" on the release radar.
const int comingSoonOutNowDays = 30;

const List<String> _monthNames = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _monthLongNames = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

DateTime upNextDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime? parseUpNextDate(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.length < 10) return null;
  final parsed = DateTime.tryParse(trimmed.substring(0, 10));
  if (parsed == null) return null;
  return DateTime(parsed.year, parsed.month, parsed.day);
}

/// Human countdown / date label used by Up Next cards.
String upNextDateLabel(String? raw, {DateTime? now, String tba = 'Date TBA'}) {
  final date = parseUpNextDate(raw);
  if (date == null) return tba;
  final today = upNextDay(now ?? DateTime.now());
  final diff = date.difference(today).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  if (diff > 1 && diff <= 7) return 'In $diff days';
  final short = '${_monthNames[date.month - 1]} ${date.day}';
  return date.year == today.year ? short : '$short, ${date.year}';
}

String upNextMonthLabel(DateTime date) =>
    '${_monthLongNames[date.month - 1]} ${date.year}';

/// One TV show in progress (or caught up and waiting for the next episode).
class ContinueWatchingItem {
  const ContinueWatchingItem({
    required this.entry,
    required this.season,
    required this.watchedInSeason,
    required this.seasonEpisodeCount,
    required this.availableEpisodes,
    required this.nextEpisodeNumber,
    required this.nextEpisode,
    required this.nextAirDate,
    required this.caughtUp,
    required this.waiting,
  });

  final LibraryEntry entry;

  /// Target season being watched. Null when caught up between seasons.
  final SeasonInfo? season;
  final int watchedInSeason;
  final int seasonEpisodeCount;

  /// Episodes of [season] that have aired by "today".
  final int availableEpisodes;
  final int? nextEpisodeNumber;
  final EpisodeInfo? nextEpisode;
  final String? nextAirDate;
  final bool caughtUp;

  /// Waiting for the next episode/season to air.
  final bool waiting;

  bool get canAdvance =>
      !caughtUp &&
      !waiting &&
      season != null &&
      seasonEpisodeCount > 0 &&
      (nextEpisodeNumber ?? 0) > 0;

  double get progressFraction {
    if (caughtUp) return 1;
    if (seasonEpisodeCount <= 0) return 0;
    return (watchedInSeason / seasonEpisodeCount).clamp(0.0, 1.0);
  }

  String? get episodeTitle {
    final name = nextEpisode?.name.trim() ?? '';
    return name.isEmpty ? null : name;
  }

  String? get seasonEpisodeCode {
    final s = season?.number;
    final e = nextEpisodeNumber;
    if (s == null || e == null) return null;
    return 'S$s E$e';
  }
}

/// Finds the next thing to watch for a TV show that has explicit seasons.
///
/// The show appears while a season is partially watched, while waiting for
/// episodes to air, and while caught up between seasons when TMDB knows the
/// next episode. Finished shows disappear automatically.
ContinueWatchingItem? continueWatchingFor(LibraryEntry entry, {DateTime? now}) {
  if (entry.status != EntryStatus.watched || entry.mediaType != MediaType.tv) {
    return null;
  }
  final seasons = entry.regularSeasons;
  if (seasons.isEmpty) return null;
  // Null watchedSeasons means "whole show watched" and stays that way.
  if (!entry.hasExplicitSeasons) return null;

  final today = upNextDay(now ?? DateTime.now());
  final watched = (entry.watchedSeasons ?? const <int>[]).toSet();
  final missing =
      seasons.where((season) => !watched.contains(season.number)).toList()
        ..sort((a, b) => a.number.compareTo(b.number));

  if (missing.isEmpty) {
    final next = entry.nextEpisode;
    if (next == null) return null;
    return ContinueWatchingItem(
      entry: entry,
      season: null,
      watchedInSeason: 0,
      seasonEpisodeCount: 0,
      availableEpisodes: 0,
      nextEpisodeNumber: next.episodeNumber,
      nextEpisode: next,
      nextAirDate: next.airDate,
      caughtUp: true,
      waiting: false,
    );
  }

  // An unfinished show is only "Continue watching" once the user explicitly
  // starts tracking it (progress set). Every old show with an unticked season
  // otherwise floods the hub; those still surface in Coming soon when dates
  // are known or on the title page.
  if (entry.progressSeason == null) return null;

  final season = missing.first;
  final count = season.episodeCount;
  final rawProgress = entry.progressSeason == season.number
      ? entry.progressEpisode ?? 0
      : 0;
  final progress = count > 0 ? rawProgress.clamp(0, count) : rawProgress;
  final available = _airedEpisodes(entry, season, today);
  final nextNumber = progress + 1;

  EpisodeInfo? nextEpisode;
  final tmdbNext = entry.nextEpisode;
  if (tmdbNext != null &&
      tmdbNext.seasonNumber == season.number &&
      tmdbNext.episodeNumber == nextNumber) {
    nextEpisode = tmdbNext;
  }

  final waiting = count <= 0 || nextNumber > available;
  String? nextAirDate;
  if (waiting) {
    if (nextEpisode?.airDate != null) {
      nextAirDate = nextEpisode!.airDate;
    } else if (progress == 0) {
      nextAirDate = season.airDate;
    }
  }

  return ContinueWatchingItem(
    entry: entry,
    season: season,
    watchedInSeason: progress,
    seasonEpisodeCount: count,
    availableEpisodes: available,
    nextEpisodeNumber: nextNumber,
    nextEpisode: nextEpisode,
    nextAirDate: nextAirDate,
    caughtUp: false,
    waiting: waiting,
  );
}

int _airedEpisodes(LibraryEntry entry, SeasonInfo season, DateTime today) {
  final count = season.episodeCount;
  if (count <= 0) return 0;
  final seasonStart = parseUpNextDate(season.airDate);
  if (seasonStart != null && seasonStart.isAfter(today)) return 0;

  var available = count;
  final last = entry.lastEpisode;
  if (last != null) {
    if (last.seasonNumber > season.number) {
      available = count;
    } else if (last.seasonNumber == season.number) {
      available = last.episodeNumber;
    } else {
      available = 0;
    }
  }

  final next = entry.nextEpisode;
  if (next != null && next.seasonNumber == season.number) {
    final nextDate = parseUpNextDate(next.airDate);
    final aired = nextDate == null || !nextDate.isAfter(today);
    if (aired) {
      if (next.episodeNumber > available) available = next.episodeNumber;
    } else {
      final before = next.episodeNumber - 1;
      if (before < available) available = before;
    }
  }

  if (available < 0) return 0;
  if (available > count) return count;
  return available;
}

/// Advances a show to its next episode (or marks the season complete).
/// Returns null when there is nothing available to mark watched yet.
LibraryEntry? advanceContinueWatching(LibraryEntry entry, {DateTime? now}) {
  final timestamp = now ?? DateTime.now();
  final item = continueWatchingFor(entry, now: timestamp);
  if (item == null || item.season == null || !item.canAdvance) return null;

  final season = item.season!;
  final next = item.watchedInSeason + 1;
  if (next < season.episodeCount) {
    return entry.copyWith(
      progressSeason: season.number,
      progressEpisode: next,
      updatedAt: timestamp,
    );
  }

  final watched = <int>{
    ...(entry.watchedSeasons ?? const <int>[]),
    season.number,
  }.toList()..sort();
  final allRegular = entry.regularSeasons.every(
    (item) => watched.contains(item.number),
  );
  final List<int>? nextWatched;
  if (allRegular) {
    // If another episode/season is already announced, stay explicit so the
    // new season is not swallowed by the "whole show watched" shortcut.
    nextWatched = entry.nextEpisode != null ? watched : null;
  } else {
    nextWatched = watched;
  }

  return entry.copyWith(
    watchedSeasons: nextWatched,
    clearWatchedSeasons: nextWatched == null,
    clearProgress: true,
    updatedAt: timestamp,
  );
}

/// Begins tracking a watched TV show in Continue watching at its next unticked
/// season (episode 0). Returns null when there is no next season/episode or
/// the show is whole-show watched.
LibraryEntry? startContinueWatching(LibraryEntry entry, {DateTime? now}) {
  if (entry.status != EntryStatus.watched ||
      entry.mediaType != MediaType.tv ||
      !entry.hasExplicitSeasons) {
    return null;
  }
  final seasons = entry.regularSeasons;
  if (seasons.isEmpty) return null;
  final watched = (entry.watchedSeasons ?? const <int>[]).toSet();
  final missing =
      seasons.where((season) => !watched.contains(season.number)).toList()
        ..sort((a, b) => a.number.compareTo(b.number));
  final next = entry.nextEpisode;
  final int seasonNumber;
  if (missing.isNotEmpty) {
    seasonNumber = missing.first.number;
  } else if (next != null) {
    seasonNumber = next.seasonNumber;
  } else {
    return null;
  }
  return entry.copyWith(
    progressSeason: seasonNumber,
    progressEpisode: 0,
    updatedAt: now ?? DateTime.now(),
  );
}

/// Stops tracking a show in Continue watching without touching watched
/// seasons or the show's watched status.
LibraryEntry stopContinueWatching(LibraryEntry entry, {DateTime? now}) {
  return entry.copyWith(clearProgress: true, updatedAt: now ?? DateTime.now());
}

/// All in-progress shows, actionable first, then by next air date.
List<ContinueWatchingItem> buildContinueWatching(
  Iterable<LibraryEntry> entries, {
  DateTime? now,
}) {
  final items = <ContinueWatchingItem>[];
  for (final entry in entries) {
    final item = continueWatchingFor(entry, now: now);
    if (item != null) items.add(item);
  }
  items.sort((a, b) {
    if (a.canAdvance != b.canAdvance) return a.canAdvance ? -1 : 1;
    final aDate = parseUpNextDate(a.nextAirDate);
    final bDate = parseUpNextDate(b.nextAirDate);
    if (aDate != null && bDate != null) {
      final byDate = aDate.compareTo(bDate);
      if (byDate != 0) return byDate;
    } else if (aDate != null) {
      return -1;
    } else if (bDate != null) {
      return 1;
    }
    return a.entry.title.compareTo(b.entry.title);
  });
  return items;
}

/// The pinned "Watch soon" queue in rank order.
List<LibraryEntry> watchSoonEntries(Iterable<LibraryEntry> entries) {
  final list = entries
      .where(
        (entry) =>
            entry.status == EntryStatus.want && entry.watchSoonRank != null,
      )
      .toList();
  list.sort((a, b) {
    final byRank = a.watchSoonRank!.compareTo(b.watchSoonRank!);
    if (byRank != 0) return byRank;
    return a.title.compareTo(b.title);
  });
  return list.take(watchSoonLimit).toList();
}

/// A few watchlist titles to suggest when "Watch soon" is empty.
List<LibraryEntry> watchSoonSuggestions(
  Iterable<LibraryEntry> entries, {
  int limit = watchSoonLimit,
}) {
  final pinned = watchSoonEntries(entries).map((entry) => entry.key).toSet();
  final candidates = entries
      .where(
        (entry) =>
            entry.status == EntryStatus.want &&
            entry.watchSoonRank == null &&
            !pinned.contains(entry.key),
      )
      .take(limit)
      .toList();
  return candidates;
}

enum ComingSoonKind { movie, show, season, episode }

enum ComingSoonBucket { outNow, thisWeek, later, tba }

/// One personal release-radar entry (new movie, series premiere, new season
/// or new episode).
class ComingSoonItem {
  const ComingSoonItem({
    required this.entry,
    required this.kind,
    required this.label,
    this.detail,
    this.episodeName,
    this.airDate,
    this.date,
  });

  final LibraryEntry entry;
  final ComingSoonKind kind;

  /// `New movie`, `Series premiere`, `New season`, `New episode`.
  final String label;
  final String? detail;
  final String? episodeName;
  final String? airDate;
  final DateTime? date;
}

/// Release radar: upcoming (and just-released) titles the user saved or is
/// watching, grouped into Out now / This week / Later / Date TBA.
List<ComingSoonItem> buildComingSoon(
  Iterable<LibraryEntry> entries, {
  DateTime? now,
  Set<String> excludeKeys = const <String>{},
}) {
  final today = upNextDay(now ?? DateTime.now());
  final windowStart = today.subtract(
    const Duration(days: comingSoonOutNowDays),
  );
  final items = <ComingSoonItem>[];

  bool inWindow(DateTime date) => !date.isBefore(windowStart);

  for (final entry in entries) {
    if (excludeKeys.contains(entry.key)) continue;
    if (entry.status != EntryStatus.want &&
        entry.status != EntryStatus.watched) {
      continue;
    }

    ComingSoonItem? item;

    if (entry.mediaType == MediaType.tv) {
      final next = entry.nextEpisode;
      if (next != null) {
        final date = parseUpNextDate(next.airDate);
        if (date != null && inWindow(date)) {
          final isSeriesPremiere =
              entry.status == EntryStatus.want &&
              next.seasonNumber == 1 &&
              next.episodeNumber == 1;
          final isNewSeason = next.episodeNumber == 1 && next.seasonNumber > 1;
          item = ComingSoonItem(
            entry: entry,
            kind: isSeriesPremiere
                ? ComingSoonKind.show
                : isNewSeason
                ? ComingSoonKind.season
                : ComingSoonKind.episode,
            label: isSeriesPremiere
                ? 'Series premiere'
                : isNewSeason
                ? 'New season'
                : 'New episode',
            detail: next.codeLabel,
            episodeName: next.name.trim().isEmpty ? null : next.name.trim(),
            airDate: next.airDate,
            date: date,
          );
        }
      }

      if (item == null && entry.status == EntryStatus.watched) {
        final watched = entry.watchedSeasons;
        if (watched != null) {
          final missing =
              entry.regularSeasons
                  .where((season) => !watched.contains(season.number))
                  .toList()
                ..sort((a, b) => a.number.compareTo(b.number));
          if (missing.isNotEmpty) {
            final season = missing.first;
            final date = parseUpNextDate(season.airDate);
            if (date != null && inWindow(date)) {
              item = ComingSoonItem(
                entry: entry,
                kind: ComingSoonKind.season,
                label: 'New season',
                detail: 'Season ${season.number}',
                airDate: season.airDate,
                date: date,
              );
            }
          }
        }
      }
    }

    if (item == null && entry.status == EntryStatus.want) {
      final date = parseUpNextDate(entry.releaseDate);
      final isMovie = entry.mediaType == MediaType.movie;
      if (date != null && inWindow(date)) {
        item = ComingSoonItem(
          entry: entry,
          kind: isMovie ? ComingSoonKind.movie : ComingSoonKind.show,
          label: isMovie ? 'New movie' : 'Series premiere',
          airDate: entry.releaseDate,
          date: date,
        );
      } else if (date == null && _isUpcomingWithoutDate(entry, today.year)) {
        item = ComingSoonItem(
          entry: entry,
          kind: isMovie ? ComingSoonKind.movie : ComingSoonKind.show,
          label: isMovie ? 'New movie' : 'Series premiere',
        );
      }
    }

    if (item != null) items.add(item);
  }

  int bucketRank(ComingSoonItem item) {
    return switch (comingSoonBucket(item, now: today)) {
      ComingSoonBucket.outNow => 0,
      ComingSoonBucket.thisWeek => 1,
      ComingSoonBucket.later => 2,
      ComingSoonBucket.tba => 3,
    };
  }

  items.sort((a, b) {
    final byBucket = bucketRank(a).compareTo(bucketRank(b));
    if (byBucket != 0) return byBucket;
    if (a.date != null && b.date != null) {
      final byDate = a.date!.compareTo(b.date!);
      if (byDate != 0) {
        // Out now: newest release first. Upcoming: soonest first.
        return bucketRank(a) == 0 ? -byDate : byDate;
      }
    } else if (a.date != null) {
      return bucketRank(a) == 3 ? -1 : -1;
    } else if (b.date != null) {
      return 1;
    }
    return a.entry.title.compareTo(b.entry.title);
  });
  return items;
}

bool _isUpcomingWithoutDate(LibraryEntry entry, int currentYear) {
  if (entry.releaseYear != null && entry.releaseYear! >= currentYear) {
    return true;
  }
  // Shows explicitly announced as coming but without a date yet are still
  // honestly shown as TBA (never invented dates).
  final status = entry.showStatus?.toLowerCase();
  return entry.mediaType == MediaType.tv &&
      (status == 'planned' || status == 'in production') &&
      (entry.releaseYear == null || entry.releaseYear! >= currentYear);
}

ComingSoonBucket comingSoonBucket(ComingSoonItem item, {DateTime? now}) {
  final date = item.date;
  if (date == null) return ComingSoonBucket.tba;
  final today = upNextDay(now ?? DateTime.now());
  final day = upNextDay(date);
  if (!day.isAfter(today)) return ComingSoonBucket.outNow;
  if (day.difference(today).inDays <= 7) return ComingSoonBucket.thisWeek;
  return ComingSoonBucket.later;
}
