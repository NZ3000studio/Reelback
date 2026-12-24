import 'dart:math';

import 'models.dart';

/// Moods offered by Tonight's Pick. Each maps to a set of TMDB genre names.
enum TonightMood {
  any,
  light,
  laugh,
  intense,
  think,
  epic,
  cozy,
  scary,
  romantic,
  family;

  String get key => name;

  String get label => switch (this) {
    TonightMood.any => 'Surprise me',
    TonightMood.light => 'Light & fun',
    TonightMood.laugh => 'Make me laugh',
    TonightMood.intense => 'Intense',
    TonightMood.think => 'Something to think about',
    TonightMood.epic => 'Epic adventure',
    TonightMood.cozy => 'Cozy comfort',
    TonightMood.scary => 'Scary',
    TonightMood.romantic => 'Romantic',
    TonightMood.family => 'Family night',
  };

  String get shortLabel => switch (this) {
    TonightMood.any => 'Any mood',
    TonightMood.light => 'Light',
    TonightMood.laugh => 'Funny',
    TonightMood.intense => 'Intense',
    TonightMood.think => 'Thoughtful',
    TonightMood.epic => 'Epic',
    TonightMood.cozy => 'Cozy',
    TonightMood.scary => 'Scary',
    TonightMood.romantic => 'Romantic',
    TonightMood.family => 'Family',
  };

  /// TMDB genre names that fit this mood (matched case-insensitively).
  List<String> get genreNames => switch (this) {
    TonightMood.any => const <String>[],
    TonightMood.light => const <String>[
      'Comedy',
      'Family',
      'Animation',
      'Music',
      'Romance',
    ],
    TonightMood.laugh => const <String>['Comedy'],
    TonightMood.intense => const <String>[
      'Action',
      'Thriller',
      'Crime',
      'War',
      'Horror',
    ],
    TonightMood.think => const <String>[
      'Documentary',
      'Mystery',
      'Drama',
      'History',
    ],
    TonightMood.epic => const <String>[
      'Adventure',
      'Fantasy',
      'Science Fiction',
      'Action',
      'War',
    ],
    TonightMood.cozy => const <String>[
      'Comedy',
      'Family',
      'Animation',
      'Romance',
      'Music',
    ],
    TonightMood.scary => const <String>['Horror', 'Thriller', 'Mystery'],
    TonightMood.romantic => const <String>['Romance', 'Drama'],
    TonightMood.family => const <String>[
      'Animation',
      'Family',
      'Adventure',
      'Comedy',
    ],
  };
}

/// Available time slots shown on Up Next.
const List<int> tonightTimeOptions = <int>[30, 60, 90, 120, 180];

String tonightTimeLabel(int minutes) {
  if (minutes < 60) return '${minutes}m';
  if (minutes % 60 == 0) return '${minutes ~/ 60}h';
  return '${minutes ~/ 60}h ${minutes % 60}m';
}

/// A suggested title for tonight.
class TonightSuggestion {
  const TonightSuggestion({
    required this.entry,
    required this.mood,
    required this.availableMinutes,
    required this.fitsTime,
    required this.matchesMood,
    required this.reason,
  });

  final LibraryEntry entry;
  final TonightMood mood;
  final int availableMinutes;

  /// Whether the runtime (per episode for TV) fits the chosen time.
  final bool fitsTime;

  /// Whether at least one genre fits the chosen mood.
  final bool matchesMood;

  /// Short human explanation shown under the title.
  final String reason;

  int? get runtime => entry.runtime;
}

