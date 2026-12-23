import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/enrichment_service.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/settings_repository.dart';
import 'package:reelback/data/tmdb/tmdb_client.dart';
import 'package:reelback/data/tmdb/tmdb_models.dart';
import 'package:reelback/data/tmdb/tmdb_repository.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/features/onboarding/time_machine_screen.dart';
import 'package:reelback/state/providers.dart';

class _FakeTmdbRepository implements TmdbRepository {
  _FakeTmdbRepository({List<TmdbTitle>? titles})
    : titles = titles ?? _defaultTitles();

  List<TmdbTitle> titles;
  List<TmdbGenre> genreList = const <TmdbGenre>[
    TmdbGenre(id: 28, name: 'Action'),
    TmdbGenre(id: 16, name: 'Animation'),
    TmdbGenre(id: 35, name: 'Comedy'),
  ];
  bool failDiscover = false;
  int discoverCalls = 0;

  static List<TmdbTitle> _defaultTitles() {
    TmdbTitle t(
      int id,
      String title, {
      MediaType type = MediaType.movie,
      required int year,
      List<int> genreIds = const <int>[28],
    }) {
      return TmdbTitle(
        id: id,
        mediaType: type,
        title: title,
        releaseDate: '$year-05-01',
        posterPath: '/p$id.jpg',
        genreIds: genreIds,
        voteAverage: 8,
        voteCount: 1000 + id,
      );
    }

    return <TmdbTitle>[
      t(1, 'Toy Story', year: 1995, genreIds: const [16, 35]),
      t(10, 'Friends', type: MediaType.tv, year: 1995, genreIds: const [35]),
      t(2, 'Shrek', year: 2001, genreIds: const [16, 35]),
      t(4, 'The Dark Knight', year: 2008, genreIds: const [28]),
      t(
        11,
        'Breaking Bad',
        type: MediaType.tv,
        year: 2008,
        genreIds: const [28],
      ),
      t(5, 'Inception', year: 2010, genreIds: const [28]),
      t(6, 'Mad Max: Fury Road', year: 2015, genreIds: const [28]),
      t(7, 'Dune', year: 2021),
    ];
  }

  @override
  Future<TmdbPage<TmdbTitle>> discover(
    MediaType type, {
    Map<String, dynamic>? query,
    int page = 1,
    bool forceRefresh = false,
  }) async {
    discoverCalls++;
    if (failDiscover) throw const TmdbException.network();
    final q = query ?? const <String, dynamic>{};
    final gteKey = type == MediaType.movie
        ? 'primary_release_date.gte'
        : 'first_air_date.gte';
    final lteKey = type == MediaType.movie
        ? 'primary_release_date.lte'
        : 'first_air_date.lte';
    final from = int.tryParse((q[gteKey] as String?)?.substring(0, 4) ?? '');
    final to = int.tryParse((q[lteKey] as String?)?.substring(0, 4) ?? '');
    final genresQuery = q['with_genres'] as String?;
    Iterable<TmdbTitle> results = titles.where((t) {
      if (t.mediaType != type) return false;
      final year = t.releaseYear;
      if (year == null || from == null || to == null) return false;
      return year >= from && year <= to;
    });
    if (genresQuery != null) {
      final ids = genresQuery
          .split('|')
          .map(int.tryParse)
          .whereType<int>()
          .toSet();
      results = results.where((t) => t.genreIds.any(ids.contains));
    }
    final list = results.toList();
    return TmdbPage<TmdbTitle>(
      page: 1,
      totalPages: 1,
      totalResults: list.length,
      results: list,
    );
  }

  @override
  Future<List<TmdbGenre>> allGenres({bool forceRefresh = false}) async =>
      genreList;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeEnrichment implements EnrichmentService {
  int calls = 0;

  @override
  bool get isRunning => false;

  @override
  Future<void> enrichPending({required String region}) async {
    calls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required AppDatabase db,
  required _FakeTmdbRepository tmdb,
  required _FakeEnrichment enrichment,
}) async {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    initialLocation: '/onboarding/time-machine',
    routes: <RouteBase>[
      GoRoute(
        path: '/onboarding/time-machine',
        builder: (_, _) => const TimeMachineScreen(),
      ),
      GoRoute(
        path: '/for-you',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('FOR YOU HOME'))),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        tmdbRepositoryProvider.overrideWithValue(tmdb),
        enrichmentServiceProvider.overrideWithValue(enrichment),
      ],
      child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
    ),
  );
  await _settle(tester);
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

