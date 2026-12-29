import 'dart:math' as math;

import 'models.dart';

/// A candidate as seen by the pure scoring engine. The feed service builds
/// these from TMDB responses and its own pre-computed signals.
class GuessCandidate {
  const GuessCandidate({
    required this.key,
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    this.releaseYear,
    this.popularity = 0,
    this.voteCount = 0,
    this.genreIds = const <int>[],
    this.originalLanguage,
    this.collectionId,
    this.recommendedFromTitle,
    this.sharedDirector,
    this.sharedCast,
    this.fromWatchedCollection = false,
    this.spotlightGenre,
  });

  final String key;
  final int tmdbId;
  final MediaType mediaType;
  final String title;
  final int? releaseYear;
  final double popularity;
  final int voteCount;
  final List<int> genreIds;
  final String? originalLanguage;

  /// TMDB collection this title belongs to (if any).
  final int? collectionId;

  /// Set when TMDB recommended this title from a watched title.
  final String? recommendedFromTitle;

  /// Set when this candidate came from the filmography of a watched director.
  final String? sharedDirector;

  /// Set when this candidate came from the filmography of a watched actor.
  final String? sharedCast;

  /// True when the candidate is a missing part of a watched franchise.
  final bool fromWatchedCollection;

  /// Genre name when the candidate is a famous pick from a random genre,
  /// used for wildcard discovery slots.
  final String? spotlightGenre;
}

/// Everything the engine knows about the user (all local, no network).
class GuessProfile {
  const GuessProfile({
    this.birthYear,
    this.languages = const <String>{'en'},
    this.countryLanguage,
    this.favoriteGenreIds = const <int>{},
    this.watchedCollections = const <int>{},
    this.collectionNames = const <int, String>{},
    this.watchedDirectors = const <String>{},
    this.watchedCast = const <String>{},
    this.answeredKeys = const <String>{},
    this.genreWeights = const <int, double>{},
    this.decadeWeights = const <int, double>{},
    this.languageWeights = const <String, double>{},
    this.currentYear,
  });

  final int? birthYear;
  final Set<String> languages;

  /// Primary language(s) spoken in the user's country, used as a mild signal.
  final String? countryLanguage;
  final Set<int> favoriteGenreIds;
  final Set<int> watchedCollections;
  final Map<int, String> collectionNames;
  final Set<String> watchedDirectors;
  final Set<String> watchedCast;

  /// `movie:123` / `tv:123` keys the user already answered in any way.
  final Set<String> answeredKeys;
  final Map<int, double> genreWeights;
  final Map<int, double> decadeWeights;
  final Map<String, double> languageWeights;
  final int? currentYear;

  int get effectiveYear => currentYear ?? DateTime.now().year;
}

/// One scored title ready for the feed.
class QueueEntry {
  const QueueEntry({
    required this.candidate,
    required this.score,
    required this.reasons,
    this.isWildcard = false,
  });

  final GuessCandidate candidate;
  final double score;

  /// Human reasons, most important first ("Because you watched Shrek").
  final List<String> reasons;
  final bool isWildcard;

  String get primaryReason =>
      reasons.isEmpty ? 'You might have seen this' : reasons.first;
}

/// Primary language(s) commonly spoken in a country, used only as a mild
/// signal when the user's profile does not list the candidate's language.
String? countryLanguageFor(String? countryCode) {
  if (countryCode == null) return null;
  return switch (countryCode.trim().toUpperCase()) {
    'US' || 'GB' || 'AU' || 'CA' || 'IE' || 'NZ' || 'ZA' => 'en',
    'IL' => 'he',
    'DE' || 'AT' => 'de',
    'FR' || 'BE' => 'fr',
    'ES' || 'MX' || 'AR' || 'CO' || 'CL' || 'PE' || 'VE' => 'es',
    'IT' => 'it',
    'BR' || 'PT' => 'pt',
    'JP' => 'ja',
    'KR' => 'ko',
    'NL' => 'nl',
    'SE' => 'sv',
    'NO' => 'no',
    'DK' => 'da',
    'FI' => 'fi',
    'PL' => 'pl',
    'RU' || 'UA' || 'BY' => 'ru',
    'IN' => 'hi',
    'CN' || 'TW' || 'HK' => 'zh',
    'TR' => 'tr',
    'GR' => 'el',
    'SA' || 'AE' || 'EG' || 'QA' || 'KW' => 'ar',
    'CZ' => 'cs',
    'HU' => 'hu',
    'RO' => 'ro',
    'TH' => 'th',
    'VN' => 'vi',
    'ID' => 'id',
    'PH' => 'tl',
    _ => null,
  };
}

/// Pure Dart guessing engine. No Flutter imports, fully unit tested.
abstract final class GuessingEngine {
  static const double franchiseBonus = 0.30;
  static const double recommendationBonus = 0.22;
  static const double directorBonus = 0.16;
  static const double castBonus = 0.09;
  static const double wildcardRate = 0.10;