/// Picks one watchlist title for a mood and available time.
///
/// Priority: mood match + time fit, then mood match, then time fit, then any
/// watchlist title. [excludeKeys] lets "Another idea" avoid repeats. The
/// [random] source is injectable so tests are deterministic.
TonightSuggestion? pickTonight(
  Iterable<LibraryEntry> entries, {
  required TonightMood mood,
  required int availableMinutes,
  Set<String> excludeKeys = const <String>{},
  Random? random,
}) {
  final watchlist = entries
      .where((entry) => entry.status == EntryStatus.want)
      .toList(growable: false);
  if (watchlist.isEmpty) return null;

  final fresh = watchlist
      .where((entry) => !excludeKeys.contains(entry.key))
      .toList(growable: false);
  final pool = fresh.isEmpty ? watchlist : fresh;

  final wantedGenres = mood.genreNames
      .map((genre) => genre.toLowerCase())
      .toSet();

  int moodMatches(LibraryEntry entry) {
    if (mood == TonightMood.any) return 0;
    return entry.genres
        .where((genre) => wantedGenres.contains(genre.toLowerCase()))
        .length;
  }

  bool fits(LibraryEntry entry) {
    final runtime = entry.runtime;
    if (runtime == null || runtime <= 0) return true;
    return runtime <= availableMinutes;
  }

  double score(LibraryEntry entry) {
    final matches = moodMatches(entry);
    final moodScore = mood == TonightMood.any ? 0.0 : matches * 2.0;
    final timeBonus = fits(entry) ? 0.5 : 0.0;
    final ratingBonus = (entry.rating ?? 0) / 5.0;
    final lovedBonus = entry.loved ? 0.5 : 0.0;
    final runtime = entry.runtime ?? 0;
    // Slight preference for closer fits when time is tight.
    final tightBonus = runtime > 0 && runtime <= availableMinutes
        ? (runtime / availableMinutes) * 0.25
        : 0.0;
    // The tiny "Watch soon" queue is the user's explicit tonight shortlist.
    final queueRank = entry.watchSoonRank;
    final queueBonus = queueRank == null
        ? 0.0
        : 1000.0 - queueRank.clamp(0, 2) * 10.0;
    return moodScore +
        timeBonus +
        ratingBonus +
        lovedBonus +
        tightBonus +
        queueBonus;
  }

  bool hasMoodMatch(LibraryEntry entry) => moodMatches(entry) > 0;

  List<LibraryEntry> tier;
  if (mood == TonightMood.any) {
    final fit = pool.where(fits).toList();
    tier = fit.isNotEmpty ? fit : pool;
  } else {
    final both = pool
        .where((entry) => hasMoodMatch(entry) && fits(entry))
        .toList();
    final moodOnly = pool.where(hasMoodMatch).toList();
    final timeOnly = pool.where(fits).toList();
    if (both.isNotEmpty) {
      tier = both;
    } else if (moodOnly.isNotEmpty) {
      tier = moodOnly;
    } else if (timeOnly.isNotEmpty) {
      tier = timeOnly;
    } else {
      tier = pool;
    }
  }

  final scored = tier.map((entry) => (entry, score(entry))).toList()
    ..sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      if (byScore != 0) return byScore;
      return a.$1.title.compareTo(b.$1.title);
    });
  final bestScore = scored.first.$2;
  final top = scored
      .where((item) => (bestScore - item.$2).abs() < 0.0001)
      .map((item) => item.$1)
      .toList();
  final rng = random ?? Random();
  final chosen = top.length == 1 ? top.single : top[rng.nextInt(top.length)];

  final fitsTime = fits(chosen);
  final matched = chosen.genres.where(
    (genre) => wantedGenres.contains(genre.toLowerCase()),
  );
  final matchesMood = hasMoodMatch(chosen);
  final runtime = chosen.runtime;

  final parts = <String>[];
  if (chosen.watchSoonRank != null) {
    parts.add('From your Watch soon queue');
  }
  if (runtime != null && runtime > 0) {
    final lengthLabel = chosen.mediaType == MediaType.tv
        ? '${runtime}m episodes'
        : '${runtime}m';
    if (fitsTime) {
      parts.add(
        'Fits your ${tonightTimeLabel(availableMinutes)} · $lengthLabel',
      );
    } else {
      parts.add(
        '$lengthLabel — a little longer than ${tonightTimeLabel(availableMinutes)}',
      );
    }
  } else if (fitsTime) {
    parts.add('Fits your ${tonightTimeLabel(availableMinutes)}');
  }
  if (matchesMood && matched.isNotEmpty) {
    parts.add('${mood.shortLabel} pick · ${matched.take(2).join(' + ')}');
  } else if (mood != TonightMood.any) {
    parts.add('Nothing quite fits “${mood.shortLabel}” — wildcard');
  } else {
    parts.add('Wildcard from your watchlist');
  }

  return TonightSuggestion(
    entry: chosen,
    mood: mood,
    availableMinutes: availableMinutes,
    fitsTime: fitsTime,
    matchesMood: matchesMood,
    reason: parts.join(' · '),
  );
}
