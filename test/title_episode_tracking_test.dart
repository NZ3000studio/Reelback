import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/tmdb/tmdb_client.dart';
import 'package:reelback/data/tmdb/tmdb_models.dart';
import 'package:reelback/data/tmdb/tmdb_repository.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/features/title/title_page.dart';
import 'package:reelback/state/providers.dart';

class _FakeTmdb implements TmdbRepository {
  _FakeTmdb();

  bool failSeason = false;

  @override
  Future<TmdbDetails> details(
    MediaType type,
    int id, {
    bool forceRefresh = false,
  }) async {
    return TmdbDetails(
      summary: TmdbTitle(
        id: id,
        mediaType: MediaType.tv,
        title: 'Epic Show',
        releaseDate: '2020-01-01',
      ),
      numberOfSeasons: 2,
      numberOfEpisodes: 4,
      seasons: const <TmdbSeason>[
        TmdbSeason(seasonNumber: 1, name: 'Season 1', episodeCount: 2),
        TmdbSeason(seasonNumber: 2, name: 'Season 2', episodeCount: 2),
      ],
    );
  }

  @override
  Future<List<TmdbEpisode>> seasonEpisodes(
    int tvId,
    int seasonNumber, {
    bool forceRefresh = false,
  }) async {
    if (failSeason) throw const TmdbException.network();
    final prefix = seasonNumber == 1 ? 'One' : 'Two';
    return <TmdbEpisode>[
      TmdbEpisode(
        seasonNumber: seasonNumber,
        episodeNumber: 1,
        name: '$prefix First',
        airDate: '2020-01-01',
      ),
      TmdbEpisode(
        seasonNumber: seasonNumber,
        episodeNumber: 2,
        name: '$prefix Second',
        airDate: '2020-01-08',
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

LibraryEntry _entry({
  List<int>? watchedSeasons,
  Map<int, List<int>>? episodes,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: 1,
    mediaType: MediaType.tv,
    status: EntryStatus.watched,
    title: 'Epic Show',
    releaseYear: 2020,
    seasons: const <SeasonInfo>[
      SeasonInfo(number: 1, name: 'Season 1', episodeCount: 2),
      SeasonInfo(number: 2, name: 'Season 2', episodeCount: 2),
    ],
    watchedSeasons: watchedSeasons,
    watchedEpisodes: episodes,
    addedAt: at,
    updatedAt: at,
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required AppDatabase db,
  required _FakeTmdb tmdb,
}) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        tmdbRepositoryProvider.overrideWithValue(tmdb),
      ],
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: const TitlePage(mediaType: MediaType.tv, tmdbId: 1),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _cleanup(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

void main() {
  testWidgets('expand a season and toggle individual episodes', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    final tmdb = _FakeTmdb();
    await library.save(_entry(watchedSeasons: const <int>[1]));

    await _pump(tester, db: db, tmdb: tmdb);

    expect(find.text('Seasons'), findsOneWidget);
    expect(find.byKey(const Key('season-block-2')), findsOneWidget);
    expect(find.byKey(const Key('episode-check-2-1')), findsNothing);

    final expand = find.byKey(const Key('season-expand-2'));
    await tester.ensureVisible(expand);
    await tester.tap(expand);
    await _settle(tester);

    expect(find.byKey(const Key('episode-check-2-1')), findsOneWidget);
    expect(find.text('E1 · Two First'), findsOneWidget);
    expect(find.text('E2 · Two Second'), findsOneWidget);

    // Tick only S2E2.
    final ep2 = find.byKey(const Key('episode-check-2-2'));
    await tester.ensureVisible(ep2);
    await tester.tap(ep2);
    await _settle(tester);

    var saved = await library.byKey(1, MediaType.tv);
    expect(saved!.watchedSeasons, const <int>[1]);
    expect(saved.watchedEpisodes, const <int, List<int>>{
      2: <int>[2],
    });
    expect(tester.widget<CheckboxListTile>(ep2).value, isTrue);

    // Ticking the whole season completes the show.
    final season2 = find.byKey(const Key('season-check-2'));
    await tester.ensureVisible(season2);
    await tester.tap(season2);
    await _settle(tester);

    saved = await library.byKey(1, MediaType.tv);
    expect(saved!.isWholeShowWatched, isTrue);
    expect(saved.watchedSeasons, isNull);
    expect(saved.watchedEpisodes, isNull);

    // Unticking one episode of a whole-show watch keeps every other episode.
    final expand1 = find.byKey(const Key('season-expand-1'));
    await tester.ensureVisible(expand1);
    await tester.tap(expand1);
    await _settle(tester);
    final ep1 = find.byKey(const Key('episode-check-1-1'));
    await tester.ensureVisible(ep1);
    await tester.tap(ep1);
    await _settle(tester);

    saved = await library.byKey(1, MediaType.tv);
    expect(saved!.isWholeShowWatched, isFalse);
    expect(saved.watchedSeasons, const <int>[2]);
    expect(saved.watchedEpisodes, const <int, List<int>>{
      1: <int>[2],
    });

    await _cleanup(tester);
  });

  testWidgets('offline fallback lists episode numbers from stored metadata', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    final tmdb = _FakeTmdb()..failSeason = true;
    await library.save(_entry(watchedSeasons: const <int>[1]));

    await _pump(tester, db: db, tmdb: tmdb);

    final expand = find.byKey(const Key('season-expand-2'));
    await tester.ensureVisible(expand);
    await tester.tap(expand);
    await _settle(tester);

    expect(
      find.textContaining('Offline — showing episode numbers'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('episode-check-2-1')), findsOneWidget);
    expect(find.byKey(const Key('episode-check-2-2')), findsOneWidget);
    expect(find.text('Episode 1'), findsOneWidget);
    expect(find.text('Episode 2'), findsOneWidget);

    await _cleanup(tester);
  });
}
