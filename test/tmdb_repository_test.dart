import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/db/metadata_cache_database.dart';
import 'package:reelback/data/tmdb/tmdb_client.dart';
import 'package:reelback/data/tmdb/tmdb_repository.dart';
import 'package:reelback/domain/models.dart';

/// Scriptable client that never touches the network.
class FakeTmdbClient extends TmdbClient {
  FakeTmdbClient() : super(tokenProvider: () => 'fake-token');

  final List<String> calls = <String>[];
  final Map<String, Map<String, dynamic>> responses =
      <String, Map<String, dynamic>>{};
  TmdbException? error;

  void respond(String path, Map<String, dynamic> json) {
    responses[path] = json;
  }

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
    String? token,
  }) async {
    calls.add(path);
    final failure = error;
    if (failure != null) throw failure;
    final payload = responses[path];
    if (payload == null) {
      throw TmdbException('No fake response for $path', statusCode: 404);
    }
    return payload;
  }
}

Map<String, dynamic> movieJson({String title = 'Shrek'}) => <String, dynamic>{
  'id': 808,
  'title': title,
  'original_title': title,
  'release_date': '2001-05-18',
  'overview': 'An ogre.',
  'poster_path': '/shrek.jpg',
  'genre_ids': [16, 35],
  'original_language': 'en',
  'runtime': 90,
  'genres': [
    {'id': 16, 'name': 'Animation'},
  ],
  'credits': {
    'cast': [
      {'id': 1, 'name': 'Mike Myers', 'character': 'Shrek', 'order': 0},
    ],
    'crew': [
      {'id': 2, 'name': 'Andrew Adamson', 'job': 'Director'},
    ],
  },
  'recommendations': {
    'results': [
      {'id': 809, 'title': 'Shrek 2', 'release_date': '2004-05-19'},
      {'id': 808, 'title': 'Shrek'},
    ],
  },
  'belongs_to_collection': {'id': 10, 'name': 'Shrek Collection'},
  'watch/providers': {
    'results': {
      'US': {
        'link': 'https://example.test/watch',
        'flatrate': [
          {'provider_id': 8, 'provider_name': 'Netflix', 'display_priority': 1},
        ],
      },
    },
  },
  'videos': {
    'results': [
      {
        'key': 'abc',
        'site': 'YouTube',
        'type': 'Trailer',
        'name': 'Trailer',
        'official': true,
      },
    ],
  },
  'external_ids': {'imdb_id': 'tt0126029'},
};

