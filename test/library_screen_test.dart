import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/settings_repository.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/features/library/filter_sheet.dart';
import 'package:reelback/features/library/library_screen.dart';
import 'package:reelback/state/providers.dart';

LibraryEntry _seed({
  required int id,
  required MediaType type,
  required String title,
  EntryStatus status = EntryStatus.watched,
  int? year,
  double? rating,
  bool loved = false,
  List<String> genres = const <String>[],
  List<int> genreIds = const <int>[],
  String? language,
  int? runtime,
  List<SeasonInfo> seasons = const <SeasonInfo>[],
  List<int>? watchedSeasons,
  String? director,
  List<String> cast = const <String>[],
  List<WatchProvider> providers = const <WatchProvider>[],
  String? posterPath,
  int? watchYear,
  required DateTime addedAt,
}) {
  return LibraryEntry(
    tmdbId: id,
    mediaType: type,
    status: status,
    title: title,
    posterPath: posterPath,
    releaseYear: year,
    genres: genres,
    genreIds: genreIds,
    originalLanguage: language,
    runtime: runtime,
    seasons: seasons,
    watchedSeasons: watchedSeasons,
    director: director,
    cast: cast,
    providers: providers,
    enriched: true,
    rating: rating,
    loved: loved,
    watchYear: watchYear,
    addedAt: addedAt,
    updatedAt: addedAt,
  );
}

Future<void> _pumpLibrary(WidgetTester tester, AppDatabase db) async {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const LibraryScreen()),
      GoRoute(
        path: '/search',
        builder: (_, _) => const Scaffold(body: SizedBox.shrink()),
      ),
      GoRoute(
        path: '/title/:type/:id',
        builder: (_, _) => const Scaffold(body: SizedBox.shrink()),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _disposeLibrary(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

Future<void> _openFilterSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('library-filter')));
  await tester.pumpAndSettle();
  expect(find.byType(FilterSheet), findsOneWidget);
}

