import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/domain/models.dart';

LibraryEntry makeEntry({
  required int tmdbId,
  required String title,
  MediaType mediaType = MediaType.movie,
  EntryStatus status = EntryStatus.watched,
  int? releaseYear,
  List<String> genres = const <String>[],
  List<int> genreIds = const <int>[],
  String? originalLanguage,
  int? runtime,
  String? director,
  List<String> cast = const <String>[],
  List<WatchProvider> providers = const <WatchProvider>[],
  double? rating,
  bool loved = false,
  String? notes,
  int? watchYear,
  int? watchAge,
  List<SeasonInfo> seasons = const <SeasonInfo>[],
  List<int>? watchedSeasons,
  Map<int, List<int>>? watchedEpisodes,
  DateTime? addedAt,
}) {
  final timestamp = addedAt ?? DateTime(2025, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: mediaType,
    status: status,
    title: title,
    releaseYear: releaseYear,
    genres: genres,
    genreIds: genreIds,
    originalLanguage: originalLanguage,
    runtime: runtime,
    director: director,
    cast: cast,
    providers: providers,
    enriched: true,
    rating: rating,
    loved: loved,
    notes: notes,
    watchYear: watchYear,
    watchAge: watchAge,
    seasons: seasons,
    watchedSeasons: watchedSeasons,
    watchedEpisodes: watchedEpisodes,
    source: 'test',
    addedAt: timestamp,
    updatedAt: timestamp,
  );
}

