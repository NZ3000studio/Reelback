import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/db/metadata_cache_database.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/recommendations_service.dart';
import 'package:reelback/data/tmdb/tmdb_client.dart';
import 'package:reelback/data/tmdb/tmdb_models.dart';
import 'package:reelback/data/tmdb/tmdb_repository.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/domain/recommendations.dart';
import 'package:reelback/features/me/me_screen.dart';
import 'package:reelback/features/recommendations/recommendations_screen.dart';
import 'package:reelback/state/providers.dart';

LibraryEntry _entry({
  required int id,
  required String title,
  MediaType mediaType = MediaType.movie,
  EntryStatus status = EntryStatus.watched,
  bool loved = false,
  double? rating,
  int rewatchCount = 0,
  DateTime? updatedAt,
}) {
  final at = updatedAt ?? DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: id,
    mediaType: mediaType,
    status: status,
    title: title,
    releaseYear: 2001,
    loved: loved,
    rating: rating,
    rewatchCount: rewatchCount,
    addedAt: at,
    updatedAt: at,
  );
}

FeedCandidate _candidate(
  int id,
  String title, {
  MediaType mediaType = MediaType.movie,
  int year = 2005,
}) {
  return FeedCandidate(
    tmdbId: id,
    mediaType: mediaType,
    title: title,
    releaseYear: year,
    posterPath: null,
    voteAverage: 7.8,
    voteCount: 500,
  );
}

TmdbTitle _tmdbTitle(
  int id,
  String title, {
  MediaType mediaType = MediaType.movie,
  String date = '2005-01-01',
}) {
  return TmdbTitle(
    id: id,
    mediaType: mediaType,
    title: title,
    releaseDate: date,
    overview: 'Overview of $title',
    voteAverage: 7.5,
    voteCount: 500,
    popularity: 40,
  );
}

TmdbDetails _details(
  int id,
  String title, {
  List<TmdbTitle> recommendations = const <TmdbTitle>[],
}) {
  return TmdbDetails(
    summary: _tmdbTitle(id, title),
    recommendations: recommendations,
  );
}

class _ScriptedClient extends TmdbClient {
  _ScriptedClient(this.handler) : super(tokenProvider: () => 'fake-token');

  Map<String, dynamic> Function(String path) handler;
  final List<String> calls = <String>[];

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
    String? token,
  }) async {
    calls.add(path);
    return handler(path);
  }
}

class _FakeTmdbRepository implements TmdbRepository {
  final Map<String, TmdbDetails> responses = <String, TmdbDetails>{};
  final Map<String, Object> failures = <String, Object>{};
  final List<String> calls = <String>[];
  final List<bool> forceFlags = <bool>[];

  void respond(MediaType type, int id, TmdbDetails details) {
    responses['${type.key}:$id'] = details;
  }

  @override
  Future<TmdbDetails> details(
    MediaType type,
    int id, {
    bool forceRefresh = false,
  }) async {
    final key = '${type.key}:$id';
    calls.add(key);
    forceFlags.add(forceRefresh);
    final failure = failures[key];
    if (failure != null) throw failure;
    final details = responses[key];
    if (details == null) {
      throw TmdbException('No fake details for $key', statusCode: 404);
    }
    return details;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required AppDatabase db,
  required TmdbRepository tmdb,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        tmdbRepositoryProvider.overrideWithValue(tmdb),
      ],
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: const RecommendationsScreen(),
      ),
    ),
  );
  for (var i = 0; i < 14; i++) {
    await tester.pump(const Duration(milliseconds: 25));
  }
}

