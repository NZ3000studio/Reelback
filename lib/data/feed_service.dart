import 'dart:async';
import 'dart:math' as math;

import '../domain/guessing_engine.dart';
import '../domain/models.dart';
import 'library_repository.dart';
import 'tmdb/tmdb_models.dart';
import 'tmdb/tmdb_repository.dart';

/// One scored, ready-to-show card in the For You feed.
class FeedItem {
  const FeedItem({
    required this.candidate,
    required this.reasons,
    required this.score,
    this.isWildcard = false,
  });

  final FeedCandidate candidate;

  /// Human reasons, most important first ("Because you watched Shrek").
  final List<String> reasons;
  final double score;
  final bool isWildcard;

  String get key => candidate.key;

  String get primaryReason =>
      reasons.isEmpty ? 'You might have seen this' : reasons.first;
}

class _PoolEntry {
  _PoolEntry(
    this.candidate, {
    this.recommendedFrom,
    this.sharedDirector,
    this.sharedCast,
    this.fromWatchedCollection = false,
    this.spotlightGenre,
  });

  FeedCandidate candidate;
  String? recommendedFrom;
  String? sharedDirector;
  String? sharedCast;
  bool fromWatchedCollection;
  String? spotlightGenre;

  GuessCandidate toGuess() {
    return GuessCandidate(
      key: candidate.key,
      tmdbId: candidate.tmdbId,
      mediaType: candidate.mediaType,
      title: candidate.title,
      releaseYear: candidate.releaseYear,
      popularity: candidate.popularity,
      voteCount: candidate.voteCount,
      genreIds: candidate.genreIds,
      originalLanguage: candidate.originalLanguage,
      collectionId: candidate.collectionId,
      recommendedFromTitle: recommendedFrom,
      sharedDirector: sharedDirector,
      sharedCast: sharedCast,
      fromWatchedCollection: fromWatchedCollection,
      spotlightGenre: spotlightGenre,
    );
  }
}

