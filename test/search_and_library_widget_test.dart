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
import 'package:reelback/features/library/library_screen.dart';
import 'package:reelback/features/search/search_screen.dart';
import 'package:reelback/state/providers.dart';

class _FakeTmdbRepository implements TmdbRepository {
  final List<String> queries = <String>[];
  final List<int> requestedPages = <int>[];
  TmdbException? error;
  int totalPages = 2;

  @override
  Future<TmdbPage<TmdbTitle>> search(
    String query, {
    MediaType? type,
    int page = 1,
    bool forceRefresh = false,
  }) async {
    queries.add('$query|${type?.key ?? 'all'}');
    requestedPages.add(page);
    final failure = error;
    if (failure != null) throw failure;
    if (page == 1) {
      return TmdbPage<TmdbTitle>(
        page: 1,
        totalPages: totalPages,
        totalResults: totalPages == 1 ? 1 : 2,
        results: <TmdbTitle>[
          TmdbTitle(
            id: 808,
            mediaType: type ?? MediaType.movie,
            title: 'Shrek',
            releaseDate: '2001-05-18',
            overview: 'An ogre rescues a princess.',
            voteAverage: 7.8,
            voteCount: 18000,
          ),
        ],
      );
    }
    return const TmdbPage<TmdbTitle>(
      page: 2,
      totalPages: 2,
      totalResults: 2,
      results: <TmdbTitle>[
        TmdbTitle(
          id: 809,
          mediaType: MediaType.movie,
          title: 'Shrek 2',
          releaseDate: '2004-05-19',
        ),
      ],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('search debounces typing, shows results and paginates', (
    tester,
  ) async {
    final fake = _FakeTmdbRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [tmdbRepositoryProvider.overrideWithValue(fake)],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Find something you watched'), findsOneWidget);

    // Typing three quick characters only triggers one request.
    await tester.enterText(find.byKey(const Key('search-field')), 's');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(const Key('search-field')), 'sh');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(const Key('search-field')), 'shrek');
    await tester.pump(const Duration(milliseconds: 100));
    expect(fake.queries, isEmpty);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(fake.queries, ['shrek|all']);
    expect(find.text('Shrek'), findsOneWidget);
    expect(find.text('2 results · showing 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('search-load-more')));
    await tester.pump();
    await tester.pump();
    expect(fake.requestedPages, [1, 2]);
    expect(find.text('Shrek 2'), findsOneWidget);

    // Switching to TV re-runs the search with the type filter.
    await tester.tap(find.text('TV Shows'));
    await tester.pump();
    await tester.pump();
    expect(fake.queries.last, 'shrek|tv');
  });

  testWidgets('search shows a friendly error and can retry', (tester) async {
    final fake = _FakeTmdbRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [tmdbRepositoryProvider.overrideWithValue(fake)],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchScreen()),
      ),
    );
    await tester.pump();
    fake.error = const TmdbException.network();
    await tester.enterText(find.byKey(const Key('search-field')), 'dune');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(
      find.text("Couldn't reach TMDB. Check your connection."),
      findsOneWidget,
    );

    fake.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Shrek'), findsOneWidget);
  });

  testWidgets('library reads watched entries from the database', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(theme: AppTheme.dark(), home: const LibraryScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Your library is empty'), findsOneWidget);

    final now = DateTime(2026, 1, 1);
    await library.save(
      LibraryEntry(
        tmdbId: 603,
        mediaType: MediaType.movie,
        status: EntryStatus.watched,
        title: 'The Matrix',
        releaseYear: 1999,
        rating: 4.5,
        loved: true,
        addedAt: now,
        updatedAt: now,
      ),
    );
    await library.save(
      LibraryEntry(
        tmdbId: 999,
        mediaType: MediaType.movie,
        status: EntryStatus.want,
        title: 'Want Only',
        addedAt: now,
        updatedAt: now,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('1 title watched'), findsOneWidget);
    expect(find.text('The Matrix'), findsOneWidget);
    expect(find.text('Want Only'), findsNothing);
    expect(find.text('9/10'), findsOneWidget);
    expect(find.byKey(const Key('library-add')), findsOneWidget);

    // Tear the ProviderScope down inside the test so drift's stream-close
    // microtask timer is flushed before the test ends.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