void main() {
  late MetadataCacheDatabase db;
  late FakeTmdbClient client;
  late DateTime now;
  late TmdbRepository repo;

  setUp(() {
    db = MetadataCacheDatabase(NativeDatabase.memory());
    client = FakeTmdbClient();
    now = DateTime(2026, 1, 1);
    repo = TmdbRepository(client: client, cacheDb: db, clock: () => now);
  });

  tearDown(() async {
    await db.close();
  });

  test('details are cached and only refetched after 180 days', () async {
    client.respond('/movie/808', movieJson());
    final first = await repo.details(MediaType.movie, 808);
    expect(first.summary.title, 'Shrek');
    expect(first.genres.single.name, 'Animation');
    expect(first.cast.single.name, 'Mike Myers');
    expect(first.director, 'Andrew Adamson');
    expect(first.collectionId, 10);
    expect(first.trailer?.key, 'abc');
    expect(first.imdbId, 'tt0126029');
    expect(first.providersFor('US')?.flatrate.single.name, 'Netflix');
    expect(first.recommendations.map((t) => t.title), ['Shrek 2']);
    expect(client.calls, ['/movie/808']);

    // Still fresh one day short of six months.
    now = now.add(const Duration(days: 179));
    await repo.details(MediaType.movie, 808);
    expect(client.calls, hasLength(1));

    // Refreshes before six months are up (180 days reached).
    now = now.add(const Duration(days: 2));
    client.respond('/movie/808', movieJson(title: 'Shrek (refreshed)'));
    final refreshed = await repo.details(MediaType.movie, 808);
    expect(client.calls, hasLength(2));
    expect(refreshed.summary.title, 'Shrek (refreshed)');
  });

  test('forceRefresh bypasses the cache', () async {
    client.respond('/movie/808', movieJson());
    await repo.details(MediaType.movie, 808);
    await repo.details(MediaType.movie, 808, forceRefresh: true);
    expect(client.calls, hasLength(2));
  });

  test(
    'stale cache is served when refresh fails with a network error',
    () async {
      client.respond('/movie/808', movieJson());
      await repo.details(MediaType.movie, 808);
      now = now.add(const Duration(days: 200));
      client.error = const TmdbException.network();

      final stale = await repo.details(MediaType.movie, 808);
      expect(stale.summary.title, 'Shrek');
      expect(client.calls, hasLength(2));
    },
  );

  test(
    'network failure without cache propagates and does not poison cache',
    () async {
      client.error = const TmdbException.network();
      await expectLater(
        repo.details(MediaType.movie, 808),
        throwsA(isA<TmdbException>()),
      );
      expect(await db.select(db.metadataCache).get(), isEmpty);

      client.error = null;
      client.respond('/movie/808', movieJson());
      final ok = await repo.details(MediaType.movie, 808);
      expect(ok.summary.title, 'Shrek');
    },
  );

  test('list endpoints expire after 24 hours', () async {
    client.respond('/search/multi', <String, dynamic>{
      'page': 1,
      'total_pages': 2,
      'total_results': 3,
      'results': [
        {'id': 808, 'media_type': 'movie', 'title': 'Shrek'},
        {'id': 1, 'media_type': 'person', 'name': 'Someone'},
        {'id': 1396, 'media_type': 'tv', 'name': 'Breaking Bad'},
      ],
    });
    final page = await repo.search('shrek');
    expect(page.results.map((t) => t.title), ['Shrek', 'Breaking Bad']);
    expect(page.results.last.mediaType, MediaType.tv);
    expect(page.hasMore, isTrue);
    await repo.search('shrek');
    expect(client.calls, hasLength(1));

    now = now.add(const Duration(hours: 25));
    await repo.search('shrek');
    expect(client.calls, hasLength(2));

    // Blank queries never hit the network.
    expect((await repo.search('   ')).results, isEmpty);
    expect(client.calls, hasLength(2));
  });

  test('findByImdb returns movies and shows and caches the lookup', () async {
    client.respond('/find/tt0126029', <String, dynamic>{
      'movie_results': [
        {'id': 808, 'title': 'Shrek', 'release_date': '2001-05-18'},
      ],
      'tv_results': [
        {'id': 5, 'name': 'Shrek Show', 'first_air_date': '2005-01-01'},
      ],
    });
    final results = await repo.findByImdb('TT0126029');
    expect(results, hasLength(2));
    expect(results.first.mediaType, MediaType.movie);
    expect(results.last.mediaType, MediaType.tv);
    expect(results.last.title, 'Shrek Show');
    await repo.findByImdb('tt0126029');
    expect(client.calls, hasLength(1));
  });

  test('genre lists merge movie and TV genres without duplicates', () async {
    client.respond('/genre/movie/list', <String, dynamic>{
      'genres': [
        {'id': 18, 'name': 'Drama'},
        {'id': 28, 'name': 'Action'},
      ],
    });
    client.respond('/genre/tv/list', <String, dynamic>{
      'genres': [
        {'id': 18, 'name': 'Drama'},
        {'id': 10765, 'name': 'Sci-Fi & Fantasy'},
      ],
    });
    final map = await repo.genreMap();
    expect(map, {18: 'Drama', 28: 'Action', 10765: 'Sci-Fi & Fantasy'});
  });

  test('invalidateAll and pruneOlderThan clear the cache', () async {
    client.respond('/movie/808', movieJson());
    await repo.details(MediaType.movie, 808);
    await repo.details(MediaType.movie, 808, forceRefresh: true);
    expect(await db.select(db.metadataCache).get(), hasLength(1));

    now = now.add(const Duration(days: 200));
    client.respond('/movie/808', movieJson(title: 'Shrek refreshed'));
    await repo.details(MediaType.movie, 808);
    expect(await repo.pruneOlderThan(const Duration(days: 180)), 0);

    now = now.add(const Duration(days: 200));
    await repo.invalidateAll();
    expect(await db.select(db.metadataCache).get(), isEmpty);
  });

  test('season episodes are parsed, sorted, deduped and cached', () async {
    client.respond('/tv/1396/season/2', <String, dynamic>{
      'season_number': 2,
      'episodes': <dynamic>[
        <String, dynamic>{
          'season_number': 2,
          'episode_number': 3,
          'name': 'Bit by a Dead Bee',
          'air_date': '2009-03-15',
          'overview': 'Walt and Jesse clean up.',
          'runtime': 47,
          'still_path': '/ep3.jpg',
        },
        <String, dynamic>{
          'season_number': 2,
          'episode_number': 1,
          'name': 'Seven Thirty-Seven',
          'air_date': '2009-03-08',
        },
        <String, dynamic>{'episode_number': 1, 'name': 'Duplicate'},
        <String, dynamic>{'episode_number': 0, 'name': 'Invalid'},
      ],
    });

    final episodes = await repo.seasonEpisodes(1396, 2);
    expect(episodes.map((e) => e.episodeNumber), <int>[1, 3]);
    expect(episodes.last.name, 'Bit by a Dead Bee');
    expect(episodes.last.airDate, '2009-03-15');
    expect(episodes.last.runtime, 47);
    expect(episodes.last.stillPath, '/ep3.jpg');
    expect(client.calls, ['/tv/1396/season/2']);

    // Cached for up to 180 days.
    now = now.add(const Duration(days: 179));
    await repo.seasonEpisodes(1396, 2);
    expect(client.calls, hasLength(1));

    now = now.add(const Duration(days: 2));
    client.respond('/tv/1396/season/2', <String, dynamic>{
      'episodes': <dynamic>[
        <String, dynamic>{'season_number': 2, 'episode_number': 2},
      ],
    });
    final refreshed = await repo.seasonEpisodes(1396, 2);
    expect(client.calls, hasLength(2));
    expect(refreshed.single.episodeNumber, 2);

    // forceRefresh bypasses the cache and invalid parameters skip the network.
    await repo.seasonEpisodes(1396, 2, forceRefresh: true);
    expect(client.calls, hasLength(3));
    expect(await repo.seasonEpisodes(0, 1), isEmpty);
    expect(await repo.seasonEpisodes(1396, -1), isEmpty);
    expect(client.calls, hasLength(3));
  });

  test('collection details are parsed', () async {
    client.respond('/collection/10', <String, dynamic>{
      'id': 10,
      'name': 'Shrek Collection',
      'parts': [
        {'id': 808, 'title': 'Shrek', 'release_date': '2001-05-18'},
        {'id': 809, 'title': 'Shrek 2', 'release_date': '2004-05-19'},
      ],
    });
    final collection = await repo.collection(10);
    expect(collection.name, 'Shrek Collection');
    expect(collection.parts.map((p) => p.title), ['Shrek', 'Shrek 2']);
  });
}
