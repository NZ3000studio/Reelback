import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/db/metadata_cache_database.dart';
import 'package:reelback/data/feed_service.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/tmdb/tmdb_client.dart';
import 'package:reelback/data/tmdb/tmdb_repository.dart';
import 'package:reelback/domain/guessing_engine.dart';
import 'package:reelback/domain/models.dart';

class ScriptedClient extends TmdbClient {
  ScriptedClient(this.handler) : super(tokenProvider: () => 'fake-token');

  Map<String, dynamic> Function(String path, Map<String, dynamic>? query)
  handler;
  final List<String> calls = <String>[];

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
    String? token,
  }) async {
    calls.add(path);
    return handler(path, query);
  }
}

Map<String, dynamic> summary(
  int id,
  String title, {
  String type = 'movie',
  int year = 2005,
  double popularity = 50,
  int votes = 500,
  List<int> genreIds = const <int>[28],
  String language = 'en',
}) {
  final date = '$year-01-01';
  return <String, dynamic>{
    'id': id,
    if (type == 'tv') 'name': title else 'title': title,
    'media_type': type,
    if (type == 'tv') 'first_air_date': date else 'release_date': date,
    'poster_path': '/poster$id.jpg',
    'backdrop_path': '/backdrop$id.jpg',
    'overview': 'Overview of $title',
    'vote_average': 7.5,
    'vote_count': votes,
    'popularity': popularity,
    'genre_ids': genreIds,
    'original_language': language,
    'adult': false,
  };
}

Map<String, dynamic> detailsFor(
  Map<String, dynamic> item, {
  List<Map<String, dynamic>> recommendations = const [],
  Map<String, dynamic>? collection,
}) {
  return <String, dynamic>{
    ...item,
    'genres': [
      {'id': 28, 'name': 'Action'},
    ],
    'runtime': 100,
    'credits': {
      'cast': [
        {'id': 1, 'name': 'Lead Actor', 'order': 0},
      ],
      'crew': [
        {'id': 2, 'name': 'Some Director', 'job': 'Director'},
      ],
    },
    'recommendations': {'results': recommendations},
    'belongs_to_collection': ?collection,
  };
}

LibraryEntry watchedEntry({
  required int id,
  required String title,
  int? collectionId,
  String? collectionName,
  String? director,
  List<String> cast = const <String>[],
  bool loved = false,
  double? rating,
  DateTime? updatedAt,
}) {
  final at = updatedAt ?? DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: id,
    mediaType: MediaType.movie,
    status: EntryStatus.watched,
    title: title,
    releaseYear: 2001,
    genres: const ['Animation'],
    genreIds: const [16],
    collectionId: collectionId,
    collectionName: collectionName,
    director: director,
    cast: cast,
    loved: loved,
    rating: rating,
    enriched: true,
    addedAt: at,
    updatedAt: at,
  );
}