Future<void> _tapInSheet(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<List<LibraryEntry>> _watched(AppDatabase db) {
  return LibraryRepository(db: db).all(onlyWatched: true);
}

int _gridColumns(WidgetTester tester) {
  final grid = tester.widget<GridView>(find.byKey(const Key('library-grid')));
  final delegate =
      grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
  return delegate.crossAxisCount;
}

void main() {
  late AppDatabase db;
  late LibraryRepository library;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    library = LibraryRepository(db: db);
    final t1 = DateTime(2026, 1, 1);
    final t2 = DateTime(2026, 1, 2);
    final t3 = DateTime(2026, 1, 3);
    final t4 = DateTime(2026, 1, 4);
    await library.save(
      _seed(
        id: 603,
        type: MediaType.movie,
        title: 'The Matrix',
        year: 1999,
        rating: 4.5,
        loved: true,
        genres: const ['Action', 'Sci-Fi'],
        genreIds: const [28, 878],
        language: 'en',
        runtime: 136,
        director: 'The Wachowskis',
        cast: const ['Keanu Reeves', 'Laurence Fishburne'],
        providers: const [WatchProvider(id: 8, name: 'Netflix')],
        watchYear: 2020,
        addedAt: t1,
      ),
    );
    await library.save(
      _seed(
        id: 809,
        type: MediaType.movie,
        title: 'Shrek',
        year: 2001,
        rating: 4,
        genres: const ['Animation', 'Comedy'],
        genreIds: const [16, 35],
        language: 'en',
        runtime: 90,
        director: 'Andrew Adamson',
        cast: const ['Mike Myers'],
        providers: const [WatchProvider(id: 8, name: 'Netflix')],
        watchYear: 2005,
        addedAt: t2,
      ),
    );
    await library.save(
      _seed(
        id: 1396,
        type: MediaType.tv,
        title: 'Breaking Bad',
        year: 2008,
        rating: 5,
        loved: true,
        genres: const ['Drama'],
        genreIds: const [18],
        language: 'en',
        runtime: 47,
        seasons: const [
          SeasonInfo(number: 1, episodeCount: 7, name: 'Season 1'),
          SeasonInfo(number: 2, episodeCount: 13, name: 'Season 2'),
        ],
        director: 'Vince Gilligan',
        cast: const ['Bryan Cranston'],
        watchYear: 2013,
        addedAt: t3,
      ),
    );
    await library.save(
      _seed(
        id: 129,
        type: MediaType.movie,
        title: 'Spirited Away',
        year: 2001,
        rating: 5,
        loved: true,
        genres: const ['Animation'],
        genreIds: const [16],
        language: 'ja',
        runtime: 125,
        director: 'Hayao Miyazaki',
        cast: const ['Rumi Hiiragi'],
        addedAt: t4,
      ),
    );
    await library.save(
      _seed(
        id: 999,
        type: MediaType.movie,
        title: 'Want Only',
        status: EntryStatus.want,
        year: 2025,
        addedAt: t4,
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('grid shows watched entries and toggles to list view', (
    tester,
  ) async {
    await _pumpLibrary(tester, db);

    expect(find.byKey(const Key('library-grid')), findsOneWidget);
    expect(find.text('4 titles watched'), findsOneWidget);
    expect(find.text('The Matrix'), findsOneWidget);
    expect(find.text('Spirited Away'), findsOneWidget);
    expect(find.text('Breaking Bad'), findsOneWidget);
    expect(find.text('Want Only'), findsNothing);
    expect(find.text('4.5'), findsOneWidget);

    await tester.tap(find.byKey(const Key('library-view-toggle')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('library-list')), findsOneWidget);
    expect(find.byKey(const Key('library-grid')), findsNothing);
    expect(
      find.textContaining('1999 · Movie · 2h 16m · Watched 2020'),
      findsOneWidget,
    );
    expect(find.textContaining('Whole show'), findsOneWidget);

    await tester.tap(find.byKey(const Key('library-view-toggle')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('library-grid')), findsOneWidget);

    final settings = await tester.runAsync(() => SettingsRepository(db).load());
    expect(settings!.listView, isFalse);

    await _disposeLibrary(tester);
  });

  testWidgets(
    'search filters instantly, matches cast and shows no-results state',
    (tester) async {
      await _pumpLibrary(tester, db);

      await tester.enterText(find.byKey(const Key('library-search')), 'shrek');
      await tester.pump();
      await tester.pump();
      expect(find.text('1 of 4 titles'), findsOneWidget);
      expect(find.text('Shrek'), findsOneWidget);
      expect(find.text('The Matrix'), findsNothing);

      await tester.enterText(find.byKey(const Key('library-search')), 'keanu');
      await tester.pump();
      await tester.pump();
      expect(find.text('1 of 4 titles'), findsOneWidget);
      expect(find.text('The Matrix'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('library-search')), 'zzzz');
      await tester.pump();
      await tester.pump();
      expect(find.text('No titles match'), findsOneWidget);
      expect(find.text('0 of 4 titles'), findsOneWidget);

      await tester.tap(find.text('Clear filters'));
      await tester.pump();
      await tester.pump();
      expect(find.text('4 titles watched'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('library-search')))
            .controller!
            .text,
        isEmpty,
      );

      await _disposeLibrary(tester);
    },
  );

  testWidgets('combinable filters apply, show removable chips and clear', (
    tester,
  ) async {
    await _pumpLibrary(tester, db);

    await _openFilterSheet(tester);
    await _tapInSheet(tester, find.byKey(const Key('filter-type-movie')));
    await _tapInSheet(tester, find.byKey(const Key('filter-genre-Animation')));
    await _tapInSheet(tester, find.byKey(const Key('filter-rating-5')));
    await tester.tap(find.byKey(const Key('filter-apply')));
    await tester.pumpAndSettle();

    // Movie + Animation + 5 stars -> only Spirited Away.
    expect(find.text('1 of 4 titles'), findsOneWidget);
    expect(find.text('Spirited Away'), findsOneWidget);
    expect(find.text('Shrek'), findsNothing);
    expect(find.byKey(const Key('active-chip-type')), findsOneWidget);
    expect(find.byKey(const Key('active-chip-genre')), findsOneWidget);
    expect(find.byKey(const Key('active-chip-rating')), findsOneWidget);

    // Removing the rating chip leaves the other two combinable filters.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('active-chip-rating')),
        matching: find.byIcon(Icons.close_rounded),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('2 of 4 titles'), findsOneWidget);
    expect(find.text('Shrek'), findsOneWidget);
    expect(find.text('Spirited Away'), findsOneWidget);

    // Add a non-matching filter (TV) -> zero results.
    await _openFilterSheet(tester);
    await _tapInSheet(tester, find.byKey(const Key('filter-type-tv')));
    await tester.tap(find.byKey(const Key('filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('No titles match'), findsOneWidget);

    // Clear all filters restores the full watched library.
    await tester.tap(find.text('Clear filters'));
    await tester.pump();
    await tester.pump();
    expect(find.text('4 titles watched'), findsOneWidget);
    expect(find.byKey(const Key('active-chip-type')), findsNothing);

    await _disposeLibrary(tester);
  });

  testWidgets('decade, loved, language and provider filters work', (
    tester,
  ) async {
    await _pumpLibrary(tester, db);

    await _openFilterSheet(tester);
    await _tapInSheet(tester, find.byKey(const Key('filter-decade-1990')));
    await tester.tap(find.byKey(const Key('filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('1 of 4 titles'), findsOneWidget);
    expect(find.text('The Matrix'), findsOneWidget);
    expect(find.byKey(const Key('active-chip-decade')), findsOneWidget);
    await tester.tap(find.byKey(const Key('library-clear-filters')));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    // Provider filter via dropdown (Netflix -> Matrix + Shrek).
    await _openFilterSheet(tester);
    await _tapInSheet(tester, find.byKey(const Key('filter-provider')));
    await tester.tap(find.text('Netflix').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('2 of 4 titles'), findsOneWidget);
    expect(find.text('Breaking Bad'), findsNothing);
    expect(find.byKey(const Key('active-chip-provider')), findsOneWidget);

    // Combine with loved only -> both are still loved? Shrek isn't -> Matrix.
    await _openFilterSheet(tester);
    await _tapInSheet(tester, find.byKey(const Key('filter-loved')));
    await tester.tap(find.byKey(const Key('filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('1 of 4 titles'), findsOneWidget);
    expect(find.text('The Matrix'), findsOneWidget);

    // Clear and use language + actor.
    await _openFilterSheet(tester);
    await tester.tap(find.byKey(const Key('filter-reset')));
    await tester.pumpAndSettle();
    await _tapInSheet(tester, find.byKey(const Key('filter-language')));
    await tester.tap(find.text('Japanese').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('1 of 4 titles'), findsOneWidget);
    expect(find.text('Spirited Away'), findsOneWidget);

    await _disposeLibrary(tester);
  });

  testWidgets('saved presets apply and can be deleted', (tester) async {
    await _pumpLibrary(tester, db);

    await _openFilterSheet(tester);
    await _tapInSheet(tester, find.byKey(const Key('filter-genre-Animation')));
    await _tapInSheet(tester, find.byKey(const Key('filter-type-movie')));
    await tester.tap(find.byKey(const Key('filter-apply')));
    await tester.pumpAndSettle();
    expect(find.text('2 of 4 titles'), findsOneWidget);

    final saveButton = find.byKey(const Key('library-save-preset'));
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    expect(find.text('Save filter preset'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('preset-save')))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const Key('preset-name')),
      'Animation night',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('preset-save')));
    await tester.pumpAndSettle();

    final presets = await tester.runAsync(() => library.presets());
    expect(presets, hasLength(1));
    final preset = presets!.single;
    expect(preset.name, 'Animation night');
    expect(preset.filter.genre, 'Animation');
    expect(preset.filter.mediaType, MediaType.movie);
    expect(preset.filter.query, isEmpty);

    await tester.tap(find.byKey(const Key('library-clear-filters')));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(find.text('4 titles watched'), findsOneWidget);

    final presetChip = find.byKey(Key('preset-${preset.id}'));
    expect(presetChip, findsOneWidget);
    await tester.tap(presetChip);
    await tester.pump();
    await tester.pump();
    expect(find.text('2 of 4 titles'), findsOneWidget);
    expect(find.text('Shrek'), findsOneWidget);

    // Delete the preset from the filter sheet.
    await _openFilterSheet(tester);
    final deleteButton = find.byKey(Key('preset-delete-${preset.id}'));
    await tester.scrollUntilVisible(
      deleteButton,
      400,
      scrollable: find
          .descendant(
            of: find.byType(FilterSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    expect(find.byKey(Key('preset-row-${preset.id}')), findsNothing);
    await tester.tap(find.byKey(const Key('filter-close')));
    await tester.pumpAndSettle();

    final after = await tester.runAsync(() => library.presets());
    expect(after, isEmpty);
    expect(find.byKey(Key('preset-${preset.id}')), findsNothing);

    await _disposeLibrary(tester);
  });

  testWidgets('sort sheet changes sort field and direction', (tester) async {
    await _pumpLibrary(tester, db);

    // Switch to list for easy vertical order checks.
    await tester.tap(find.byKey(const Key('library-view-toggle')));
    await tester.pump();
    await tester.pump();

    double y(String title) => tester.getTopLeft(find.text(title)).dy;

    // Default: date added, newest first.
    expect(y('Spirited Away'), lessThan(y('Breaking Bad')));
    expect(y('Breaking Bad'), lessThan(y('Shrek')));
    expect(y('Shrek'), lessThan(y('The Matrix')));

    await tester.tap(find.byKey(const Key('library-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sort-title')));
    await tester.pumpAndSettle();
    // Title ascending.
    expect(y('Breaking Bad'), lessThan(y('Shrek')));
    expect(y('Shrek'), lessThan(y('Spirited Away')));
    expect(y('Spirited Away'), lessThan(y('The Matrix')));

    await tester.tap(find.byKey(const Key('library-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sort-direction')));
    await tester.pumpAndSettle();
    expect(find.text('Descending'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sort-title')));
    await tester.pumpAndSettle();
    expect(y('The Matrix'), lessThan(y('Spirited Away')));
    expect(y('Spirited Away'), lessThan(y('Shrek')));
    expect(y('Shrek'), lessThan(y('Breaking Bad')));

    await _disposeLibrary(tester);
  });

  testWidgets('multi-select supports select all, bulk edit and delete', (
    tester,
  ) async {
    await _pumpLibrary(tester, db);

    await tester.longPress(find.byKey(const Key('library-tile-movie:603')));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.byKey(const Key('selection-edit')), findsOneWidget);

    await tester.tap(find.byKey(const Key('library-select-all')));
    await tester.pump();
    expect(find.text('4 selected'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);
    await tester.tap(find.byKey(const Key('library-clear-selection')));
    await tester.pump();
    expect(find.byKey(const Key('selection-edit')), findsNothing);

    // Select Matrix and Shrek.
    await tester.longPress(find.byKey(const Key('library-tile-movie:603')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('library-tile-movie:809')));
    await tester.pump();
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.byKey(const Key('selection-edit')));
    await tester.pumpAndSettle();
    expect(find.text('Edit 2 titles'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bulk-status-want')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('bulk-loved-no')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('bulk-rating')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 stars').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bulk-watch-year')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear watch date').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bulk-apply')));
    await tester.pumpAndSettle();

    final matrix = await library.byKey(603, MediaType.movie);
    expect(matrix!.status, EntryStatus.want);
    expect(matrix.loved, isFalse);
    expect(matrix.rating, 3.0);
    expect(matrix.watchYear, isNull);
    expect(matrix.watchAge, isNull);
    final shrek = await library.byKey(809, MediaType.movie);
    expect(shrek!.status, EntryStatus.want);
    expect(shrek.rating, 3.0);
    expect(shrek.watchYear, isNull);

    await tester.pump();
    await tester.pump();
    expect(find.text('2 titles watched'), findsOneWidget);
    expect(find.byKey(const Key('selection-edit')), findsNothing);

    // Delete Breaking Bad.
    await tester.longPress(find.byKey(const Key('library-tile-tv:1396')));
    await tester.pump();
    expect(find.text('1 selected'), findsOneWidget);
    await tester.tap(find.byKey(const Key('selection-delete')));
    await tester.pumpAndSettle();
    expect(find.text('Delete 1 title?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(await library.byKey(1396, MediaType.tv), isNull);
    expect(find.text('1 title watched'), findsOneWidget);
    final watched = await _watched(db);
    expect(watched.map((e) => e.title), ['Spirited Away']);

    await _disposeLibrary(tester);
  });

  testWidgets('pinch changes grid density and saves it', (tester) async {
    await _pumpLibrary(tester, db);
    expect(_gridColumns(tester), 3);

    final center = tester.getCenter(find.byKey(const Key('library-grid')));

    // Spread fingers apart -> fewer, larger columns.
    final first = await tester.createGesture(pointer: 1);
    final second = await tester.createGesture(pointer: 2);
    await first.down(center - const Offset(20, 0));
    await second.down(center + const Offset(20, 0));
    await first.moveBy(const Offset(-30, 0));
    await second.moveBy(const Offset(30, 0));
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(_gridColumns(tester), 2);
    final savedAfterZoomIn = await tester.runAsync(
      () => SettingsRepository(db).load(),
    );
    expect(savedAfterZoomIn!.gridDensity, 2);

    // Pinch fingers together -> more, smaller columns.
    final third = await tester.createGesture(pointer: 3);
    final fourth = await tester.createGesture(pointer: 4);
    await third.down(center - const Offset(40, 0));
    await fourth.down(center + const Offset(40, 0));
    await third.moveBy(const Offset(20, 0));
    await fourth.moveBy(const Offset(-20, 0));
    await tester.pump();
    await third.up();
    await fourth.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(_gridColumns(tester), 4);
    final savedAfterZoomOut = await tester.runAsync(
      () => SettingsRepository(db).load(),
    );
    expect(savedAfterZoomOut!.gridDensity, 4);

    await _disposeLibrary(tester);
  });
}
