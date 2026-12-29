import 'dart:math';

import 'models.dart';
import 'tonight_pick.dart';
import 'up_next.dart';

/// Which home-screen widget suggestion is being shown.
enum HomeWidgetKind { nextEpisode, tonightPick, randomWatchlist, comingSoon }

/// One suggestion stored on the Android side for the home-screen widget.
class HomeWidgetSuggestion {
  const HomeWidgetSuggestion({
    required this.kind,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.mediaType,
    required this.tmdbId,
    this.posterPath,
    this.releaseYear,
  });

  final HomeWidgetKind kind;
  final String eyebrow;
  final String title;
  final String subtitle;
  final MediaType mediaType;
  final int tmdbId;
  final String? posterPath;
  final int? releaseYear;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'kind': kind.name,
    'eyebrow': eyebrow,
    'title': title,
    'subtitle': subtitle,
    'mediaType': mediaType.key,
    'tmdbId': tmdbId,
    'posterPath': posterPath,
    'releaseYear': releaseYear,
  };
}

/// Everything the Android home-screen widget may display. All three candidate
/// cards are computed together so switching the widget's mode works instantly
/// offline without waiting for the Flutter app to reopen.
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.updatedAt,
    this.nextEpisode,
    this.tonightPick,
    this.randomWatchlist,
    this.comingSoon,
  });

  final DateTime updatedAt;
  final HomeWidgetSuggestion? nextEpisode;
  final HomeWidgetSuggestion? tonightPick;
  final HomeWidgetSuggestion? randomWatchlist;
  final HomeWidgetSuggestion? comingSoon;

  bool get isEmpty =>
      nextEpisode == null &&
      tonightPick == null &&
      randomWatchlist == null &&
      comingSoon == null;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'nextEpisode': nextEpisode?.toJson(),
    'tonightPick': tonightPick?.toJson(),
    'randomWatchlist': randomWatchlist?.toJson(),
    'comingSoon': comingSoon?.toJson(),
  };
}

/// Builds the widget payload from the current library.
///
/// - Next episode: first Continue watching item, preferring one ready to
///   watch right now (the same order as Up Next).
/// - Tonight's Pick: the Up Next default wildcard (90 minutes, Watch soon queue
///   first, then the wider watchlist).
/// - Random watchlist pick: any wanted title, avoiding Tonight's Pick when
///   there is more than one choice so the two widget modes feel distinct.
/// - Coming soon: the first item in the Up Next release radar.
HomeWidgetSnapshot buildHomeWidgetSnapshot(
  Iterable<LibraryEntry> entries, {
  DateTime? now,
  Random? random,
}) {
  final current = now ?? DateTime.now();
  final list = entries.toList(growable: false);
  final rng = random ?? Random();

  final nextEpisode = _nextEpisodeSuggestion(list, current);
  final tonight = pickTonight(
    list,
    mood: TonightMood.any,
    availableMinutes: 90,
    random: rng,
  );
  final tonightSuggestion = tonight == null
      ? null
      : HomeWidgetSuggestion(
          kind: HomeWidgetKind.tonightPick,
          eyebrow: 'Tonight’s Pick',
          title: tonight.entry.title,
          subtitle: tonight.reason,
          mediaType: tonight.entry.mediaType,
          tmdbId: tonight.entry.tmdbId,
          posterPath: tonight.entry.posterPath,
          releaseYear: tonight.entry.releaseYear,
        );

  final randomSuggestion = _randomWatchlistSuggestion(
    list,
    rng,
    excludeKey: tonight?.entry.key,
  );

  final comingSoonSuggestion = _comingSoonSuggestion(list, current);

  return HomeWidgetSnapshot(
    updatedAt: current,
    nextEpisode: nextEpisode,
    tonightPick: tonightSuggestion,
    randomWatchlist: randomSuggestion,
    comingSoon: comingSoonSuggestion,
  );
}