void main() {
  late AppDatabase db;
  late LibraryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LibraryRepository(db: db);
  });

  tearDown(() async {
    await db.close();
  });

  test('save and round-trip preserves every field', () async {
    final entry = makeEntry(
      tmdbId: 603,
      title: 'The Matrix',
      releaseYear: 1999,
      genres: ['Action', 'Science Fiction'],
      genreIds: [28, 878],
      originalLanguage: 'en',
      runtime: 136,
      director: 'Lana Wachowski',
      cast: ['Keanu Reeves', 'Laurence Fishburne'],
      providers: const [
        WatchProvider(id: 8, name: 'Netflix'),
        WatchProvider(id: 119, name: 'Amazon Prime Video'),
      ],
      rating: 4.5,
      loved: true,
      notes: 'Still holds up.',
      watchYear: 2001,
      watchAge: 14,
      status: EntryStatus.watched,
      seasons: const [
        SeasonInfo(number: 1, name: 'Season 1', episodeCount: 10),
      ],
      watchedSeasons: [1],
    );
    final saved = await repo.save(entry);
    expect(saved.id, isNotNull);

    final loaded = await repo.byKey(603, MediaType.movie);
    expect(loaded, isNotNull);
    expect(loaded!.title, 'The Matrix');
    expect(loaded.genres, ['Action', 'Science Fiction']);
    expect(loaded.genreIds, [28, 878]);
    expect(loaded.originalLanguage, 'en');
    expect(loaded.runtime, 136);
    expect(loaded.director, 'Lana Wachowski');
    expect(loaded.cast, ['Keanu Reeves', 'Laurence Fishburne']);
    expect(loaded.providers.map((p) => p.id), [8, 119]);
    expect(loaded.rating, 4.5);
    expect(loaded.loved, isTrue);
    expect(loaded.notes, 'Still holds up.');
    expect(loaded.watchYear, 2001);
    expect(loaded.watchAge, 14);
    expect(loaded.seasons.single.episodeCount, 10);
    expect(loaded.watchedSeasons, [1]);
    expect(loaded.enriched, isTrue);
    expect(loaded.source, 'test');
  });

  test('episode-level progress round-trips through SQLite', () async {
    await repo.save(
      makeEntry(
        tmdbId: 77,
        title: 'Episode Show',
        mediaType: MediaType.tv,
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, episodeCount: 2),
          SeasonInfo(number: 2, episodeCount: 4),
        ],
        watchedSeasons: const <int>[1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 3],
        },
      ),
    );
    final loaded = await repo.byKey(77, MediaType.tv);
    expect(loaded, isNotNull);
    expect(loaded!.watchedSeasons, const <int>[1]);
    expect(loaded.watchedEpisodes, const <int, List<int>>{
      2: <int>[1, 3],
    });

    // Clearing the map persists as SQL NULL and reads back null.
    await repo.save(loaded.copyWith(clearWatchedEpisodes: true));
    final cleared = await repo.byKey(77, MediaType.tv);
    expect(cleared!.watchedEpisodes, isNull);
  });

  test('save updates an existing row and keeps original addedAt', () async {
    final first = await repo.save(
      makeEntry(tmdbId: 1, title: 'First', addedAt: DateTime(2024, 1, 1)),
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final updated = await repo.save(
      makeEntry(
        tmdbId: 1,
        title: 'First',
        status: EntryStatus.want,
        rating: 3,
        watchYear: 2020,
        addedAt: DateTime(2030, 1, 1),
      ),
    );
    expect(updated.id, first.id);
    final all = await repo.all();
    expect(all, hasLength(1));
    expect(all.single.status, EntryStatus.want);
    expect(all.single.rating, 3);
    expect(all.single.addedAt.isAtSameMomentAs(DateTime(2024, 1, 1)), isTrue);
    expect(all.single.updatedAt.isAfter(first.updatedAt), isTrue);
  });

  test('movie and TV with the same TMDB id are separate rows', () async {
    await repo.save(makeEntry(tmdbId: 77, title: 'Movie'));
    await repo.save(
      makeEntry(tmdbId: 77, title: 'Show', mediaType: MediaType.tv),
    );
    expect(await repo.all(), hasLength(2));
    expect((await repo.byKey(77, MediaType.tv))!.title, 'Show');
    expect((await repo.byKey(77, MediaType.movie))!.title, 'Movie');
  });

  test('filters combine with AND and sort correctly', () async {
    await repo.save(
      makeEntry(
        tmdbId: 1,
        title: 'Shrek',
        releaseYear: 2001,
        genres: ['Animation', 'Comedy'],
        originalLanguage: 'en',
        runtime: 90,
        director: 'Andrew Adamson',
        cast: ['Mike Myers', 'Eddie Murphy'],
        providers: const [WatchProvider(id: 8, name: 'Netflix')],
        rating: 4.5,
        loved: true,
        watchYear: 2005,
      ),
    );
    await repo.save(
      makeEntry(
        tmdbId: 2,
        title: 'Parasite',
        releaseYear: 2019,
        genres: ['Thriller', 'Drama'],
        originalLanguage: 'ko',
        runtime: 132,
        director: 'Bong Joon-ho',
        cast: ['Song Kang-ho'],
        providers: const [WatchProvider(id: 337, name: 'Disney Plus')],
        rating: 5,
        loved: true,
        watchYear: 2020,
      ),
    );
    await repo.save(
      makeEntry(
        tmdbId: 3,
        title: 'Breaking Bad',
        mediaType: MediaType.tv,
        releaseYear: 2008,
        genres: ['Drama', 'Crime'],
        originalLanguage: 'en',
        runtime: 47,
        director: 'Vince Gilligan',
        cast: ['Bryan Cranston'],
        rating: 3.5,
        watchYear: 2012,
      ),
    );
    await repo.save(
      makeEntry(
        tmdbId: 4,
        title: 'Unwatched Thing',
        status: EntryStatus.want,
        rating: 5,
        loved: true,
      ),
    );

    Future<List<String>> titles(EntryFilter filter) async {
      final list = await repo.query(filter);
      return list.map((e) => e.title).toList();
    }

    expect(await titles(const EntryFilter()), hasLength(3));
    expect(await titles(const EntryFilter(mediaType: MediaType.tv)), [
      'Breaking Bad',
    ]);
    expect(await titles(const EntryFilter(genre: 'Drama')), [
      'Breaking Bad',
      'Parasite',
    ]);
    expect(await titles(const EntryFilter(decade: 2000)), [
      'Breaking Bad',
      'Shrek',
    ]);
    expect(await titles(const EntryFilter(releaseYear: 2019)), ['Parasite']);
    expect(await titles(const EntryFilter(minRating: 4.5)), [
      'Parasite',
      'Shrek',
    ]);
    expect(await titles(const EntryFilter(lovedOnly: true)), [
      'Parasite',
      'Shrek',
    ]);
    expect(await titles(const EntryFilter(language: 'ko')), ['Parasite']);
    expect(await titles(const EntryFilter(minRuntime: 100)), ['Parasite']);
    expect(await titles(const EntryFilter(maxRuntime: 100)), [
      'Breaking Bad',
      'Shrek',
    ]);
    expect(await titles(const EntryFilter(actor: 'Eddie Murphy')), ['Shrek']);
    expect(await titles(const EntryFilter(director: 'Bong')), ['Parasite']);
    expect(await titles(const EntryFilter(providerId: 8)), ['Shrek']);
    expect(await titles(const EntryFilter(watchedYearFrom: 2010)), [
      'Breaking Bad',
      'Parasite',
    ]);
    expect(await titles(const EntryFilter(watchedYearTo: 2006)), ['Shrek']);
    expect(await titles(const EntryFilter(query: 'shrek')), ['Shrek']);
    // Search also matches original title, cast and director.
    expect(await titles(const EntryFilter(query: 'Cranston')), [
      'Breaking Bad',
    ]);

    // Combined filters.
    final combined = await repo.query(
      const EntryFilter(
        mediaType: MediaType.movie,
        genre: 'Thriller',
        minRating: 4,
        lovedOnly: true,
      ),
    );
    expect(combined.map((e) => e.title), ['Parasite']);

    // Sorting.
    final byRating = await repo.query(
      const EntryFilter(),
      sort: LibrarySort.myRating,
      ascending: true,
    );
    expect(byRating.map((e) => e.title), ['Breaking Bad', 'Shrek', 'Parasite']);
    final byTitle = await repo.query(
      const EntryFilter(),
      sort: LibrarySort.title,
      ascending: true,
    );
    expect(byTitle.map((e) => e.title), ['Breaking Bad', 'Parasite', 'Shrek']);
    final byRuntime = await repo.query(
      const EntryFilter(),
      sort: LibrarySort.runtime,
      ascending: false,
    );
    expect(byRuntime.map((e) => e.title), [
      'Parasite',
      'Shrek',
      'Breaking Bad',
    ]);

    expect(await repo.count(const EntryFilter()), 3);
    expect(await repo.count(const EntryFilter(), onlyWatched: false), 4);
    expect(await repo.count(const EntryFilter(mediaType: MediaType.movie)), 2);

    // limit/offset pagination.
    final page = await repo.query(
      const EntryFilter(),
      sort: LibrarySort.releaseDate,
      ascending: false,
      limit: 2,
      offset: 1,
    );
    expect(page.map((e) => e.title), ['Breaking Bad', 'Shrek']);
  });

  test('entriesNeedingEnrichment only returns pending answered rows', () async {
    await repo.save(
      makeEntry(tmdbId: 1, title: 'Pending').copyWith(enriched: false),
    );
    await repo.save(
      makeEntry(tmdbId: 2, title: 'Done').copyWith(enriched: true),
    );
    await repo.save(
      makeEntry(
        tmdbId: 3,
        title: 'Not seen',
        status: EntryStatus.notSeen,
      ).copyWith(enriched: false),
    );
    final pending = await repo.entriesNeedingEnrichment();
    expect(pending.map((e) => e.title), ['Pending']);
  });

  test('presets save, list and delete', () async {
    final saved = await repo.savePreset(
      name: '  Cozy 90s  ',
      filter: const EntryFilter(decade: 1990, genre: 'Comedy', minRating: 4),
    );
    expect(saved.id, isNotNull);
    expect(saved.name, 'Cozy 90s');
    final list = await repo.presets();
    expect(list, hasLength(1));
    expect(list.single.filter.decade, 1990);
    expect(list.single.filter.genre, 'Comedy');
    expect(list.single.filter.minRating, 4);
    await repo.deletePreset(saved.id!);
    expect(await repo.presets(), isEmpty);
  });
}