void main() {
  late AppDatabase db;
  late MetadataCacheDatabase cacheDb;
  late LibraryRepository library;
  late ScriptedClient client;
  late TmdbRepository tmdb;
  late FeedService service;

  Map<String, dynamic> defaultHandler(
    String path,
    Map<String, dynamic>? query,
  ) {
    switch (path) {
      case '/trending/all/week':
        return <String, dynamic>{
          'page': 1,
          'total_pages': 1,
          'results': [
            summary(100, 'Trending Movie', popularity: 90),
            summary(101, 'Trending Show', type: 'tv', popularity: 80),
          ],
        };
      case '/discover/movie':
        final page = query?['page'] ?? 1;
        return <String, dynamic>{
          'page': page,
          'total_pages': 2,
          'results': page == 1
              ? [summary(200, 'Discover Movie One')]
              : [summary(201, 'Discover Movie Two')],
        };
      case '/discover/tv':
        return <String, dynamic>{
          'page': 1,
          'total_pages': 1,
          'results': [summary(300, 'Discover Show', type: 'tv')],
        };
      case '/collection/10':
        return <String, dynamic>{
          'id': 10,
          'name': 'Shrek Collection',
          'parts': [
            summary(808, 'Shrek'),
            summary(809, 'Shrek 2', popularity: 70),
            summary(810, 'Shrek the Third', popularity: 40),
          ],
        };
      case '/movie/808':
        return detailsFor(
          summary(808, 'Shrek', year: 2001),
          recommendations: [
            summary(500, 'Because You Watched This', popularity: 60),
            summary(808, 'Shrek'),
          ],
        );
      case '/search/person':
        final name = query?['query'] as String? ?? '';
        const ids = {'Andrew Adamson': 1, 'Mike Myers': 2};
        return <String, dynamic>{
          'results': [
            {'id': ids[name] ?? 3, 'name': name, 'popularity': 10},
          ],
        };
      case '/person/1/combined_credits':
      case '/person/2/combined_credits':
      case '/person/3/combined_credits':
      case '/person/4/combined_credits':
      case '/person/5/combined_credits':
        return <String, dynamic>{
          'cast': [
            summary(600, 'Actor Film One', popularity: 66),
            {...summary(601, 'Actor Film Two'), 'media_type': 'movie'},
            {...summary(602, 'TV Credit'), 'media_type': 'tv'},
            {...summary(603, 'Bad Type'), 'media_type': 'person'},
          ],
          'crew': [
            {
              ...summary(700, 'Directed Film'),
              'job': 'Director',
              'department': 'Directing',
            },
            {
              ...summary(701, 'Produced Film'),
              'job': 'Producer',
              'department': 'Production',
            },
          ],
        };
      default:
        if (path.startsWith('/movie/')) {
          final id = int.tryParse(path.split('/').last) ?? 0;
          return detailsFor(summary(id, 'Movie $id', popularity: 30));
        }
        if (path.startsWith('/tv/')) {
          final id = int.tryParse(path.split('/').last) ?? 0;
          return detailsFor(
            summary(id, 'Show $id', type: 'tv', popularity: 30),
            recommendations: const [],
          );
        }
        return <String, dynamic>{};
    }
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    cacheDb = MetadataCacheDatabase(NativeDatabase.memory());
    library = LibraryRepository(db: db);
    client = ScriptedClient(defaultHandler);
    tmdb = TmdbRepository(
      client: client,
      cacheDb: cacheDb,
      clock: () => DateTime(2026, 6, 1),
    );
    service = FeedService(
      tmdb: tmdb,
      library: library,
      clock: () => DateTime(2026, 6, 1),
    );
  });

  tearDown(() async {
    await db.close();
    await cacheDb.close();
  });

  test('countryLanguageFor maps common countries', () {
    expect(countryLanguageFor('US'), 'en');
    expect(countryLanguageFor('il'), 'he');
    expect(countryLanguageFor('JP'), 'ja');
    expect(countryLanguageFor('ZZ'), isNull);
    expect(countryLanguageFor(null), isNull);
  });

  test(
    'profileFrom derives franchise, people and preference signals',
    () async {
      await library.save(
        watchedEntry(
          id: 808,
          title: 'Shrek',
          collectionId: 10,
          collectionName: 'Shrek Collection',
          director: 'Andrew Adamson',
          cast: const ['Mike Myers', 'Eddie Murphy'],
          loved: true,
          rating: 5,
        ),
      );
      final watched = await library.all(onlyWatched: true);
      const settings = AppSettings(
        profile: UserProfile(
          birthYear: 1990,
          languageCodes: ['en', 'he'],
          favoriteGenreIds: [16, 35],
          countryCode: 'IL',
        ),
        weights: TasteWeights(
          genreWeights: {16: 1.5},
          decadeWeights: {2000: 0.5},
          languageWeights: {'en': 1.0},
          answers: 4,
        ),
      );
      final profile = service.profileFrom(
        settings: settings,
        watched: watched,
        answeredKeys: const {'movie:808'},
      );
      expect(profile.birthYear, 1990);
      expect(profile.languages, {'en', 'he'});
      expect(profile.countryLanguage, 'he');
      expect(profile.favoriteGenreIds, {16, 35});
      expect(profile.watchedCollections, {10});
      expect(profile.collectionNames[10], 'Shrek Collection');
      expect(profile.watchedDirectors, {'Andrew Adamson'});
      expect(profile.watchedCast, {'Mike Myers', 'Eddie Murphy'});
      expect(profile.answeredKeys, {'movie:808'});
      expect(profile.genreWeights[16], 1.5);
      expect(profile.decadeWeights[2000], 0.5);
      expect(profile.languageWeights['en'], 1.0);
      expect(profile.effectiveYear, 2026);
    },
  );

  test(
    'buildQueue mixes personal signals and never shows answered titles',
    () async {
      await library.save(
        watchedEntry(
          id: 808,
          title: 'Shrek',
          collectionId: 10,
          collectionName: 'Shrek Collection',
          director: 'Andrew Adamson',
          cast: const ['Mike Myers'],
          loved: true,
          rating: 3,
        ),
      );
      const settings = AppSettings(
        profile: UserProfile(birthYear: 1990, countryCode: 'US'),
      );
      final items = await service.buildQueue(
        settings: settings,
        answeredKeys: const <String>{'movie:808'},
      );
      final keys = items.map((i) => i.key).toList();
      expect(keys, isNot(contains('movie:808')));
      expect(keys.toSet().length, keys.length);
      expect(items, isNotEmpty);

      // Franchise parts carry a collection reason.
      final shrek2 = items.firstWhere((i) => i.key == 'movie:809');
      expect(shrek2.candidate.source, 'collection');
      expect(shrek2.candidate.collectionId, 10);
      expect(shrek2.primaryReason, 'More from Shrek Collection');

      // Recommendations carry "Because you watched Shrek".
      final rec = items.firstWhere((i) => i.key == 'movie:500');
      expect(rec.primaryReason, 'Because you watched Shrek');

      // Director filmography is included with the director signal.
      expect(keys, contains('movie:700'));
      final directed = items.firstWhere((i) => i.key == 'movie:700');
      expect(directed.primaryReason, contains('Directed by'));

      // The franchise part should be near the top due to the strong bonus.
      expect(items.take(3).map((i) => i.key), contains('movie:809'));

      // TV discover entries are present and candidates keep display metadata.
      final show = items.firstWhere((i) => i.key == 'tv:300');
      expect(show.candidate.title, 'Discover Show');
      expect(show.candidate.posterPath, '/poster300.jpg');
      expect(show.candidate.releaseYear, 2005);

      // Wildcards appear for a large enough queue (~10%).
      final wildcards = items.where((i) => i.isWildcard).length;
      if (items.length >= 10) {
        expect(wildcards, greaterThanOrEqualTo(1));
      }
    },
  );

  test(
    'adds a famous spotlight title from a random non-favourite genre',
    () async {
      final spotlightQueries = <Map<String, dynamic>>[];
      client.handler = (path, query) {
        switch (path) {
          case '/genre/movie/list':
            return <String, dynamic>{
              'genres': [
                {'id': 27, 'name': 'Horror'},
                {'id': 35, 'name': 'Comedy'},
              ],
            };
          case '/genre/tv/list':
            return <String, dynamic>{
              'genres': [
                {'id': 18, 'name': 'Drama'},
              ],
            };
          case '/discover/movie':
            if (query?['vote_average.gte'] != null) {
              spotlightQueries.add(Map<String, dynamic>.from(query!));
              return <String, dynamic>{
                'page': 1,
                'total_pages': 1,
                'results': [
                  summary(
                    900,
                    'Famous Comedy',
                    popularity: 85,
                    votes: 5000,
                    genreIds: const [35],
                  ),
                ],
              };
            }
          case '/discover/tv':
            if (query?['vote_average.gte'] != null) {
              spotlightQueries.add(Map<String, dynamic>.from(query!));
              return <String, dynamic>{
                'page': 1,
                'total_pages': 1,
                'results': [
                  summary(
                    901,
                    'Famous Drama',
                    type: 'tv',
                    popularity: 75,
                    votes: 2000,
                    genreIds: const [18],
                  ),
                ],
              };
            }
        }
        return defaultHandler(path, query);
      };
      const settings = AppSettings(
        profile: UserProfile(
          favoriteGenreIds: [27],
          favoriteGenreNames: ['Horror'],
        ),
      );
      final items = await service.buildQueue(
        settings: settings,
        answeredKeys: const <String>{},
        limit: 80,
        random: math.Random(3),
      );
      expect(spotlightQueries, hasLength(2));
      final movieQuery = spotlightQueries.firstWhere(
        (q) => q['with_genres'] == '35',
      );
      expect(movieQuery['vote_count.gte'], '1000');
      expect(movieQuery['vote_average.gte'], '6.5');
      final tvQuery = spotlightQueries.firstWhere(
        (q) => q['with_genres'] == '18',
      );
      expect(tvQuery['vote_count.gte'], '300');
      expect(spotlightQueries.any((q) => q['with_genres'] == '27'), isFalse);

      final spotlights = items
          .where((i) => i.candidate.source == 'spotlight')
          .toList();
      expect(spotlights, isNotEmpty);
      expect(
        spotlights.any(
          (i) =>
              i.primaryReason == 'A famous Comedy pick' ||
              i.primaryReason == 'A famous Drama pick',
        ),
        isTrue,
      );
      final wildcardSpotlights = items.where(
        (i) => i.isWildcard && i.primaryReason.startsWith('A famous '),
      );
      expect(wildcardSpotlights, isNotEmpty);
    },
  );

  test('excludeKeys removes existing items for load-more pagination', () async {
    const settings = AppSettings();
    final first = await service.buildQueue(
      settings: settings,
      answeredKeys: const <String>{},
      limit: 4,
    );
    expect(first, hasLength(4));
    final firstKeys = first.map((i) => i.key).toSet();
    final second = await service.buildQueue(
      settings: settings,
      answeredKeys: const <String>{},
      excludeKeys: firstKeys,
      limit: 4,
    );
    expect(second, isNotEmpty);
    for (final item in second) {
      expect(firstKeys.contains(item.key), isFalse);
    }
  });

  test(
    'pageBatch walks into deeper discover pages past answered pools',
    () async {
      final requestedPages = <int>[];
      client.handler = (path, query) {
        final page = (query?['page'] as num?)?.toInt() ?? 1;
        switch (path) {
          case '/trending/all/week':
            return <String, dynamic>{
              'page': page,
              'total_pages': 10,
              'results': const <Map<String, dynamic>>[],
            };
          case '/discover/movie':
            requestedPages.add(page);
            return <String, dynamic>{
              'page': page,
              'total_pages': 20,
              'results': <Map<String, dynamic>>[
                summary(page * 100 + 1, 'Movie $page A'),
                summary(page * 100 + 2, 'Movie $page B'),
              ],
            };
          case '/discover/tv':
            requestedPages.add(page);
            return <String, dynamic>{
              'page': page,
              'total_pages': 20,
              'results': <Map<String, dynamic>>[
                summary(page * 1000 + 1, 'Show $page A', type: 'tv'),
              ],
            };
        }
        return <String, dynamic>{};
      };
      const settings = AppSettings();

      final first = await service.buildQueue(
        settings: settings,
        answeredKeys: const <String>{},
        pageBatch: 0,
        limit: 100,
      );
      final firstKeys = first.map((item) => item.key).toSet();
      expect(requestedPages, containsAll(<int>[1, 2]));
      expect(first, isNotEmpty);

      requestedPages.clear();
      final second = await service.buildQueue(
        settings: settings,
        answeredKeys: firstKeys,
        pageBatch: 1,
        limit: 100,
      );
      expect(requestedPages, containsAll(<int>[3, 4]));
      expect(second, isNotEmpty);
      for (final item in second) {
        expect(firstKeys.contains(item.key), isFalse);
      }
    },
  );

  test(
    'detailsFor shares in-flight requests and prefetch warms futures',
    () async {
      const settings = AppSettings();
      final items = await service.buildQueue(
        settings: settings,
        answeredKeys: const <String>{},
        limit: 8,
      );
      final first = items.first;
      final before = client.calls.length;
      await service.prefetch(items.take(6));
      final afterPrefetch = client.calls.length;
      expect(afterPrefetch, greaterThan(before));
      for (final item in items.take(6)) {
        final details = await service.detailsFor(item.candidate);
        expect(details.summary.id, item.candidate.tmdbId);
      }
      // No extra network calls: prefetch already resolved all six.
      expect(client.calls.length, afterPrefetch);

      // Calling detailsFor twice returns the same cached future.
      final again = service.detailsFor(first.candidate);
      final details = await again;
      expect(details.summary.id, first.candidate.tmdbId);
      expect(client.calls.length, afterPrefetch);
    },
  );

  test(
    'buildQueue throws when TMDB is unreachable and nothing is cached',
    () async {
      client.handler = (path, query) {
        throw const TmdbException.network();
      };
      await expectLater(
        service.buildQueue(
          settings: const AppSettings(),
          answeredKeys: const <String>{},
        ),
        throwsA(isA<TmdbException>()),
      );
    },
  );
}