Future<void> _cleanup(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

void main() {
  group('recommendation rows domain', () {
    test('favourites are watched titles that are loved or rated 8/10+', () {
      expect(
        isRecommendationFavourite(_entry(id: 1, title: 'Loved', loved: true)),
        isTrue,
      );
      expect(
        isRecommendationFavourite(_entry(id: 2, title: 'High', rating: 4.5)),
        isTrue,
      );
      expect(
        isRecommendationFavourite(_entry(id: 3, title: 'Edge', rating: 4.0)),
        isTrue,
      );
      expect(
        isRecommendationFavourite(_entry(id: 4, title: 'Mid', rating: 3.5)),
        isFalse,
      );
      expect(
        isRecommendationFavourite(_entry(id: 5, title: 'Unrated watched')),
        isFalse,
      );
      expect(
        isRecommendationFavourite(
          _entry(
            id: 6,
            title: 'Want loved',
            status: EntryStatus.want,
            loved: true,
          ),
        ),
        isFalse,
      );
      expect(
        isRecommendationFavourite(_entry(id: 7, title: '   ', loved: true)),
        isFalse,
      );
    });

    test('seeds order by love, rating, rewatches and recency', () {
      final seeds = recommendationSeeds(<LibraryEntry>[
        _entry(id: 1, title: 'Rated 8', rating: 4.0),
        _entry(id: 2, title: 'Loved Low', loved: true, rating: 3.0),
        _entry(id: 3, title: 'Loved High', loved: true, rating: 4.5),
        _entry(id: 4, title: 'Not favourite', rating: 3.0),
        _entry(id: 5, title: 'Rewatched 8', rating: 4.0, rewatchCount: 2),
      ]);
      expect(seeds.map((e) => e.title).toList(), <String>[
        'Loved High',
        'Loved Low',
        'Rewatched 8',
        'Rated 8',
      ]);
      expect(recommendationSeeds(seeds, limit: 2).length, 2);
      expect(recommendationSeeds(seeds, limit: 0), isEmpty);
    });

    test('row titles and reasons reflect the favourite signal', () {
      final loved = _entry(
        id: 1,
        title: 'Shrek',
        loved: true,
        rating: 5.0,
        rewatchCount: 2,
      );
      expect(recommendationRowTitle(loved), 'Because you loved Shrek');
      expect(
        recommendationSeedReason(loved),
        'Loved · rated 10/10 · rewatched 2×',
      );

      final rated = _entry(id: 2, title: 'Heat', rating: 4.0);
      expect(recommendationRowTitle(rated), 'Because you rated Heat 8/10');
      expect(recommendationSeedReason(rated), 'rated 8/10');
    });

    test('build rows omit library titles and dedupe across rows', () {
      final entries = <LibraryEntry>[
        _entry(id: 1, title: 'Seed One', loved: true),
        _entry(id: 2, title: 'Seed Two', rating: 4.5),
        _entry(id: 3, title: 'Already Want', status: EntryStatus.want),
      ];
      final rows = buildRecommendationRows(
        entries: entries,
        recommendationsBySeed: <String, List<FeedCandidate>>{
          'movie:1': <FeedCandidate>[
            _candidate(3, 'Already Want'),
            _candidate(1, 'Seed One'),
            _candidate(10, 'Fresh Ten'),
            _candidate(10, 'Fresh Ten duplicate'),
            _candidate(0, 'Invalid'),
            _candidate(11, '  '),
            _candidate(12, 'Fresh Twelve'),
          ],
          'movie:2': <FeedCandidate>[
            _candidate(10, 'Fresh Ten'),
            _candidate(20, 'Fresh Twenty', mediaType: MediaType.tv),
          ],
        },
      );
      expect(rows.length, 2);
      expect(rows[0].items.map((c) => c.tmdbId).toList(), <int>[10, 12]);
      expect(rows[1].items.map((c) => c.tmdbId).toList(), <int>[20]);
      expect(rows[1].items.single.mediaType, MediaType.tv);
      expect(rows[0].title, 'Because you loved Seed One');
    });

    test('build rows respect row and item limits and omit empty rows', () {
      final entries = <LibraryEntry>[
        _entry(id: 1, title: 'First', loved: true),
        _entry(id: 2, title: 'Second', loved: true),
        _entry(id: 3, title: 'Third', loved: true),
      ];
      final rows = buildRecommendationRows(
        entries: entries,
        recommendationsBySeed: <String, List<FeedCandidate>>{
          'movie:1': <FeedCandidate>[
            _candidate(10, 'A'),
            _candidate(11, 'B'),
            _candidate(12, 'C'),
          ],
          'movie:2': const <FeedCandidate>[],
          'movie:3': <FeedCandidate>[_candidate(30, 'D')],
        },
        maxRows: 3,
        itemsPerRow: 2,
      );
      expect(rows.length, 2);
      expect(rows.first.items.length, 2);
      expect(rows.last.seed.tmdbId, 3);
      expect(
        buildRecommendationRows(
          entries: entries,
          recommendationsBySeed: const <String, List<FeedCandidate>>{},
        ),
        isEmpty,
      );
    });
  });

  group('RecommendationsService', () {
    late MetadataCacheDatabase cacheDb;
    late _ScriptedClient client;
    late DateTime now;
    late TmdbRepository tmdb;
    late RecommendationsService service;

    setUp(() {
      cacheDb = MetadataCacheDatabase(NativeDatabase.memory());
      now = DateTime(2026, 1, 1);
      client = _ScriptedClient((path) => <String, dynamic>{});
      tmdb = TmdbRepository(client: client, cacheDb: cacheDb, clock: () => now);
      service = RecommendationsService(tmdb: tmdb);
    });

    tearDown(() async {
      await cacheDb.close();
    });

    test('fetches details for favourites and filters fresh titles', () async {
      final entries = <LibraryEntry>[
        _entry(id: 808, title: 'Shrek', loved: true),
        _entry(id: 809, title: 'Shrek 2', rating: 4.5),
        _entry(id: 900, title: 'Just Wanted', status: EntryStatus.want),
      ];
      client.handler = (path) {
        if (path == '/movie/808') {
          return <String, dynamic>{
            ..._details(808, 'Shrek').summary.toJson(),
            'recommendations': {
              'results': <Map<String, dynamic>>[
                _tmdbTitle(809, 'Shrek 2').toJson(),
                _tmdbTitle(901, 'Puss in Boots').toJson(),
              ],
            },
          };
        }
        if (path == '/movie/809') {
          return <String, dynamic>{
            ..._details(809, 'Shrek 2').summary.toJson(),
            'recommendations': {
              'results': <Map<String, dynamic>>[
                _tmdbTitle(901, 'Puss in Boots').toJson(),
                _tmdbTitle(902, 'Megamind').toJson(),
              ],
            },
          };
        }
        throw const TmdbException('Unexpected path');
      };

      final rows = await service.buildRows(entries: entries);
      expect(client.calls, <String>['/movie/808', '/movie/809']);
      expect(rows.length, 2);
      expect(rows[0].seed.title, 'Shrek');
      expect(rows[0].title, 'Because you loved Shrek');
      expect(rows[0].items.map((c) => c.title).toList(), <String>[
        'Puss in Boots',
      ]);
      expect(rows[1].seed.title, 'Shrek 2');
      expect(rows[1].items.map((c) => c.title).toList(), <String>['Megamind']);
      expect(rows[0].items.single.source, 'recommendations');
      expect(rows[0].items.single.reasonTitle, 'Shrek');
    });

    test('partial failure keeps rows from favourites that loaded', () async {
      final entries = <LibraryEntry>[
        _entry(id: 1, title: 'Loved One', loved: true),
        _entry(id: 2, title: 'Loved Two', loved: true),
      ];
      client.handler = (path) {
        if (path == '/movie/2') {
          throw const TmdbException.network();
        }
        return <String, dynamic>{
          ..._details(1, 'Loved One').summary.toJson(),
          'recommendations': {
            'results': <Map<String, dynamic>>[
              _tmdbTitle(10, 'Fresh One').toJson(),
            ],
          },
        };
      };
      final rows = await service.buildRows(entries: entries);
      expect(rows.length, 1);
      expect(rows.single.seed.title, 'Loved One');
      expect(rows.single.items.single.title, 'Fresh One');
    });

    test('throws when every favourite fails', () async {
      final entries = <LibraryEntry>[
        _entry(id: 1, title: 'Loved One', loved: true),
      ];
      client.handler = (path) => throw const TmdbException.network();
      await expectLater(
        service.buildRows(entries: entries),
        throwsA(isA<TmdbException>()),
      );
    });

    test('offline revisit uses stale cached details', () async {
      final entries = <LibraryEntry>[
        _entry(id: 1, title: 'Loved One', loved: true),
      ];
      client.handler = (path) => <String, dynamic>{
        ..._details(1, 'Loved One').summary.toJson(),
        'recommendations': {
          'results': <Map<String, dynamic>>[
            _tmdbTitle(10, 'Fresh One').toJson(),
          ],
        },
      };
      final first = await service.buildRows(entries: entries);
      expect(first.single.items.single.title, 'Fresh One');

      now = now.add(const Duration(days: 400));
      client.handler = (path) => throw const TmdbException.network();
      final offline = await service.buildRows(entries: entries);
      expect(offline.single.items.single.title, 'Fresh One');

      // A forced refresh tries the network again and still falls back to the
      // stale cached details when offline.
      final callsBefore = client.calls.length;
      final forced = await service.buildRows(
        entries: entries,
        forceRefresh: true,
      );
      expect(client.calls.length, greaterThan(callsBefore));
      expect(forced.single.items.single.title, 'Fresh One');
    });

    test('no favourite seeds short-circuits without network', () async {
      final entries = <LibraryEntry>[
        _entry(id: 1, title: 'Unrated watched'),
        _entry(
          id: 2,
          title: 'Wanted loved',
          status: EntryStatus.want,
          loved: true,
        ),
      ];
      final rows = await service.buildRows(entries: entries);
      expect(rows, isEmpty);
      expect(client.calls, isEmpty);
    });
  });

  group('RecommendationsScreen', () {
    testWidgets('shows Because you loved rows and adds a pick to watchlist', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final library = LibraryRepository(db: db);
      await library.save(
        _entry(
          id: 808,
          title: 'Shrek',
          loved: true,
          rating: 5.0,
          rewatchCount: 1,
        ),
      );
      final tmdb = _FakeTmdbRepository()
        ..respond(
          MediaType.movie,
          808,
          _details(
            808,
            'Shrek',
            recommendations: <TmdbTitle>[
              _tmdbTitle(809, 'Shrek 2'),
              _tmdbTitle(810, 'Puss in Boots', date: '2011-10-28'),
            ],
          ),
        );

      await _pumpScreen(tester, db: db, tmdb: tmdb);

      expect(find.byKey(const Key('recommendations-screen')), findsOneWidget);
      expect(find.text('Because you loved…'), findsOneWidget);
      expect(find.text('Because you loved Shrek'), findsOneWidget);
      expect(find.text('Loved · rated 10/10 · rewatched 1×'), findsOneWidget);
      expect(find.byKey(const Key('rec-card-movie:809')), findsOneWidget);
      expect(find.byKey(const Key('rec-card-movie:810')), findsOneWidget);

      await tester.tap(find.byKey(const Key('rec-want-movie:809')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final saved = await library.byKey(809, MediaType.movie);
      expect(saved, isNotNull);
      expect(saved!.status, EntryStatus.want);
      expect(saved.source, 'recommendations');
      expect(find.textContaining('Added “Shrek 2”'), findsOneWidget);

      // The answered title disappears from the row after the library updates.
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
      expect(find.byKey(const Key('rec-card-movie:809')), findsNothing);
      expect(find.byKey(const Key('rec-card-movie:810')), findsOneWidget);

      await _cleanup(tester);
    });

    testWidgets('shows the no-favourites empty state without calling TMDB', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final tmdb = _FakeTmdbRepository();

      await _pumpScreen(tester, db: db, tmdb: tmdb);

      expect(
        find.byKey(const Key('recommendations-no-favourites')),
        findsOneWidget,
      );
      expect(find.text('Love a few titles first'), findsOneWidget);
      expect(tmdb.calls, isEmpty);

      await _cleanup(tester);
    });

    testWidgets('shows the no-fresh-picks state when nothing new remains', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final library = LibraryRepository(db: db);
      await library.save(_entry(id: 808, title: 'Shrek', loved: true));
      final tmdb = _FakeTmdbRepository()
        ..respond(
          MediaType.movie,
          808,
          _details(
            808,
            'Shrek',
            recommendations: <TmdbTitle>[_tmdbTitle(808, 'Shrek')],
          ),
        );

      await _pumpScreen(tester, db: db, tmdb: tmdb);

      expect(find.byKey(const Key('recommendations-empty')), findsOneWidget);
      expect(find.text('No new picks yet'), findsOneWidget);

      await _cleanup(tester);
    });

    testWidgets('shows an error with retry that recovers', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final library = LibraryRepository(db: db);
      await library.save(_entry(id: 808, title: 'Shrek', loved: true));
      final tmdb = _FakeTmdbRepository()
        ..failures['movie:808'] = const TmdbException.network();

      await _pumpScreen(tester, db: db, tmdb: tmdb);

      expect(find.text('Couldn’t fetch recommendations'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      tmdb.failures.clear();
      tmdb.respond(
        MediaType.movie,
        808,
        _details(
          808,
          'Shrek',
          recommendations: <TmdbTitle>[_tmdbTitle(809, 'Shrek 2')],
        ),
      );
      await tester.tap(find.text('Try again'));
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 25));
      }

      expect(find.text('Because you loved Shrek'), findsOneWidget);
      expect(find.text('Shrek 2'), findsOneWidget);
      expect(find.text('Recommendations refreshed'), findsOneWidget);

      await _cleanup(tester);
    });

    testWidgets('refresh button forces a fresh TMDB load', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final library = LibraryRepository(db: db);
      await library.save(_entry(id: 808, title: 'Shrek', loved: true));
      final tmdb = _FakeTmdbRepository()
        ..respond(
          MediaType.movie,
          808,
          _details(
            808,
            'Shrek',
            recommendations: <TmdbTitle>[_tmdbTitle(809, 'Shrek 2')],
          ),
        );

      await _pumpScreen(tester, db: db, tmdb: tmdb);
      expect(tmdb.forceFlags, <bool>[false]);

      await tester.tap(find.byKey(const Key('recommendations-refresh')));
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 25));
      }

      expect(tmdb.forceFlags, <bool>[false, true]);
      expect(find.text('Recommendations refreshed'), findsOneWidget);

      await _cleanup(tester);
    });

    testWidgets('tapping a recommendation opens its title page route', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final library = LibraryRepository(db: db);
      await library.save(_entry(id: 808, title: 'Shrek', loved: true));
      final tmdb = _FakeTmdbRepository()
        ..respond(
          MediaType.movie,
          808,
          _details(
            808,
            'Shrek',
            recommendations: <TmdbTitle>[_tmdbTitle(809, 'Shrek 2')],
          ),
        );
      final router = GoRouter(
        initialLocation: '/recommendations',
        routes: <RouteBase>[
          GoRoute(
            path: '/recommendations',
            builder: (context, state) => const RecommendationsScreen(),
          ),
          GoRoute(
            path: '/title/:type/:id',
            builder: (context, state) => Scaffold(
              body: Text(
                '${state.pathParameters['type']}:${state.pathParameters['id']}',
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            tmdbRepositoryProvider.overrideWithValue(tmdb),
          ],
          child: MaterialApp.router(
            theme: AppTheme.dark(),
            routerConfig: router,
          ),
        ),
      );
      for (var i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 25));
      }

      final card = find.byKey(const Key('rec-card-movie:809'));
      expect(card, findsOneWidget);
      await tester.tap(card);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('movie:809'), findsOneWidget);

      await _cleanup(tester);
    });

    testWidgets('Me card opens the recommendations route', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final router = GoRouter(
        initialLocation: '/',
        routes: <RouteBase>[
          GoRoute(path: '/', builder: (context, state) => const MeScreen()),
          GoRoute(
            path: '/recommendations',
            builder: (context, state) =>
                const Scaffold(body: Text('Recommendations route')),
          ),
          GoRoute(
            path: '/me/:section',
            builder: (context, state) =>
                Scaffold(body: Text(state.pathParameters['section'] ?? '')),
          ),
          GoRoute(
            path: '/lists',
            builder: (context, state) => const Scaffold(body: Text('Lists')),
          ),
          GoRoute(
            path: '/watchlist',
            builder: (context, state) =>
                const Scaffold(body: Text('Watchlist')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            tmdbRepositoryProvider.overrideWithValue(_FakeTmdbRepository()),
          ],
          child: MaterialApp.router(
            theme: AppTheme.dark(),
            routerConfig: router,
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 25));
      }

      final card = find.byKey(const Key('me-recommendations'));
      await tester.ensureVisible(card);
      await tester.pump();
      await tester.tap(card);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Recommendations route'), findsOneWidget);

      await _cleanup(tester);
    });
  });

  test('app router registers the recommendations route', () {
    final source = File('lib/router/app_router.dart').readAsStringSync();
    expect(source, contains("path: '/recommendations'"));
    expect(source, contains('RecommendationsScreen'));
  });
}
