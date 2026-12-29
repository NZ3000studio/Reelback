import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/domain/guessing_engine.dart';
import 'package:reelback/domain/models.dart';

GuessCandidate candidate({
  required int id,
  String? title,
  MediaType mediaType = MediaType.movie,
  int? releaseYear = 2000,
  double popularity = 20,
  int voteCount = 200,
  List<int> genreIds = const <int>[28],
  String? language = 'en',
  int? collectionId,
  String? recommendedFrom,
  String? director,
  String? cast,
  bool fromCollection = false,
  String? spotlightGenre,
}) {
  return GuessCandidate(
    key: '${mediaType.key}:$id',
    tmdbId: id,
    mediaType: mediaType,
    title: title ?? 'Title $id',
    releaseYear: releaseYear,
    popularity: popularity,
    voteCount: voteCount,
    genreIds: genreIds,
    originalLanguage: language,
    collectionId: collectionId,
    recommendedFromTitle: recommendedFrom,
    sharedDirector: director,
    sharedCast: cast,
    fromWatchedCollection: fromCollection,
    spotlightGenre: spotlightGenre,
  );
}

void main() {
  group('eraAffinity', () {
    test('peaks around childhood through early twenties', () {
      expect(
        GuessingEngine.eraAffinity(10),
        greaterThan(GuessingEngine.eraAffinity(2)),
      );
      expect(
        GuessingEngine.eraAffinity(14),
        greaterThan(GuessingEngine.eraAffinity(35)),
      );
      expect(
        GuessingEngine.eraAffinity(14),
        greaterThan(GuessingEngine.eraAffinity(-3)),
      );
      expect(GuessingEngine.eraAffinity(60), greaterThan(0));
      // Never negative or above 1.
      for (var age = -5; age <= 110; age++) {
        final value = GuessingEngine.eraAffinity(age);
        expect(value, inInclusiveRange(0, 1));
      }
    });
  });

  group('score', () {
    const profile = GuessProfile(
      birthYear: 1990,
      languages: {'en'},
      favoriteGenreIds: {28},
      watchedCollections: {10},
      watchedDirectors: {'Christopher Nolan'},
      watchedCast: {'Tom Hanks'},
      currentYear: 2026,
    );

    test('franchise overlap is the strongest single signal', () {
      final base = candidate(id: 1);
      final franchise = candidate(id: 2, collectionId: 10);
      final recommended = candidate(id: 3, recommendedFrom: 'Shrek');
      final directed = candidate(id: 4, director: 'Christopher Nolan');
      final acted = candidate(id: 5, cast: 'Tom Hanks');

      final baseScore = GuessingEngine.score(base, profile);
      final franchiseGain =
          GuessingEngine.score(franchise, profile) - baseScore;
      final recommendationGain =
          GuessingEngine.score(recommended, profile) - baseScore;
      final directorGain = GuessingEngine.score(directed, profile) - baseScore;
      final castGain = GuessingEngine.score(acted, profile) - baseScore;

      expect(franchiseGain, closeTo(GuessingEngine.franchiseBonus, 1e-9));
      expect(
        recommendationGain,
        closeTo(GuessingEngine.recommendationBonus, 1e-9),
      );
      expect(directorGain, closeTo(GuessingEngine.directorBonus, 1e-9));
      expect(castGain, closeTo(GuessingEngine.castBonus, 1e-9));
      expect(franchiseGain, greaterThan(recommendationGain));
      expect(recommendationGain, greaterThan(directorGain));
      expect(directorGain, greaterThan(castGain));
    });

    test('fromWatchedCollection flag behaves like a collection match', () {
      final flagged = candidate(id: 1, fromCollection: true);
      final matched = candidate(id: 1, collectionId: 10);
      expect(
        GuessingEngine.score(flagged, profile),
        closeTo(GuessingEngine.score(matched, profile), 1e-9),
      );
    });

    test('release year relative to birth year matters', () {
      final profileNoBirth = const GuessProfile(currentYear: 2026);
      final candidateAt14 = candidate(id: 1, releaseYear: 2004);
      final candidateAt40 = candidate(id: 2, releaseYear: 2030);
      expect(
        GuessingEngine.score(candidateAt14, profile),
        greaterThan(GuessingEngine.score(candidateAt40, profile)),
      );
      // Without a birth year, release year has a small neutral effect.
      expect(
        GuessingEngine.score(candidateAt14, profileNoBirth),
        greaterThan(0),
      );
    });

    test('language and favourite genre raise the score', () {
      final english = candidate(id: 1, language: 'en', genreIds: [28]);
      final foreign = candidate(id: 1, language: 'ja', genreIds: [99]);
      final scoreEn = GuessingEngine.score(english, profile);
      final scoreJa = GuessingEngine.score(foreign, profile);
      expect(scoreEn, greaterThan(scoreJa));
    });

    test('learned weights push scores up and down', () {
      final c = candidate(
        id: 1,
        releaseYear: 1995,
        genreIds: [35],
        language: 'fr',
      );
      const neutral = GuessProfile(currentYear: 2026);
      const positive = GuessProfile(
        currentYear: 2026,
        genreWeights: {35: 2.5},
        decadeWeights: {1990: 2.5},
        languageWeights: {'fr': 2.5},
      );
      const negative = GuessProfile(
        currentYear: 2026,
        genreWeights: {35: -2.5},
        decadeWeights: {1990: -2.5},
        languageWeights: {'fr': -2.5},
      );
      final neutralScore = GuessingEngine.score(c, neutral);
      expect(GuessingEngine.score(c, positive), greaterThan(neutralScore));
      expect(GuessingEngine.score(c, negative), lessThan(neutralScore));
    });

    test('popularity and vote count increase score monotonically', () {
      final low = candidate(id: 1, popularity: 1, voteCount: 5);
      final high = candidate(id: 2, popularity: 400, voteCount: 4000);
      const bare = GuessProfile(currentYear: 2026);
      expect(
        GuessingEngine.score(high, bare),
        greaterThan(GuessingEngine.score(low, bare)),
      );
    });
  });

  group('reasonsFor', () {
    test('puts recommendation and franchise first and falls back sensibly', () {
      const profile = GuessProfile(
        birthYear: 1990,
        languages: {'en'},
        watchedCollections: {10},
        collectionNames: {10: 'The Lord of the Rings Collection'},
        currentYear: 2026,
      );
      final rich = candidate(
        id: 1,
        recommendedFrom: 'Shrek',
        collectionId: 10,
        director: 'Peter Jackson',
        cast: 'Ian McKellen',
        releaseYear: 2002,
        language: 'en',
      );
      final reasons = GuessingEngine.reasonsFor(rich, profile);
      expect(reasons.first, 'Because you watched Shrek');
      expect(reasons[1], 'More from The Lord of the Rings Collection');
      expect(
        reasons,
        contains('Directed by Peter Jackson, whose work you’ve seen'),
      );
      expect(reasons, contains('With Ian McKellen, an actor you’ve watched'));
      expect(reasons, contains('In a language you watch'));
      expect(
        reasons.any((r) => r.contains('Came out in 2002, when you were 12')),
        isTrue,
      );

      final unknown = candidate(id: 2, releaseYear: null, popularity: 5);
      expect(
        GuessingEngine.reasonsFor(unknown, const GuessProfile()),
        isNotEmpty,
      );
    });
  });

  group('buildQueue', () {
    final profile = GuessProfile(
      birthYear: 1990,
      languages: const {'en'},
      watchedCollections: const {10},
      answeredKeys: const {'movie:1'},
      currentYear: 2026,
    );

    test('never shows answered titles and dedupes candidates', () {
      final candidates = <GuessCandidate>[
        candidate(id: 1, title: 'Answered'),
        candidate(id: 2, title: 'Fresh'),
        candidate(id: 2, title: 'Fresh duplicate'),
        candidate(id: 3, title: '   '),
        candidate(id: 4, title: 'Also fresh'),
      ];
      final queue = GuessingEngine.buildQueue(
        candidates,
        profile,
        random: math.Random(1),
      );
      final ids = queue.map((e) => e.candidate.tmdbId).toList();
      expect(ids, isNot(contains(1)));
      expect(ids.toSet().length, ids.length);
      expect(ids, unorderedEquals(<int>[2, 4]));
    });

    test('orders by score when there are few candidates', () {
      final candidates = <GuessCandidate>[
        candidate(id: 2, popularity: 1, voteCount: 2),
        candidate(id: 3, collectionId: 10, popularity: 200, voteCount: 5000),
        candidate(id: 4, popularity: 20, voteCount: 200),
      ];
      final queue = GuessingEngine.buildQueue(
        candidates,
        profile,
        random: math.Random(2),
      );
      expect(queue.first.candidate.tmdbId, 3);
      // With fewer than 6 candidates there are no wildcards.
      expect(queue.every((e) => !e.isWildcard), isTrue);
      for (var i = 1; i < queue.length; i++) {
        expect(queue[i - 1].score, greaterThanOrEqualTo(queue[i].score));
      }
    });

    test('mixes roughly 10% wildcards and is deterministic for a seed', () {
      final candidates = List<GuessCandidate>.generate(
        60,
        (i) => candidate(
          id: 100 + i,
          title: 'Candidate $i',
          popularity: (i * 7) % 100 + 1,
          voteCount: (i * 37) % 1000 + 10,
          releaseYear: 1950 + (i * 3) % 70,
        ),
      );
      final a = GuessingEngine.buildQueue(
        candidates,
        profile,
        random: math.Random(42),
      );
      final b = GuessingEngine.buildQueue(
        candidates,
        profile,
        random: math.Random(42),
      );
      expect(
        a.map((e) => e.candidate.tmdbId).toList(),
        b.map((e) => e.candidate.tmdbId).toList(),
      );

      final wildcards = a.where((e) => e.isWildcard).length;
      expect(wildcards, inInclusiveRange(5, 7)); // ~10% of 60
      expect(a, hasLength(60));

      // Seeded wildcard sets are not always identical to the top of the list.
      final top20 = a.take(20).where((e) => e.isWildcard).length;
      expect(top20, greaterThanOrEqualTo(1));

      // Limit keeps total length and wildcard share.
      final limited = GuessingEngine.buildQueue(
        candidates,
        profile,
        random: math.Random(42),
        limit: 20,
      );
      expect(limited, hasLength(20));
      expect(limited.where((e) => e.isWildcard).length, 2);
      expect(limited.map((e) => e.candidate.key).toSet().length, 20);
    });

    test('genre spotlight picks become wildcards with a famous reason', () {
      final candidates = <GuessCandidate>[
        ...List<GuessCandidate>.generate(
          30,
          (i) => candidate(
            id: 100 + i,
            title: 'Regular $i',
            popularity: 100 - i.toDouble(),
            voteCount: 4000,
          ),
        ),
        for (var i = 0; i < 3; i++)
          candidate(
            id: 300 + i,
            title: 'Famous $i',
            popularity: 10,
            voteCount: 1000,
            spotlightGenre: 'Horror',
          ),
      ];
      final queue = GuessingEngine.buildQueue(
        candidates,
        const GuessProfile(currentYear: 2026),
        random: math.Random(7),
        limit: 20,
      );
      final wildcards = queue.where((e) => e.isWildcard).toList();
      expect(wildcards, hasLength(2));
      expect(
        wildcards.every((e) => e.candidate.spotlightGenre == 'Horror'),
        isTrue,
      );
      expect(wildcards.first.primaryReason, 'A famous Horror pick');
    });

    test('different seeds change which titles are wildcards', () {
      final candidates = List<GuessCandidate>.generate(
        40,
        (i) => candidate(id: 200 + i, title: 'Title $i'),
      );
      final sets = <String>{};
      for (var seed = 0; seed < 5; seed++) {
        final queue = GuessingEngine.buildQueue(
          candidates,
          profile,
          random: math.Random(seed),
          limit: 20,
        );
        sets.add(
          queue
              .where((e) => e.isWildcard)
              .map((e) => e.candidate.key)
              .join(','),
        );
      }
      expect(sets.length, greaterThan(1));
    });

    test('handles empty input', () {
      expect(
        GuessingEngine.buildQueue(const <GuessCandidate>[], profile),
        isEmpty,
      );
    });
  });

  group('learnFromAnswer', () {
    test('positive answers raise genre, decade and language weights', () {
      final next = learnFromAnswer(
        weights: const TasteWeights(),
        status: EntryStatus.watched,
        loved: true,
        genreIds: const [28, 12],
        releaseYear: 1999,
        originalLanguage: 'en',
      );
      expect(next.answers, 1);
      expect(next.genreWeights[28], greaterThan(0));
      expect(next.genreWeights[12], greaterThan(0));
      expect(next.decadeWeights[1990], greaterThan(0));
      expect(next.languageWeights['en'], greaterThan(0));
    });

    test(
      'negative answers lower weights and loved watched is stronger than plain watched',
      () {
        final notSeen = learnFromAnswer(
          weights: const TasteWeights(),
          status: EntryStatus.notSeen,
          loved: false,
          genreIds: const [27],
          releaseYear: 2005,
          originalLanguage: 'en',
        );
        expect(notSeen.genreWeights[27], lessThan(0));
        expect(notSeen.decadeWeights[2000], lessThan(0));
        expect(notSeen.languageWeights['en'], lessThan(0));

        final watched = learnFromAnswer(
          weights: const TasteWeights(),
          status: EntryStatus.watched,
          loved: false,
          genreIds: const [28],
        );
        final loved = learnFromAnswer(
          weights: const TasteWeights(),
          status: EntryStatus.watched,
          loved: true,
          genreIds: const [28],
        );
        expect(loved.genreWeights[28]!, greaterThan(watched.genreWeights[28]!));
      },
    );

    test('weights stay clamped to [-3, 3] across many answers', () {
      var weights = const TasteWeights();
      for (var i = 0; i < 100; i++) {
        weights = learnFromAnswer(
          weights: weights,
          status: EntryStatus.watched,
          loved: true,
          genreIds: const [28],
          releaseYear: 1990,
          originalLanguage: 'en',
        );
      }
      expect(weights.genreWeights[28]!, lessThanOrEqualTo(3.0));
      expect(weights.decadeWeights[1990]!, lessThanOrEqualTo(3.0));
      expect(weights.languageWeights['en']!, lessThanOrEqualTo(3.0));
      for (var i = 0; i < 100; i++) {
        weights = learnFromAnswer(
          weights: weights,
          status: EntryStatus.notInterested,
          loved: false,
          genreIds: const [28],
          releaseYear: 1990,
          originalLanguage: 'en',
        );
      }
      expect(weights.genreWeights[28]!, greaterThanOrEqualTo(-3.0));
      expect(weights.answers, 200);
    });
  });
}