  /// How likely someone was to have seen a title released when they were
  /// [age] years old. Peaks in childhood/teens/early twenties.
  static double eraAffinity(int age) {
    if (age < 0) return 0.08;
    if (age < 5) return 0.2 + age * 0.08;
    if (age < 11) return 0.52 + (age - 5) * 0.08;
    if (age <= 25) return 1.0 - (age - 11) * 0.006;
    if (age <= 40) return 0.92 - (age - 25) * 0.02;
    if (age <= 60) return 0.62 - (age - 40) * 0.015;
    return 0.32;
  }

  /// Scores one candidate. Returned score is roughly 0..1.5.
  static double score(GuessCandidate c, GuessProfile profile) {
    final currentYear = profile.effectiveYear;
    var total = 0.0;

    // Popularity (log scale so mega-hits do not drown everything).
    final popularity = math.log(1 + math.max(0, c.popularity)) / math.log(501);
    total += popularity.clamp(0.0, 1.0) * 0.14;

    // Vote count (well-known titles have many votes).
    final votes = math.log(1 + math.max(0, c.voteCount)) / math.log(5001);
    total += votes.clamp(0.0, 1.0) * 0.12;

    // Release year compared with the user's age at the time.
    if (c.releaseYear != null) {
      if (c.releaseYear! > currentYear) {
        total += 0.01;
      } else if (profile.birthYear == null) {
        total += 0.08;
      } else {
        final age = c.releaseYear! - profile.birthYear!;
        total += eraAffinity(age) * 0.16;
      }
    }

    // Languages and country.
    final lang = c.originalLanguage;
    if (lang != null) {
      if (profile.languages.contains(lang)) {
        total += 0.14;
      } else if (profile.countryLanguage != null &&
          profile.countryLanguage == lang) {
        total += 0.07;
      }
      final learnedLang = profile.languageWeights[lang] ?? 0;
      total += (learnedLang / 3).clamp(-1.0, 1.0) * 0.05;
    }

    // Explicit favourite genres.
    if (profile.favoriteGenreIds.isNotEmpty && c.genreIds.isNotEmpty) {
      final matches = c.genreIds
          .where(profile.favoriteGenreIds.contains)
          .length;
      final fraction = matches / c.genreIds.length;
      total += fraction * 0.08;
    }

    // Learned genre affinity.
    if (c.genreIds.isNotEmpty) {
      final weights = c.genreIds
          .map((id) => profile.genreWeights[id] ?? 0)
          .toList();
      final avg = weights.reduce((a, b) => a + b) / weights.length;
      total += (avg / 3).clamp(-1.0, 1.0) * 0.12;
    }

    // Learned decade affinity.
    if (c.releaseYear != null) {
      final decadeWeight = profile.decadeWeights[decadeOf(c.releaseYear!)] ?? 0;
      total += (decadeWeight / 3).clamp(-1.0, 1.0) * 0.08;
    }

    // Franchise / collection overlap: the strongest signal.
    final sameCollection =
        c.fromWatchedCollection ||
        (c.collectionId != null &&
            profile.watchedCollections.contains(c.collectionId));
    if (sameCollection) total += franchiseBonus;

    // TMDB recommendation of a watched title.
    if (c.recommendedFromTitle != null) total += recommendationBonus;

    // Shared director / cast (from watched filmographies).
    if (c.sharedDirector != null) total += directorBonus;
    if (c.sharedCast != null) total += castBonus;

    return total;
  }

  static List<String> reasonsFor(GuessCandidate c, GuessProfile profile) {
    final reasons = <String>[];
    if (c.spotlightGenre != null) {
      reasons.add('A famous ${c.spotlightGenre} pick');
    }
    if (c.recommendedFromTitle != null) {
      reasons.add('Because you watched ${c.recommendedFromTitle}');
    }
    final collectionName = c.collectionId == null
        ? null
        : profile.collectionNames[c.collectionId];
    final sameCollection =
        c.fromWatchedCollection ||
        (c.collectionId != null &&
            profile.watchedCollections.contains(c.collectionId));
    if (sameCollection) {
      reasons.add(
        collectionName == null
            ? 'From a franchise you’ve watched'
            : 'More from $collectionName',
      );
    }
    if (c.sharedDirector != null) {
      reasons.add('Directed by ${c.sharedDirector}, whose work you’ve seen');
    }
    if (c.sharedCast != null) {
      reasons.add('With ${c.sharedCast}, an actor you’ve watched');
    }
    if (c.originalLanguage != null &&
        profile.languages.contains(c.originalLanguage)) {
      reasons.add('In a language you watch');
    }
    if (c.releaseYear != null && profile.birthYear != null) {
      final age = c.releaseYear! - profile.birthYear!;
      final year = c.releaseYear!;
      if (age >= 6 && age <= 25) {
        reasons.add('Came out in $year, when you were $age');
      } else if (age < 0) {
        reasons.add('A classic from $year');
      }
    }
    final topGenre = c.genreIds.isNotEmpty
        ? (profile.genreWeights[c.genreIds.first] ?? 0)
        : 0;
    if (topGenre > 0.2) reasons.add('Matches genres you love');
    if (reasons.isEmpty) {
      if (c.popularity >= 80) {
        reasons.add('Popular right now');
      } else if (c.releaseYear != null) {
        reasons.add('From ${c.releaseYear}');
      } else {
        reasons.add('You might have seen this');
      }
    }
    return reasons;
  }