/// Builds the For You candidate pool from TMDB (trending, discover, favourite
/// genres) plus personal signals from the user's watched titles (franchises,
/// recommendations, filmographies). Scoring and ordering are pure and live in
/// [GuessingEngine].
class FeedService {
  FeedService({
    required this.tmdb,
    required this.library,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final TmdbRepository tmdb;
  final LibraryRepository library;
  final DateTime Function() _now;

  final Map<String, Future<TmdbDetails>> _details =
      <String, Future<TmdbDetails>>{};

  /// Details for one candidate, sharing in-flight prefetches. Failures are not
  /// cached so a later retry can succeed.
  Future<TmdbDetails> detailsFor(FeedCandidate candidate) {
    final key = candidate.key;
    final existing = _details[key];
    if (existing != null) return existing;
    late final Future<TmdbDetails> future;
    future = tmdb.details(candidate.mediaType, candidate.tmdbId).whenComplete(
      () {
        if (_details[key] == future) {
          // Keep successful results; drop failures so they can be retried.
          future.then<void>(
            (_) {},
            onError: (Object _) {
              _details.remove(key);
            },
          );
        }
      },
    );
    _details[key] = future;
    return future;
  }

  /// Warms details for the next cards so they appear without a spinner.
  Future<void> prefetch(Iterable<FeedItem> items) async {
    await Future.wait<void>(
      items.map((item) {
        return detailsFor(
          item.candidate,
        ).then<void>((_) {}, onError: (Object _) {});
      }),
    );
  }

  /// Builds a fresh queue of unanswered candidates.
  ///
  /// [answeredKeys] should contain every `movie:id` / `tv:id` the user already
  /// answered. [excludeKeys] removes extra keys (used when appending pages).
  /// [pageBatch] walks deeper into TMDB discover results as the user clears
  /// earlier batches: batch 0 uses pages 1–2, batch 1 pages 3–4, and so on.
  Future<List<FeedItem>> buildQueue({
    required AppSettings settings,
    required Set<String> answeredKeys,
    Set<String> excludeKeys = const <String>{},
    math.Random? random,
    int limit = 80,
    bool forceRefresh = false,
    int pageBatch = 0,
  }) async {
    final watched = await library.all(onlyWatched: true);
    final profile = profileFrom(
      settings: settings,
      watched: watched,
      answeredKeys: <String>{...answeredKeys, ...excludeKeys},
    );
    final rng = random ?? math.Random();
    final pool = await _buildPool(
      settings: settings,
      watched: watched,
      forceRefresh: forceRefresh,
      pageBatch: pageBatch,
      random: rng,
    );
    if (pool.isEmpty) return const <FeedItem>[];
    final queue = GuessingEngine.buildQueue(
      pool.values.map((entry) => entry.toGuess()),
      profile,
      random: rng,
      limit: limit,
    );
    final items = <FeedItem>[];
    for (final scored in queue) {
      final entry = pool[scored.candidate.key];
      if (entry == null) continue;
      items.add(
        FeedItem(
          candidate: entry.candidate,
          reasons: scored.reasons,
          score: scored.score,
          isWildcard: scored.isWildcard,
        ),
      );
    }
    return items;
  }

  /// Pure profile derivation (exposed for tests and reuse by tonight's pick).
  GuessProfile profileFrom({
    required AppSettings settings,
    required List<LibraryEntry> watched,
    required Set<String> answeredKeys,
  }) {
    final user = settings.profile;
    final collections = <int>{};
    final collectionNames = <int, String>{};
    final directors = <String>{};
    final cast = <String>{};
    for (final entry in watched) {
      final collectionId = entry.collectionId;
      if (collectionId != null) {
        collections.add(collectionId);
        collectionNames[collectionId] =
            entry.collectionName ?? 'a franchise you’ve watched';
      }
      final director = entry.director;
      if (director != null && director.trim().isNotEmpty) {
        directors.add(director.trim());
      }
      for (final name in entry.cast) {
        if (name.trim().isNotEmpty) cast.add(name.trim());
      }
    }
    return GuessProfile(
      birthYear: user.birthYear,
      languages: user.languageCodes.toSet(),
      countryLanguage: countryLanguageFor(user.countryCode),
      favoriteGenreIds: user.favoriteGenreIds.toSet(),
      watchedCollections: collections,
      collectionNames: collectionNames,
      watchedDirectors: directors,
      watchedCast: cast,
      answeredKeys: answeredKeys,
      genreWeights: settings.weights.genreWeights,
      decadeWeights: settings.weights.decadeWeights,
      languageWeights: settings.weights.languageWeights,
      currentYear: _now().year,
    );
  }

  Future<Map<String, _PoolEntry>> _buildPool({
    required AppSettings settings,
    required List<LibraryEntry> watched,
    required math.Random random,
    bool forceRefresh = false,
    int pageBatch = 0,
  }) async {
    final pool = <String, _PoolEntry>{};
    var failures = 0;
    Object? firstError;
    final batch = math.max(0, pageBatch);

    void addTitle(
      TmdbTitle title, {
      String source = 'discover',
      int? collectionId,
      String? reasonTitle,
      bool fromCollection = false,
      String? recommendedFrom,
      String? director,
      String? cast,
      String? spotlightGenre,
    }) {
      if (title.id <= 0 || title.adult || title.title.trim().isEmpty) return;
      // Items without any release info are usually unreleased/unusable entries.
      if (title.mediaType == MediaType.movie && title.releaseYear == null) {
        return;
      }
      final key = title.key;
      final existing = pool[key];
      if (existing != null) {
        existing.recommendedFrom ??= recommendedFrom;
        existing.sharedDirector ??= director;
        existing.sharedCast ??= cast;
        existing.spotlightGenre ??= spotlightGenre;
        if (fromCollection) existing.fromWatchedCollection = true;
        if (collectionId != null && existing.candidate.collectionId == null) {
          existing.candidate = existing.candidate.copyWith(
            collectionId: collectionId,
          );
        }
        if (reasonTitle != null && existing.candidate.reasonTitle == null) {
          existing.candidate = existing.candidate.copyWith(
            reasonTitle: reasonTitle,
            source: fromCollection ? 'collection' : existing.candidate.source,
          );
        }
        return;
      }
      pool[key] = _PoolEntry(
        FeedCandidate(
          tmdbId: title.id,
          mediaType: title.mediaType,
          title: title.title,
          originalTitle: title.originalTitle,
          overview: title.overview,
          posterPath: title.posterPath,
          backdropPath: title.backdropPath,
          releaseYear: title.releaseYear,
          voteAverage: title.voteAverage,
          voteCount: title.voteCount,
          popularity: title.popularity,
          genreIds: title.genreIds,
          originalLanguage: title.originalLanguage,
          collectionId: collectionId,
          source: source,
          reasonTitle: reasonTitle,
        ),
        recommendedFrom: recommendedFrom,
        sharedDirector: director,
        sharedCast: cast,
        fromWatchedCollection: fromCollection,
        spotlightGenre: spotlightGenre,
      );
    }

    Future<void> guarded(Future<void> Function() task) async {
      try {
        await task();
      } catch (error) {
        failures++;
        firstError ??= error;
      }
    }

    final tasks = <Future<void> Function()>[];

    // --- Broad, popular pool ------------------------------------------------
    // Each batch walks two pages deeper per media type so clearing a feed
    // keeps surfacing new titles instead of rebuilding the same small pool.
    final discoverPages = <int>[batch * 2 + 1, batch * 2 + 2];
    tasks.add(
      () => guarded(() async {
        final page = await tmdb.trending(
          page: batch + 1,
          forceRefresh: forceRefresh,
        );
        for (final title in page.results) {
          addTitle(title, source: 'trending');
        }
      }),
    );
    for (final type in MediaType.values) {
      for (final page in discoverPages) {
        tasks.add(
          () => guarded(() async {
            final result = await tmdb.discover(
              type,
              page: page,
              forceRefresh: forceRefresh,
            );
            for (final title in result.results) {
              addTitle(title, source: 'discover');
            }
          }),
        );
      }
    }

    // --- Favourite genres ---------------------------------------------------
    final favoriteGenres = settings.profile.favoriteGenreIds.take(3).toList();
    for (final genreId in favoriteGenres) {
      for (final type in MediaType.values) {
        tasks.add(
          () => guarded(() async {
            final result = await tmdb.discover(
              type,
              page: batch + 1,
              query: <String, dynamic>{
                'with_genres': '$genreId',
                'vote_count.gte': 80,
              },
              forceRefresh: forceRefresh,
            );
            for (final title in result.results) {
              addTitle(title, source: 'genre');
            }
          }),
        );
      }
    }

    // --- Franchises the user already started --------------------------------
    final collectionSeeds = <int, LibraryEntry>{};
    for (final entry in watched) {
      final id = entry.collectionId;
      if (id != null && id > 0) collectionSeeds.putIfAbsent(id, () => entry);
    }
    for (final seed in collectionSeeds.values.take(5)) {
      tasks.add(
        () => guarded(() async {
          final collection = await tmdb.collection(
            seed.collectionId!,
            forceRefresh: forceRefresh,
          );
          for (final part in collection.parts) {
            addTitle(
              part,
              source: 'collection',
              collectionId: collection.id,
              reasonTitle: seed.title,
              fromCollection: true,
            );
          }
        }),
      );
    }

    // --- "Because you watched ..." from TMDB recommendations ----------------
    final recSeeds = _prioritizedSeeds(watched).take(6).toList();
    for (final seed in recSeeds) {
      tasks.add(
        () => guarded(() async {
          final details = await tmdb.details(
            seed.mediaType,
            seed.tmdbId,
            forceRefresh: forceRefresh,
          );
          for (final rec in details.recommendations) {
            addTitle(
              rec,
              source: 'recommendations',
              recommendedFrom: seed.title,
            );
          }
        }),
      );
    }

    // --- Directors and actors the user has watched --------------------------
    final directors = <String>[];
    for (final entry in _prioritizedSeeds(watched)) {
      final name = entry.director?.trim();
      if (name != null && name.isNotEmpty && !directors.contains(name)) {
        directors.add(name);
      }
      if (directors.length >= 2) break;
    }
    for (final name in directors) {
      tasks.add(
        () => guarded(() async {
          final titles = await tmdb.personCredits(
            name,
            directorOnly: true,
            limit: 12,
            forceRefresh: forceRefresh,
          );
          for (final title in titles) {
            addTitle(title, source: 'filmography', director: name);
          }
        }),
      );
    }
    final actors = <String>[];
    for (final entry in _prioritizedSeeds(watched)) {
      for (final name in entry.cast.take(2)) {
        if (name.trim().isNotEmpty && !actors.contains(name)) {
          actors.add(name);
        }
        if (actors.length >= 3) break;
      }
      if (actors.length >= 3) break;
    }
    for (final name in actors) {
      tasks.add(
        () => guarded(() async {
          final titles = await tmdb.personCredits(
            name,
            limit: 12,
            forceRefresh: forceRefresh,
          );
          for (final title in titles) {
            addTitle(title, source: 'filmography', cast: name);
          }
        }),
      );
    }

    // --- Random genre spotlight: a very famous title from a genre the user
    // does not normally watch. These become the feed's wildcards. -----------
    final hiddenGenres = <String>{
      ...settings.profile.favoriteGenreNames.map((g) => g.toLowerCase()),
    };
    for (final type in MediaType.values) {
      List<TmdbGenre> genres;
      try {
        genres = await tmdb.genres(type, forceRefresh: forceRefresh);
      } catch (_) {
        // Best effort: the feed still works without the spotlight.
        continue;
      }
      if (genres.isEmpty) continue;
      final freshGenres = genres.where((genre) {
        if (hiddenGenres.contains(genre.name.toLowerCase())) return false;
        if (settings.profile.favoriteGenreIds.contains(genre.id)) return false;
        final weight = settings.weights.genreWeights[genre.id] ?? 0;
        return weight <= 0.2;
      }).toList();
      final choices = freshGenres.isNotEmpty ? freshGenres : genres;
      final genre = choices[random.nextInt(choices.length)];
      final page = 1 + random.nextInt(2);
      final minVotes = type == MediaType.movie ? 1000 : 300;
      tasks.add(() async {
        try {
          final result = await tmdb.discover(
            type,
            page: page,
            query: <String, dynamic>{
              'with_genres': '${genre.id}',
              'sort_by': 'popularity.desc',
              'vote_count.gte': '$minVotes',
              'vote_average.gte': '6.5',
            },
            forceRefresh: forceRefresh,
          );
          for (final title in result.results.take(8)) {
            addTitle(title, source: 'spotlight', spotlightGenre: genre.name);
          }
        } catch (_) {
          // The spotlight is optional; ignore its failures.
        }
      });
    }

    await _runLimited(tasks, concurrency: 4);

    if (pool.isEmpty && firstError != null) {
      throw firstError!;
    }
    if (failures > 0 && pool.length < 12) {
      // Not enough to build a good feed; surface the error instead of a tiny
      // queue of leftovers.
      throw firstError!;
    }
    return pool;
  }

  /// Watched titles that are most likely to generate good signals: loved and
  /// highly rated first, then most recently updated.
  List<LibraryEntry> _prioritizedSeeds(List<LibraryEntry> watched) {
    final list = watched.toList();
    final now = _now();
    double score(LibraryEntry e) {
      var value = 0.0;
      if (e.loved) value += 3;
      if (e.rating != null) value += e.rating! * 0.8;
      final ageDays = now.difference(e.updatedAt).inDays.clamp(0, 3650);
      value += (3650 - ageDays) / 3650 * 0.5;
      return value;
    }

    list.sort((a, b) {
      final byScore = score(b).compareTo(score(a));
      if (byScore != 0) return byScore;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  static Future<void> _runLimited(
    List<Future<void> Function()> tasks, {
    int concurrency = 4,
  }) async {
    var next = 0;
    Future<void> worker() async {
      while (true) {
        final index = next++;
        if (index >= tasks.length) return;
        await tasks[index]();
      }
    }

    final workerCount = math.min(concurrency, tasks.length);
    await Future.wait(
      List<Future<void>>.generate(workerCount, (_) => worker()),
    );
  }
}
