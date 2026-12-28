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
import 'package:reelback/features/search/search_screen.dart';
import 'package:reelback/features/up_next/up_next_screen.dart';
import 'package:reelback/state/library_actions.dart';
import 'package:reelback/state/providers.dart';

class _OfflineTmdb implements TmdbRepository {
  @override
  Future<TmdbDetails> details(
    MediaType type,
    int id, {
    bool forceRefresh = false,
  }) async {
    throw const TmdbException.network();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SearchTmdb implements TmdbRepository {
  @override
  Future<TmdbPage<TmdbTitle>> search(
    String query, {
    MediaType? type,
    int page = 1,
    bool forceRefresh = false,
  }) async {
    return const TmdbPage<TmdbTitle>(
      page: 1,
      totalPages: 1,
      totalResults: 1,
      results: <TmdbTitle>[
        TmdbTitle(
          id: 808,
          mediaType: MediaType.movie,
          title: 'Shrek',
          releaseDate: '2001-05-18',
        ),
      ],
    );
  }

  @override
  Future<TmdbDetails> details(
    MediaType type,
    int id, {
    bool forceRefresh = false,
  }) async {
    throw const TmdbException.network();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String _isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

LibraryEntry _entry({
  required int id,
  required String title,
  MediaType mediaType = MediaType.movie,
  EntryStatus status = EntryStatus.want,
  int? watchSoonRank,
  String? releaseDate,
  int? releaseYear,
  List<SeasonInfo> seasons = const <SeasonInfo>[],
  List<int>? watchedSeasons,
  Map<int, List<int>>? watchedEpisodes,
  int? progressSeason,
  int? progressEpisode,
}) {
  final now = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: id,
    mediaType: mediaType,
    status: status,
    title: title,
    releaseYear: releaseYear,
    releaseDate: releaseDate,
    seasons: seasons,
    watchedSeasons: watchedSeasons,
    watchedEpisodes: watchedEpisodes,
    progressSeason: progressSeason,
    progressEpisode: progressEpisode,
    watchSoonRank: watchSoonRank,
    addedAt: now,
    updatedAt: now,
  );
}

void main() {
  testWidgets('Up Next shows sections and advances/removes/watches titles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    final today = _isoDate(DateTime.now());

    await library.save(
      _entry(
        id: 101,
        title: 'Progress Show',
        mediaType: MediaType.tv,
        status: EntryStatus.watched,
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, episodeCount: 2, airDate: '2024-01-01'),
          SeasonInfo(number: 2, episodeCount: 3, airDate: '2024-06-01'),
        ],
        watchedSeasons: const <int>[1],
        progressSeason: 2,
        progressEpisode: 0,
      ),
    );
    await library.save(
      _entry(id: 201, title: 'Pinned Movie', watchSoonRank: 0),
    );
    await library.save(
      _entry(id: 202, title: 'Queue Second', watchSoonRank: 1),
    );
    await library.save(_entry(id: 203, title: 'Suggest Movie'));
    await library.save(
      _entry(
        id: 301,
        title: 'Out Today Movie',
        releaseDate: today,
        releaseYear: 2026,
      ),
    );
    await library.save(
      _entry(id: 302, title: 'No Date Yet', releaseYear: 2027),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          tmdbRepositoryProvider.overrideWithValue(_OfflineTmdb()),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const UpNextScreen()),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }

    expect(find.text('Up Next'), findsOneWidget);
    expect(find.text('Continue watching'), findsOneWidget);
    expect(find.text('Progress Show'), findsOneWidget);
    expect(find.text('Watch soon'), findsOneWidget);
    expect(find.textContaining('Pinned Movie'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('OUT NOW'), findsOneWidget);
    expect(find.text('Out Today Movie'), findsOneWidget);

    // One-tap next episode advancement.
    final advance = find.byKey(const Key('continue-advance-tv:101'));
    await tester.ensureVisible(advance);
    await tester.tap(advance);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final advanced = await library.byKey(101, MediaType.tv);
    expect(advanced!.progressSeason, 2);
    expect(advanced.progressEpisode, 1);

    // One-tap remove from Watch soon keeps it on the watchlist.
    final remove = find.byKey(const Key('watch-soon-remove-movie:202'));
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final removed = await library.byKey(202, MediaType.movie);
    expect(removed!.status, EntryStatus.want);
    expect(removed.watchSoonRank, isNull);

    // Big Watched action removes the pinned movie from the queue.
    final watched = find.byKey(const Key('watch-soon-watched-movie:201'));
    await tester.ensureVisible(watched);
    await tester.tap(watched);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final marked = await library.byKey(201, MediaType.movie);
    expect(marked!.status, EntryStatus.watched);
    expect(marked.watchSoonRank, isNull);

    // Out-now prompt offers Watch tonight.
    final watchTonight = find.byKey(const Key('coming-watch-movie:301'));
    await tester.ensureVisible(watchTonight);
    await tester.tap(watchTonight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final released = await library.byKey(301, MediaType.movie);
    expect(released!.status, EntryStatus.watched);

    // TBA is labelled honestly.
    expect(find.text('Date TBA'), findsWidgets);

    // Stop tracking hides the show without touching watched seasons.
    final stop = find.byKey(const Key('continue-stop-tv:101'));
    await tester.ensureVisible(stop);
    await tester.tap(stop);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final stopped = await library.byKey(101, MediaType.tv);
    expect(stopped!.progressSeason, isNull);
    expect(stopped.progressEpisode, isNull);
    expect(stopped.watchedSeasons, <int>[1]);
    expect(find.byKey(const Key('continue-item-tv:101')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('Continue watching advances the exact next missing episode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    await library.save(
      _entry(
        id: 102,
        title: 'Gap Show',
        mediaType: MediaType.tv,
        status: EntryStatus.watched,
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, episodeCount: 2, airDate: '2024-01-01'),
          SeasonInfo(number: 2, episodeCount: 4, airDate: '2024-06-01'),
        ],
        watchedSeasons: const <int>[1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 3],
        },
        progressSeason: 2,
        progressEpisode: 2,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          tmdbRepositoryProvider.overrideWithValue(_OfflineTmdb()),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const UpNextScreen()),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }

    expect(find.text('S2 E2 · 2 of 4 watched'), findsOneWidget);
    expect(find.text('Watched S2 E2'), findsOneWidget);

    final advance = find.byKey(const Key('continue-advance-tv:102'));
    await tester.ensureVisible(advance);
    await tester.tap(advance);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final advanced = await library.byKey(102, MediaType.tv);
    expect(advanced!.watchedEpisodes, const <int, List<int>>{
      2: <int>[1, 2, 3],
    });
    expect(advanced.watchedSeasons, const <int>[1]);
    expect(find.text('Marked S2 E2 watched'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('Up Next empty state explains all three sections', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          tmdbRepositoryProvider.overrideWithValue(_OfflineTmdb()),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const UpNextScreen()),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.byKey(const Key('continue-watching-empty')), findsOneWidget);
    expect(find.text('Continue watching'), findsOneWidget);
    expect(find.text('Watch soon'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('coming-soon-empty')));
    expect(find.byKey(const Key('coming-soon-empty')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('search results can be added by hand as watched', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          tmdbRepositoryProvider.overrideWithValue(_SearchTmdb()),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchScreen()),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byKey(const Key('search-field')), 'shrek');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('Shrek'), findsOneWidget);

    await tester.tap(find.byKey(const Key('search-watched-movie-808')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final saved = await library.byKey(808, MediaType.movie);
    expect(saved, isNotNull);
    expect(saved!.status, EntryStatus.watched);
    expect(saved.title, 'Shrek');
    expect(find.textContaining('Added “Shrek”'), findsOneWidget);

    // Saving again is disabled on the tile.
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('search-watched-movie-808')),
    );
    expect(button.onPressed, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  test(
    'LibraryActions pins up to three, reorders and compacts ranks',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      final library = container.read(libraryRepositoryProvider);
      final actions = container.read(libraryActionsProvider);

      for (var i = 1; i <= 4; i++) {
        await library.save(_entry(id: i, title: 'Movie $i'));
      }
      final entries = await library.all();
      final ordered = entries.where((entry) => entry.tmdbId <= 4).toList()
        ..sort((a, b) => a.tmdbId.compareTo(b.tmdbId));

      expect(await actions.pinWatchSoon(ordered[0]), isTrue);
      expect(await actions.pinWatchSoon(ordered[1]), isTrue);
      expect(await actions.pinWatchSoon(ordered[2]), isTrue);
      expect(await actions.pinWatchSoon(ordered[3]), isFalse);

      var pinned =
          (await library.all()).where((entry) => entry.isWatchSoon).toList()
            ..sort((a, b) => a.watchSoonRank!.compareTo(b.watchSoonRank!));
      expect(pinned.map((entry) => entry.title), <String>[
        'Movie 1',
        'Movie 2',
        'Movie 3',
      ]);

      final reordered = <LibraryEntry>[pinned[2], pinned[0], pinned[1]];
      await actions.reorderWatchSoon(reordered);
      pinned =
          (await library.all()).where((entry) => entry.isWatchSoon).toList()
            ..sort((a, b) => a.watchSoonRank!.compareTo(b.watchSoonRank!));
      expect(pinned.map((entry) => entry.title), <String>[
        'Movie 3',
        'Movie 1',
        'Movie 2',
      ]);
      expect(pinned.map((entry) => entry.watchSoonRank), <int>[0, 1, 2]);

      await actions.unpinWatchSoon(pinned[1]);
      pinned =
          (await library.all()).where((entry) => entry.isWatchSoon).toList()
            ..sort((a, b) => a.watchSoonRank!.compareTo(b.watchSoonRank!));
      expect(pinned.map((entry) => entry.title), <String>[
        'Movie 3',
        'Movie 2',
      ]);
      expect(pinned.map((entry) => entry.watchSoonRank), <int>[0, 1]);

      // Watched removes from the queue and compacts the rest.
      await actions.markWatchedEntry(pinned[0]);
      pinned =
          (await library.all()).where((entry) => entry.isWatchSoon).toList()
            ..sort((a, b) => a.watchSoonRank!.compareTo(b.watchSoonRank!));
      expect(pinned.map((entry) => entry.title), <String>['Movie 2']);
      expect(pinned.single.watchSoonRank, 0);
    },
  );
}