  /// Scores, filters answered/duplicate titles, and orders the feed with a
  /// ~10% wildcard mix. Deterministic for a given [random] seed.
  static List<QueueEntry> buildQueue(
    Iterable<GuessCandidate> candidates,
    GuessProfile profile, {
    math.Random? random,
    double wildcardRate = wildcardRate,
    int? limit,
  }) {
    final rng = random ?? math.Random();
    final seen = <String>{};
    final scored = <QueueEntry>[];
    for (final candidate in candidates) {
      if (candidate.title.trim().isEmpty) continue;
      if (profile.answeredKeys.contains(candidate.key)) continue;
      if (!seen.add(candidate.key)) continue;
      scored.add(
        QueueEntry(
          candidate: candidate,
          score: score(candidate, profile),
          reasons: reasonsFor(candidate, profile),
        ),
      );
    }
    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.candidate.key.compareTo(b.candidate.key);
    });
    if (scored.isEmpty) return const <QueueEntry>[];

    final total = limit == null
        ? scored.length
        : math.min(limit, scored.length);
    final wildcardCount = total >= 6 && wildcardRate > 0
        ? math.max(1, (total * wildcardRate).round())
        : 0;

    // Wildcards prefer famous picks from a random genre (the genre spotlight
    // pool), then fall back to the lower half of the scored pool.
    final lowerHalfStart = math.max(0, scored.length ~/ 2);
    final spotlightPool =
        scored.where((e) => e.candidate.spotlightGenre != null).toList()
          ..shuffle(rng);
    final wildcardPool = scored.sublist(lowerHalfStart).toList()..shuffle(rng);
    final wildcards = <QueueEntry>[];
    final usedKeys = <String>{};
    for (final entry in <QueueEntry>[...spotlightPool, ...wildcardPool]) {
      if (wildcards.length >= wildcardCount) break;
      if (!usedKeys.add(entry.candidate.key)) continue;
      wildcards.add(entry);
    }
    final wildcardKeys = wildcards.map((e) => e.candidate.key).toSet();

    final main = scored
        .where((e) => !wildcardKeys.contains(e.candidate.key))
        .take(total - wildcards.length)
        .toList();

    // Interleave wildcards evenly (roughly every 10th slot).
    final result = <QueueEntry>[];
    final interval = wildcards.isEmpty
        ? 0
        : math.max(2, (total / wildcards.length).round());
    var nextWildcard = 0;
    for (var i = 0; i < main.length; i++) {
      if (wildcards.isNotEmpty &&
          nextWildcard < wildcards.length &&
          result.isNotEmpty &&
          result.length % interval == 0) {
        final wild = wildcards[nextWildcard++];
        result.add(
          QueueEntry(
            candidate: wild.candidate,
            score: wild.score,
            reasons: wild.reasons,
            isWildcard: true,
          ),
        );
      }
      result.add(main[i]);
    }
    while (nextWildcard < wildcards.length && result.length < total) {
      final wild = wildcards[nextWildcard++];
      result.add(
        QueueEntry(
          candidate: wild.candidate,
          score: wild.score,
          reasons: wild.reasons,
          isWildcard: true,
        ),
      );
    }
    return result;
  }
}

/// Learns from one answer by nudging genre, decade and language weights.
/// Positive answers lift weights, negative ones lower them. Values are clamped
/// to [-3, 3] and decay slightly on every answer so taste can evolve.
TasteWeights learnFromAnswer({
  required TasteWeights weights,
  required EntryStatus status,
  required bool loved,
  required List<int> genreIds,
  int? releaseYear,
  String? originalLanguage,
}) {
  final delta = switch (status) {
    EntryStatus.watched => loved ? 0.45 : 0.30,
    EntryStatus.want => 0.15,
    EntryStatus.notSeen => -0.25,
    EntryStatus.notInterested => -0.40,
  };

  double nextValue(double current, double change) {
    final decayed = current * 0.99;
    return (decayed + change).clamp(-3.0, 3.0);
  }

  final genres = <int, double>{...weights.genreWeights};
  if (genreIds.isNotEmpty) {
    final perGenre = delta / math.sqrt(genreIds.length);
    for (final id in genreIds.toSet()) {
      genres[id] = nextValue(genres[id] ?? 0, perGenre);
    }
  }

  final decades = <int, double>{...weights.decadeWeights};
  if (releaseYear != null) {
    final decade = decadeOf(releaseYear);
    decades[decade] = nextValue(decades[decade] ?? 0, delta * 0.8);
  }

  final languages = <String, double>{...weights.languageWeights};
  if (originalLanguage != null && originalLanguage.isNotEmpty) {
    languages[originalLanguage] = nextValue(
      languages[originalLanguage] ?? 0,
      delta * 0.6,
    );
  }

  return TasteWeights(
    genreWeights: genres,
    decadeWeights: decades,
    languageWeights: languages,
    answers: weights.answers + 1,
  );
}
