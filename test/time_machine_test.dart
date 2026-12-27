import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/db/metadata_cache_database.dart';
import 'package:reelback/data/time_machine_service.dart';
import 'package:reelback/data/tmdb/tmdb_client.dart';
import 'package:reelback/data/tmdb/tmdb_repository.dart';
import 'package:reelback/domain/profile_options.dart';
import 'package:reelback/domain/time_machine.dart';

class _ScriptedClient extends TmdbClient {
  _ScriptedClient(this.handler) : super(tokenProvider: () => 'fake-token');

  final Map<String, dynamic> Function(String path, Map<String, dynamic>? query)
  handler;

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
    String? token,
  }) async {
    return handler(path, query);
  }
}

Map<String, dynamic> _title(
  int id,
  String title, {
  String type = 'movie',
  required int year,
  int votes = 500,
  List<int> genreIds = const <int>[28],
}) {
  return <String, dynamic>{
    'id': id,
    if (type == 'tv') 'name': title else 'title': title,
    if (type == 'tv')
      'first_air_date': '$year-05-01'
    else
      'release_date': '$year-05-01',
    'poster_path': '/p$id.jpg',
    'overview': 'Overview $id',
    'vote_average': 8.0,
    'vote_count': votes,
    'popularity': 50,
    'genre_ids': genreIds,
    'original_language': 'en',
    'adult': false,
  };
}

Map<String, dynamic> _page(List<Map<String, dynamic>> results) {
  return <String, dynamic>{
    'page': 1,
    'total_pages': 1,
    'total_results': results.length,
    'results': results,
  };
}