HomeWidgetSuggestion? _comingSoonSuggestion(
  List<LibraryEntry> entries,
  DateTime now,
) {
  final items = buildComingSoon(entries, now: now);
  if (items.isEmpty) return null;
  final item = items.first;
  final entry = item.entry;
  final bucket = comingSoonBucket(item, now: now);
  final dateLabel = item.date == null
      ? null
      : upNextDateLabel(item.airDate, now: now);
  final parts = <String>[
    item.label,
    if (item.detail != null && item.detail!.trim().isNotEmpty)
      item.detail!.trim(),
    if (item.episodeName != null && item.episodeName!.trim().isNotEmpty)
      item.episodeName!.trim(),
    if (dateLabel != null && dateLabel.trim().isNotEmpty) dateLabel.trim(),
  ];
  final eyebrow = switch (bucket) {
    ComingSoonBucket.outNow => 'Out now',
    ComingSoonBucket.thisWeek => 'This week',
    ComingSoonBucket.later || ComingSoonBucket.tba => 'Coming soon',
  };
  return HomeWidgetSuggestion(
    kind: HomeWidgetKind.comingSoon,
    eyebrow: eyebrow,
    title: entry.title,
    subtitle: parts.join(' · '),
    mediaType: entry.mediaType,
    tmdbId: entry.tmdbId,
    posterPath: entry.posterPath,
    releaseYear: entry.releaseYear,
  );
}

HomeWidgetSuggestion? _nextEpisodeSuggestion(
  List<LibraryEntry> entries,
  DateTime now,
) {
  final items = buildContinueWatching(entries, now: now);
  if (items.isEmpty) return null;
  final item = items.first;
  final entry = item.entry;
  final code = item.seasonEpisodeCode ?? item.nextEpisode?.codeLabel;
  final parts = <String>[
    if (code != null && code.isNotEmpty) code,
    if (item.episodeTitle != null) item.episodeTitle!,
    if (item.nextAirDate != null) upNextDateLabel(item.nextAirDate, now: now),
  ];
  final subtitle = parts.isNotEmpty
      ? parts.join(' · ')
      : item.canAdvance
      ? 'Ready in Up Next'
      : 'Waiting for the next episode';
  return HomeWidgetSuggestion(
    kind: HomeWidgetKind.nextEpisode,
    eyebrow: 'Next episode',
    title: entry.title,
    subtitle: subtitle,
    mediaType: entry.mediaType,
    tmdbId: entry.tmdbId,
    posterPath: entry.posterPath,
    releaseYear: entry.releaseYear,
  );
}

HomeWidgetSuggestion? _randomWatchlistSuggestion(
  List<LibraryEntry> entries,
  Random random, {
  String? excludeKey,
}) {
  final watchlist = entries
      .where((entry) => entry.status == EntryStatus.want)
      .toList(growable: false);
  if (watchlist.isEmpty) return null;
  var pool = watchlist;
  if (excludeKey != null && pool.length > 1) {
    final without = pool
        .where((entry) => entry.key != excludeKey)
        .toList(growable: false);
    if (without.isNotEmpty) pool = without;
  }
  final chosen = pool[random.nextInt(pool.length)];
  final meta = <String>[
    if (chosen.releaseYear != null) '${chosen.releaseYear}',
    chosen.mediaType == MediaType.tv ? 'TV' : 'Movie',
    ...chosen.genres.take(2),
    if (chosen.runtime != null && chosen.runtime! > 0)
      chosen.mediaType == MediaType.tv
          ? '${chosen.runtime}m episodes'
          : '${chosen.runtime}m',
  ];
  return HomeWidgetSuggestion(
    kind: HomeWidgetKind.randomWatchlist,
    eyebrow: 'From your watchlist',
    title: chosen.title,
    subtitle: meta.isEmpty ? 'On your watchlist' : meta.join(' · '),
    mediaType: chosen.mediaType,
    tmdbId: chosen.tmdbId,
    posterPath: chosen.posterPath,
    releaseYear: chosen.releaseYear,
  );
}