Future<void> _completeProfile(
  WidgetTester tester, {
  String year = '1990',
}) async {
  await tester.enterText(find.byKey(const Key('tm-year')), year);
  await tester.pump();
  await _tap(tester, find.byKey(const Key('tm-profile-continue')));
}

LibraryEntry _entry(
  int id,
  String title, {
  required EntryStatus status,
  String source = 'feed',
  int? watchYear,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: id,
    mediaType: MediaType.movie,
    status: status,
    title: title,
    releaseYear: 2000,
    source: source,
    watchYear: watchYear,
    enriched: true,
    addedAt: at,
    updatedAt: at,
  );
}

void main() {
  late AppDatabase db;
  late LibraryRepository library;
  late _FakeTmdbRepository tmdb;
  late _FakeEnrichment enrichment;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    library = LibraryRepository(db: db);
    tmdb = _FakeTmdbRepository();
    enrichment = _FakeEnrichment();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('profile validates, saves and first era shows titles', (
    tester,
  ) async {
    await _pump(tester, db: db, tmdb: tmdb, enrichment: enrichment);

    expect(find.byKey(const Key('tm-profile')), findsOneWidget);
    expect(find.text('Let’s set the dial'), findsOneWidget);
    expect(find.text('Time Machine'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('tm-year')), '1800');
    await tester.pump();
    await _tap(tester, find.byKey(const Key('tm-profile-continue')));
    expect(
      find.textContaining('Enter a birth year between 1900 and'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tm-grid')), findsNothing);

    await tester.enterText(find.byKey(const Key('tm-year')), '1990');
    await tester.pump();
    await _tap(tester, find.byKey(const Key('tm-lang-en')));
    await _tap(tester, find.byKey(const Key('tm-profile-continue')));
    expect(find.byKey(const Key('tm-language-error')), findsOneWidget);
    expect(find.text('Pick at least one language.'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('tm-lang-en')));
    await _tap(tester, find.byKey(const Key('tm-lang-he')));
    await _tap(tester, find.byKey(const Key('tm-genre-28')));
    await _tap(tester, find.byKey(const Key('tm-profile-continue')));

    expect(find.byKey(const Key('tm-profile')), findsNothing);
    expect(find.byKey(const Key('tm-grid')), findsOneWidget);
    expect(find.byKey(const Key('tm-era-title')), findsOneWidget);
    expect(find.text('Childhood'), findsWidgets);
    expect(find.text('Ages 5–12 · 1995–2002'), findsOneWidget);
    expect(find.text('0 remembered'), findsOneWidget);
    expect(find.text('Toy Story'), findsOneWidget);
    expect(find.text('Friends'), findsOneWidget);
    expect(find.byKey(const Key('tm-era-chip-0')), findsOneWidget);
    expect(find.byKey(const Key('tm-era-chip-3')), findsOneWidget);

    final settings = await SettingsRepository(db).load();
    expect(settings.profile.birthYear, 1990);
    expect(settings.profile.languageCodes, ['en', 'he']);
    expect(settings.profile.favoriteGenreIds, [28]);
    expect(settings.profile.favoriteGenreNames, ['Action']);
    expect(settings.profile.countryCode, 'US');
    expect(settings.onboarding.started, isTrue);
    expect(settings.onboarding.completed, isFalse);
    expect(settings.onboarding.eraIndex, 0);
    expect(settings.onboarding.needsAttention, isTrue);

    await _dispose(tester);
  });

  testWidgets('tapping titles grows the counter and persists progress', (
    tester,
  ) async {
    await _pump(tester, db: db, tmdb: tmdb, enrichment: enrichment);
    await _completeProfile(tester);
    expect(find.byKey(const Key('tm-grid')), findsOneWidget);

    // Tap Toy Story: immediately marked watched with the era midpoint.
    await _tap(tester, find.byKey(const Key('tm-tile-movie:1')));
    expect(find.byKey(const Key('tm-check-movie:1')), findsOneWidget);
    expect(find.text('1 remembered'), findsOneWidget);
    final toyStory = await library.byKey(1, MediaType.movie);
    expect(toyStory, isNotNull);
    expect(toyStory!.status, EntryStatus.watched);
    expect(toyStory.source, 'onboarding');
    expect(toyStory.watchYear, 1999);
    expect(toyStory.watchAge, 9);
    expect(toyStory.enriched, isFalse);

    // Tap again to undo: the entry disappears and the counter drops back.
    await _tap(tester, find.byKey(const Key('tm-tile-movie:1')));
    expect(find.byKey(const Key('tm-check-movie:1')), findsNothing);
    expect(find.text('0 remembered'), findsOneWidget);
    expect(await library.byKey(1, MediaType.movie), isNull);

    // Select again, move on; selections survive era navigation.
    await _tap(tester, find.byKey(const Key('tm-tile-movie:1')));
    expect(find.text('1 remembered'), findsOneWidget);
    await _tap(tester, find.byKey(const Key('tm-next')));
    expect(find.text('Ages 13–19 · 2003–2009'), findsOneWidget);
    expect(find.text('The Dark Knight'), findsOneWidget);
    expect(find.text('1 remembered'), findsOneWidget);
    var settings = await SettingsRepository(db).load();
    expect(settings.onboarding.eraIndex, 1);
    expect(settings.onboarding.selectedByEra['Childhood:1995-2002'], [
      'movie:1',
    ]);

    // Previous era shows the selection again.
    await _tap(tester, find.byKey(const Key('tm-prev')));
    expect(find.byKey(const Key('tm-check-movie:1')), findsOneWidget);
    expect(find.text('Ages 5–12 · 1995–2002'), findsOneWidget);

    // Jump to the last era via chip and finish.
    await _tap(tester, find.byKey(const Key('tm-era-chip-3')));
    expect(find.text('Thirties'), findsWidgets);
    expect(find.text('Dune'), findsOneWidget);
    await _tap(tester, find.byKey(const Key('tm-tile-movie:7')));
    expect(find.text('2 remembered'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tm-next')));
    await tester.pumpAndSettle();

    expect(find.text('FOR YOU HOME'), findsOneWidget);
    settings = await SettingsRepository(db).load();
    expect(settings.onboarding.completed, isTrue);
    expect(settings.onboarding.skipped, isFalse);
    expect(settings.onboarding.eraIndex, 3);
    expect(settings.onboarding.needsAttention, isFalse);
    expect(settings.onboarding.selectedByEra['Thirties:2020-2026'], [
      'movie:7',
    ]);
    expect(await library.byKey(7, MediaType.movie), isNotNull);
    expect(enrichment.calls, greaterThanOrEqualTo(1));

    await _dispose(tester);
  });

  testWidgets('skip keeps selections and heads to For You', (tester) async {
    await _pump(tester, db: db, tmdb: tmdb, enrichment: enrichment);
    await _completeProfile(tester);
    await _tap(tester, find.byKey(const Key('tm-tile-movie:2')));
    expect(find.text('1 remembered'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tm-skip')));
    await tester.pumpAndSettle();
    expect(find.text('FOR YOU HOME'), findsOneWidget);

    final settings = await SettingsRepository(db).load();
    expect(settings.onboarding.skipped, isTrue);
    expect(settings.onboarding.completed, isFalse);
    expect(settings.onboarding.needsAttention, isFalse);
    expect(settings.onboarding.selectedByEra['Childhood:1995-2002'], [
      'movie:2',
    ]);
    expect(await library.byKey(2, MediaType.movie), isNotNull);
    expect(enrichment.calls, greaterThanOrEqualTo(1));

    await _dispose(tester);
  });

  testWidgets('resumes from saved era and handles existing entries', (
    tester,
  ) async {
    final settingsRepo = SettingsRepository(db);
    await settingsRepo.saveProfile(
      const UserProfile(
        birthYear: 1990,
        languageCodes: <String>['en'],
        countryCode: 'US',
      ),
    );
    await settingsRepo.saveOnboarding(
      const OnboardingState(
        started: true,
        eraIndex: 2,
        selectedByEra: <String, List<String>>{
          'Teens:2003-2009': <String>['movie:4'],
        },
      ),
    );
    await library.save(
      _entry(
        4,
        'The Dark Knight',
        status: EntryStatus.watched,
        source: 'onboarding',
        watchYear: 2006,
      ),
    );
    await library.save(
      _entry(5, 'Inception', status: EntryStatus.watched, source: 'feed'),
    );
    await library.save(_entry(8, 'Want Something', status: EntryStatus.want));

    await _pump(tester, db: db, tmdb: tmdb, enrichment: enrichment);

    // Resumed at Twenties, with saved selection + existing watched counted.
    expect(find.text('Twenties'), findsWidgets);
    expect(find.text('Ages 20–29 · 2010–2019'), findsOneWidget);
    expect(find.text('2 remembered'), findsOneWidget);
    expect(find.text('Inception'), findsOneWidget);
    expect(find.byKey(const Key('tm-check-movie:5')), findsOneWidget);
    expect(find.byKey(const Key('tm-check-movie:6')), findsNothing);

    // Tapping an already-watched title leaves it untouched.
    await _tap(tester, find.byKey(const Key('tm-tile-movie:5')));
    expect(find.textContaining('already in your library'), findsOneWidget);
    expect(find.text('2 remembered'), findsOneWidget);
    final inception = await library.byKey(5, MediaType.movie);
    expect(inception!.watchYear, isNull);
    expect(inception.watchAge, isNull);

    // Tapping a new title in this era stores the twenties midpoint.
    await _tap(tester, find.byKey(const Key('tm-tile-movie:6')));
    expect(find.text('3 remembered'), findsOneWidget);
    final madMax = await library.byKey(6, MediaType.movie);
    expect(madMax!.status, EntryStatus.watched);
    expect(madMax.watchYear, 2015);
    expect(madMax.watchAge, 25);

    // Switch to Teens and untap the saved onboarding selection.
    await _tap(tester, find.byKey(const Key('tm-era-chip-1')));
    expect(find.text('Ages 13–19 · 2003–2009'), findsOneWidget);
    expect(find.byKey(const Key('tm-check-movie:4')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('tm-tile-movie:4')));
    expect(find.byKey(const Key('tm-check-movie:4')), findsNothing);
    expect(find.text('2 remembered'), findsOneWidget);
    expect(await library.byKey(4, MediaType.movie), isNull);
    final settings = await SettingsRepository(db).load();
    expect(
      settings.onboarding.selectedByEra['Teens:2003-2009'] ?? const <String>[],
      isEmpty,
    );
    expect(settings.onboarding.eraIndex, 1);

    await _dispose(tester);
  });

  testWidgets('shows a retryable error when an era fails to load', (
    tester,
  ) async {
    tmdb
      ..failDiscover = true
      ..genreList = const <TmdbGenre>[];
    await _pump(tester, db: db, tmdb: tmdb, enrichment: enrichment);
    expect(find.byKey(const Key('tm-genres-unavailable')), findsOneWidget);

    await _completeProfile(tester);
    expect(find.byKey(const Key('tm-error')), findsOneWidget);
    expect(find.text('Couldn’t load this era'), findsOneWidget);
    expect(find.byKey(const Key('tm-grid')), findsNothing);

    tmdb.failDiscover = false;
    await _tap(tester, find.text('Try again'));
    expect(find.byKey(const Key('tm-error')), findsNothing);
    expect(find.byKey(const Key('tm-grid')), findsOneWidget);
    expect(find.text('Toy Story'), findsOneWidget);

    await _dispose(tester);
  });
}