void main() {
  group('buildTimeEras', () {
    test('builds childhood, teens, twenties and later decades', () {
      final eras = buildTimeEras(1990, currentYear: 2026);
      expect(eras.map((e) => e.label), [
        'Childhood',
        'Teens',
        'Twenties',
        'Thirties',
      ]);
      expect(eras[0].startAge, 5);
      expect(eras[0].endAge, 12);
      expect(eras[0].startYear, 1995);
      expect(eras[0].endYear, 2002);
      expect(eras[0].midpointAge, 9);
      expect(eras[0].watchYear, 1999);
      expect(eras[0].subtitle, 'Ages 5–12 · 1995–2002');

      expect(eras[1].startAge, 13);
      expect(eras[1].endAge, 19);
      expect(eras[1].startYear, 2003);
      expect(eras[1].endYear, 2009);
      expect(eras[1].midpointAge, 16);
      expect(eras[1].watchYear, 2006);

      expect(eras[2].startAge, 20);
      expect(eras[2].endAge, 29);
      expect(eras[2].startYear, 2010);
      expect(eras[2].endYear, 2019);
      expect(eras[2].watchYear, 2015);

      expect(eras[3].startAge, 30);
      expect(eras[3].endAge, 36);
      expect(eras[3].startYear, 2020);
      expect(eras[3].endYear, 2026);
      expect(eras[3].watchYear, 2023);
      expect(eras[3].yearRange, '2020–2026');
    });

    test('clips a young user to a single childhood era', () {
      final eras = buildTimeEras(2021, currentYear: 2026);
      expect(eras, hasLength(1));
      expect(eras.single.label, 'Childhood');
      expect(eras.single.startAge, 5);
      expect(eras.single.endAge, 5);
      expect(eras.single.startYear, 2026);
      expect(eras.single.endYear, 2026);
      expect(eras.single.ageRange, 'Age 5');
      expect(eras.single.yearRange, '2026');
      expect(eras.single.subtitle, 'Age 5 · 2026');
    });

    test('keeps toddler ages inside early childhood', () {
      final eras = buildTimeEras(2023, currentYear: 2026);
      expect(eras, hasLength(1));
      expect(eras.single.label, 'Childhood');
      expect(eras.single.startAge, 0);
      expect(eras.single.endAge, 3);
      expect(eras.single.startYear, 2023);
      expect(eras.single.endYear, 2026);
      expect(eras.single.midpointAge, 2);
    });

    test('starts a new decade for every additional ten years', () {
      final eras = buildTimeEras(1950, currentYear: 2026);
      expect(eras.map((e) => e.label), [
        'Childhood',
        'Teens',
        'Twenties',
        'Thirties',
        'Forties',
        'Fifties',
        'Sixties',
        'Seventies',
      ]);
      expect(eras.last.startAge, 70);
      expect(eras.last.endAge, 76);
      expect(eras.last.startYear, 2020);
      expect(eras.last.endYear, 2026);
    });

    test('clamps a future birth year safely', () {
      final eras = buildTimeEras(2030, currentYear: 2026);
      expect(eras, hasLength(1));
      expect(eras.single.startYear, 2026);
      expect(eras.single.endYear, 2026);
      expect(eras.single.startAge, 0);
      expect(eras.single.endAge, 0);
    });
  });

  group('profile option labels', () {
    test('resolves known codes and falls back to codes', () {
      expect(languageDisplayName('en'), 'English');
      expect(languageDisplayName('JA'), 'Japanese');
      expect(languageDisplayName('xx'), 'XX');
      expect(languageDisplayName(null), 'Any language');
      expect(countryDisplayName('US'), 'United States');
      expect(countryDisplayName('il'), 'Israel');
      expect(countryDisplayName('zz'), 'ZZ');
      expect(countryDisplayName(null), 'United States');
      expect(languageOptions.any((o) => o.code == 'en'), isTrue);
      expect(countryOptions.any((o) => o.code == 'US'), isTrue);
    });
  });

  group('TimeMachineService', () {
    late AppDatabase db;
    late MetadataCacheDatabase cacheDb;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      cacheDb = MetadataCacheDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
      await cacheDb.close();
    });

    test(
      'merges movies and TV within the era, dedupes and applies genres',
      () async {
        final calls = <Map<String, dynamic>>[];
        final client = _ScriptedClient((path, query) {
          calls.add(<String, dynamic>{'path': path, ...?query});
          final withGenres = query?['with_genres'];
          if (path == '/discover/movie') {
            if (withGenres != null) {
              return _page([
                _title(1, 'Toy Story', year: 1995, genreIds: [16]),
                _title(3, 'Genre Movie', year: 1998),
              ]);
            }
            return _page([
              _title(1, 'Toy Story', year: 1995),
              _title(9, 'Too Old', year: 1980),
              _title(10, 'Too New', year: 2010),
            ]);
          }
          if (path == '/discover/tv') {
            if (withGenres != null) {
              return _page([_title(4, 'Genre Show', type: 'tv', year: 1997)]);
            }
            return _page([
              _title(2, 'Era Show', type: 'tv', year: 1996),
              _title(2, 'Era Show duplicate', type: 'tv', year: 1996),
            ]);
          }
          return _page(const <Map<String, dynamic>>[]);
        });
        final service = TimeMachineService(
          tmdb: TmdbRepository(client: client, cacheDb: cacheDb),
        );
        final era = TimeEra(
          index: 0,
          label: 'Childhood',
          startAge: 5,
          endAge: 12,
          startYear: 1995,
          endYear: 2002,
          midpointAge: 9,
          watchYear: 1999,
        );

        final titles = await service.eraTitles(
          era,
          favoriteGenreIds: const <int>[28, 16, 12, 35],
        );

        expect(titles.map((t) => t.title), [
          'Toy Story',
          'Era Show',
          'Genre Movie',
          'Genre Show',
        ]);
        // Four calls: movies + TV general, movies + TV favourites (top 3 genres).
        expect(calls, hasLength(4));
        final movieCall = calls.firstWhere(
          (c) => c['path'] == '/discover/movie' && c['with_genres'] == null,
        );
        expect(movieCall['primary_release_date.gte'], '1995-01-01');
        expect(movieCall['primary_release_date.lte'], '2002-12-31');
        expect(movieCall['sort_by'], 'vote_count.desc');
        final tvCall = calls.firstWhere(
          (c) => c['path'] == '/discover/tv' && c['with_genres'] == null,
        );
        expect(tvCall['first_air_date.gte'], '1995-01-01');
        expect(tvCall['first_air_date.lte'], '2002-12-31');
        final genreCall = calls.firstWhere(
          (c) => c['with_genres'] != null && c['path'] == '/discover/movie',
        );
        expect(genreCall['with_genres'], '28|16|12');
      },
    );

    test('respects the limit', () async {
      final client = _ScriptedClient((path, query) {
        if (path == '/discover/movie') {
          return _page([
            for (var i = 1; i <= 10; i++) _title(i, 'Movie $i', year: 2000),
          ]);
        }
        return _page(const <Map<String, dynamic>>[]);
      });
      final service = TimeMachineService(
        tmdb: TmdbRepository(client: client, cacheDb: cacheDb),
      );
      final era = TimeEra(
        index: 1,
        label: 'Teens',
        startAge: 13,
        endAge: 19,
        startYear: 2000,
        endYear: 2009,
        midpointAge: 16,
        watchYear: 2006,
      );
      final titles = await service.eraTitles(era, limit: 3);
      expect(titles, hasLength(3));
    });

    test('returns partial results when one endpoint fails', () async {
      final client = _ScriptedClient((path, query) {
        if (path == '/discover/movie') {
          return _page([_title(1, 'Movie', year: 2000)]);
        }
        throw const TmdbException.network();
      });
      final service = TimeMachineService(
        tmdb: TmdbRepository(client: client, cacheDb: cacheDb),
      );
      final era = TimeEra(
        index: 0,
        label: 'Childhood',
        startAge: 5,
        endAge: 12,
        startYear: 1998,
        endYear: 2004,
        midpointAge: 9,
        watchYear: 2000,
      );
      final titles = await service.eraTitles(era);
      expect(titles.map((t) => t.title), ['Movie']);
    });

    test('throws when every endpoint fails', () async {
      final client = _ScriptedClient((path, query) {
        throw const TmdbException.network('offline');
      });
      final service = TimeMachineService(
        tmdb: TmdbRepository(client: client, cacheDb: cacheDb),
      );
      final era = TimeEra(
        index: 0,
        label: 'Childhood',
        startAge: 5,
        endAge: 12,
        startYear: 1998,
        endYear: 2004,
        midpointAge: 9,
        watchYear: 2000,
      );
      await expectLater(service.eraTitles(era), throwsA(isA<TmdbException>()));
    });
  });
}
