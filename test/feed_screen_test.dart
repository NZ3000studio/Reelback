import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/enrichment_service.dart';
import 'package:reelback/data/feed_service.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/tmdb/tmdb_models.dart';
import 'package:reelback/data/tmdb/token_store.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/features/feed/feed_screen.dart';
import 'package:reelback/state/auth.dart';
import 'package:reelback/state/providers.dart';

TmdbDetails sampleDetails(FeedCandidate candidate) {
  final isTv = candidate.mediaType == MediaType.tv;
  return TmdbDetails(
    summary: TmdbTitle(
      id: candidate.tmdbId,
      mediaType: candidate.mediaType,
      title: candidate.title,
      overview: candidate.overview ?? 'A great story about ${candidate.title}.',
      releaseDate: '${candidate.releaseYear ?? 2000}-01-01',
    ),
    genres: const [TmdbGenre(id: 28, name: 'Action')],
    runtime: isTv ? 45 : 100,
    numberOfSeasons: isTv ? 2 : null,
    seasons: isTv
        ? const [
            TmdbSeason(seasonNumber: 1, name: 'Season 1', episodeCount: 8),
            TmdbSeason(seasonNumber: 2, name: 'Season 2', episodeCount: 8),
          ]
        : const [],
    cast: const [
      TmdbCastMember(id: 1, name: 'Lead Actor', order: 0),
      TmdbCastMember(id: 2, name: 'Second Actor', order: 1),
    ],
    directors: const ['Some Director'],
  );
}

class FakeFeedService implements FeedService {
  FakeFeedService(
    this.items, {
    this.extraByBatch = const <int, List<FeedItem>>{},
  });

  final List<FeedItem> items;
  final Map<int, List<FeedItem>> extraByBatch;
  final List<int> requestedBatches = <int>[];

  @override
  Future<List<FeedItem>> buildQueue({
    required AppSettings settings,
    required Set<String> answeredKeys,
    Set<String> excludeKeys = const <String>{},
    math.Random? random,
    int limit = 80,
    bool forceRefresh = false,
    int pageBatch = 0,
  }) async {
    requestedBatches.add(pageBatch);
    final source = pageBatch == 0
        ? items
        : (extraByBatch[pageBatch] ?? const <FeedItem>[]);
    return source
        .where(
          (item) =>
              !answeredKeys.contains(item.key) &&
              !excludeKeys.contains(item.key),
        )
        .toList();
  }

  @override
  Future<TmdbDetails> detailsFor(FeedCandidate candidate) async =>
      sampleDetails(candidate);

  @override
  Future<void> prefetch(Iterable<FeedItem> items) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeEnrichmentService implements EnrichmentService {
  @override
  bool get isRunning => false;

  @override
  Future<void> enrichPending({required String region}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

FeedItem item(int id, String title, {MediaType type = MediaType.movie}) {
  return FeedItem(
    candidate: FeedCandidate(
      tmdbId: id,
      mediaType: type,
      title: title,
      releaseYear: 2001,
      overview: 'Overview of $title',
      voteAverage: 7.8,
      voteCount: 1200,
      popularity: 50,
      genreIds: const [28],
      originalLanguage: 'en',
    ),
    reasons: const ['Because you watched Shrek'],
    score: 0.9,
  );
}

Future<void> pumpFeed(
  WidgetTester tester, {
  required AppDatabase db,
  required FakeFeedService feed,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        feedServiceProvider.overrideWithValue(feed),
        enrichmentServiceProvider.overrideWithValue(FakeEnrichmentService()),
        tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
      ],
      child: MaterialApp(theme: AppTheme.dark(), home: const FeedScreen()),
    ),
  );
  await tester.pump();
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> pumpFeedRetries(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  late AppDatabase db;
  late LibraryRepository library;
  late FakeFeedService feed;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    library = LibraryRepository(db: db);
    feed = FakeFeedService(<FeedItem>[
      item(1, 'First Movie'),
      item(2, 'Second Movie'),
      item(3, 'Third Show', type: MediaType.tv),
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('feed shows a card with reason, meta and four actions', (
    tester,
  ) async {
    await pumpFeed(tester, db: db, feed: feed);

    expect(find.text('First Movie'), findsOneWidget);
    expect(find.text('Because you watched Shrek'), findsOneWidget);
    expect(find.text('Overview of First Movie'), findsOneWidget);
    expect(find.byKey(const Key('feed-watched')), findsOneWidget);
    expect(find.byKey(const Key('feed-not-seen')), findsOneWidget);
    expect(find.byKey(const Key('feed-want')), findsOneWidget);
    expect(find.byKey(const Key('feed-not-interested')), findsOneWidget);
    expect(find.byKey(const Key('feed-undo')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('Watched advances the feed and quick panel edits the entry', (
    tester,
  ) async {
    await pumpFeed(tester, db: db, feed: feed);

    await tester.tap(find.byKey(const Key('feed-watched')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final saved = await library.byKey(1, MediaType.movie);
    expect(saved, isNotNull);
    expect(saved!.status, EntryStatus.watched);

    // Feed advanced immediately; only a small circle appears until tapped.
    expect(find.text('Second Movie'), findsOneWidget);
    expect(find.byKey(const Key('feed-quick-circle')), findsOneWidget);
    expect(find.text('Watched · First Movie'), findsNothing);

    // Pressing the circle reveals the rating quick panel.
    await tester.tap(find.byKey(const Key('feed-quick-circle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Watched · First Movie'), findsOneWidget);

    // Quick "This year" sets the watch year without blocking the feed.
    await tester.tap(find.byKey(const Key('feed-quick-this-year')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final dated = await library.byKey(1, MediaType.movie);
    expect(dated!.watchYear, DateTime.now().year);

    // Undo restores the card and removes the entry again.
    await tester.tap(find.byKey(const Key('feed-undo')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(await library.byKey(1, MediaType.movie), isNull);
    expect(find.text('First Movie'), findsOneWidget);
    expect(find.textContaining('Watched ·'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('quick panel sits near the top and dismisses on any other tap', (
    tester,
  ) async {
    await pumpFeed(tester, db: db, feed: feed);

    await tester.tap(find.byKey(const Key('feed-watched')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('feed-quick-circle')), findsOneWidget);

    await tester.tap(find.byKey(const Key('feed-quick-circle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Watched · First Movie'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Watched · First Movie')).dy,
      lessThan(240),
      reason: 'quick panel should slide down from above the card content',
    );

    // A single tap on the next card only dismisses the panel; it must not
    // answer the card.
    await tester.tap(find.text('Second Movie'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Watched · First Movie'), findsNothing);
    expect(find.byKey(const Key('feed-quick-circle')), findsNothing);
    expect(find.text('Second Movie'), findsOneWidget);
    expect(await library.byKey(2, MediaType.movie), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('quick panel rates from 1 to 10 and can be cleared', (
    tester,
  ) async {
    await pumpFeed(tester, db: db, feed: feed);

    await tester.tap(find.byKey(const Key('feed-watched')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('feed-quick-circle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('–/10'), findsOneWidget);
    tester.widget<Slider>(find.byKey(const Key('rating-slider'))).onChanged!(8);
    await tester.pump();
    expect(find.text('8/10'), findsOneWidget);

    tester.widget<Slider>(find.byKey(const Key('rating-slider'))).onChangeEnd!(
      8,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final rated = await library.byKey(1, MediaType.movie);
    expect(
      rated!.rating,
      4.0,
      reason: '8/10 maps to the stored 4.0 half-scale',
    );

    await tester.tap(find.byKey(const Key('rating-clear')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final cleared = await library.byKey(1, MediaType.movie);
    expect(cleared!.rating, isNull);
    expect(find.text('–/10'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets(
    'answer notice slides from top, supports undo and clears on tap',
    (tester) async {
      await pumpFeed(tester, db: db, feed: feed);

      await tester.tap(find.byKey(const Key('feed-not-seen')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Only a small circle appears until it is pressed.
      expect(find.byKey(const Key('feed-notice-circle')), findsOneWidget);
      expect(find.textContaining('Noted:'), findsNothing);
      expect(find.byKey(const Key('feed-notice-action')), findsNothing);

      await tester.tap(find.byKey(const Key('feed-notice-circle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Noted: haven’t seen it · First Movie'), findsOneWidget);
      expect(
        tester.getTopLeft(find.textContaining('Noted:')).dy,
        lessThan(240),
      );
      expect(find.byKey(const Key('feed-notice-action')), findsOneWidget);

      // Undo from the notice restores the card and shows a short confirmation.
      await tester.tap(find.byKey(const Key('feed-notice-action')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(await library.byKey(1, MediaType.movie), isNull);
      expect(find.text('First Movie'), findsOneWidget);
      expect(find.byKey(const Key('feed-notice-circle')), findsOneWidget);
      expect(find.textContaining('Restored'), findsNothing);

      await tester.tap(find.byKey(const Key('feed-notice-circle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Restored'), findsOneWidget);

      // Next tap anywhere clears the notice without changing the feed.
      await tester.tap(find.text('First Movie'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Restored'), findsNothing);
      expect(find.text('First Movie'), findsOneWidget);

      // A fresh notice also disappears on the next tap.
      await tester.tap(find.byKey(const Key('feed-not-seen')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const Key('feed-notice-circle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Noted:'), findsOneWidget);
      await tester.tap(find.text('Second Movie'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Noted:'), findsNothing);
      expect(find.text('Second Movie'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );

  testWidgets('clearing a batch automatically loads a deeper TMDB batch', (
    tester,
  ) async {
    final batched = FakeFeedService(
      <FeedItem>[item(1, 'First Movie')],
      extraByBatch: <int, List<FeedItem>>{
        1: <FeedItem>[item(2, 'Second Movie')],
      },
    );
    await pumpFeed(tester, db: db, feed: batched);

    await tester.tap(find.byKey(const Key('feed-not-seen')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(batched.requestedBatches.first, 0);
    expect(batched.requestedBatches, contains(1));
    expect(find.text('Second Movie'), findsOneWidget);
    expect(find.text('That’s everything for now'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('empty feed automatically retries and finds a deeper batch', (
    tester,
  ) async {
    final batched = FakeFeedService(
      <FeedItem>[item(1, 'First Movie')],
      extraByBatch: <int, List<FeedItem>>{
        5: <FeedItem>[item(5, 'Fresh Movie')],
      },
    );
    await pumpFeed(tester, db: db, feed: batched);

    await tester.tap(find.byKey(const Key('feed-not-seen')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // It keeps looking automatically instead of showing the empty state.
    expect(find.text('Finding more for you…'), findsOneWidget);
    expect(find.text('That’s everything for now'), findsNothing);

    await pumpFeedRetries(tester);

    expect(batched.requestedBatches, contains(5));
    expect(find.text('Fresh Movie'), findsOneWidget);
    expect(find.text('That’s everything for now'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('empty first queue retries automatically until titles appear', (
    tester,
  ) async {
    final batched = FakeFeedService(
      const <FeedItem>[],
      extraByBatch: <int, List<FeedItem>>{
        5: <FeedItem>[item(5, 'Fresh Movie')],
      },
    );
    await pumpFeed(tester, db: db, feed: batched);

    expect(batched.requestedBatches, contains(5));
    expect(find.text('Fresh Movie'), findsOneWidget);
    expect(find.text('That’s everything for now'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('refresh retries automatically until a deeper batch loads', (
    tester,
  ) async {
    final batched = FakeFeedService(
      <FeedItem>[item(1, 'First Movie')],
      extraByBatch: <int, List<FeedItem>>{
        6: <FeedItem>[item(6, 'Refreshed Movie')],
      },
    );
    await pumpFeed(tester, db: db, feed: batched);

    await tester.tap(find.byKey(const Key('feed-refresh')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Finding something you’ve seen…'), findsOneWidget);

    await pumpFeedRetries(tester);

    expect(batched.requestedBatches, contains(6));
    expect(find.text('Refreshed Movie'), findsOneWidget);
    expect(find.text('That’s everything for now'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('empty state Look for more searches deeper after auto retries', (
    tester,
  ) async {
    final batched = FakeFeedService(
      <FeedItem>[item(1, 'First Movie')],
      extraByBatch: <int, List<FeedItem>>{
        13: <FeedItem>[item(13, 'Deeper Movie')],
      },
    );
    await pumpFeed(tester, db: db, feed: batched);

    await tester.tap(find.byKey(const Key('feed-not-seen')));
    await tester.pump();
    await pumpFeedRetries(tester);

    expect(find.text('That’s everything for now'), findsOneWidget);
    expect(find.text('Deeper Movie'), findsNothing);
    expect(batched.requestedBatches, contains(12));

    await tester.tap(find.byKey(const Key('feed-empty-refresh')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(batched.requestedBatches, contains(13));
    expect(find.text('Deeper Movie'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('double tap marks watched + loved', (tester) async {
    await pumpFeed(tester, db: db, feed: feed);

    await tester.tap(find.text('First Movie'));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.text('First Movie'));
    await tester.pump();
    expect(find.byKey(const Key('feed-heart-burst')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));

    final saved = await library.byKey(1, MediaType.movie);
    expect(saved, isNotNull);
    expect(saved!.status, EntryStatus.watched);
    expect(saved.loved, isTrue);
    expect(find.text('Second Movie'), findsOneWidget);

    // The heart animation finishes and removes itself.
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byKey(const Key('feed-heart-burst')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('swipes answer and navigate cards', (tester) async {
    await pumpFeed(tester, db: db, feed: feed);

    // Swipe left = Not seen.
    await tester.drag(find.text('First Movie'), const Offset(-240, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final notSeen = await library.byKey(1, MediaType.movie);
    expect(notSeen!.status, EntryStatus.notSeen);
    expect(find.text('Second Movie'), findsOneWidget);

    // Swipe right = Watched.
    await tester.drag(find.text('Second Movie'), const Offset(240, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final watched = await library.byKey(2, MediaType.movie);
    expect(watched!.status, EntryStatus.watched);
    expect(find.text('Third Show'), findsOneWidget);

    // Swipe up moves to the next card and swipe down returns.
    await tester.drag(find.text('Third Show'), const Offset(0, -180));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Only one card left, so swiping up stays put.
    expect(find.text('Third Show'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('answering the last card retries a few times before empty', (
    tester,
  ) async {
    final single = FakeFeedService(<FeedItem>[item(1, 'Only Movie')]);
    await pumpFeed(tester, db: db, feed: single);
    expect(find.text('Only Movie'), findsOneWidget);

    await tester.tap(find.byKey(const Key('feed-not-interested')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Finding more for you…'), findsOneWidget);

    await pumpFeedRetries(tester);

    final saved = await library.byKey(1, MediaType.movie);
    expect(saved!.status, EntryStatus.notInterested);
    expect(
      single.requestedBatches,
      containsAll(<int>[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]),
    );
    expect(find.text('That’s everything for now'), findsOneWidget);
    expect(find.byKey(const Key('feed-empty-refresh')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('TV quick panel lets you choose seasons', (tester) async {
    final tvOnly = FakeFeedService(<FeedItem>[
      item(3, 'Third Show', type: MediaType.tv),
    ]);
    await pumpFeed(tester, db: db, feed: tvOnly);

    await tester.tap(find.byKey(const Key('feed-watched')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('feed-quick-circle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Watched · Third Show'), findsOneWidget);
    expect(find.byKey(const Key('feed-whole-show')), findsOneWidget);
    expect(find.byKey(const Key('feed-season-1')), findsOneWidget);
    expect(find.byKey(const Key('feed-season-2')), findsOneWidget);

    // Whole show is the default. Tapping S1 unticks it.
    await tester.tap(find.byKey(const Key('feed-season-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final partial = await library.byKey(3, MediaType.tv);
    expect(partial!.watchedSeasons, [2]);

    // Tapping S1 again restores whole show.
    await tester.tap(find.byKey(const Key('feed-season-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final whole = await library.byKey(3, MediaType.tv);
    expect(whole!.watchedSeasons, isNull);
    expect(whole.isWholeShowWatched, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('top bar opens the recommendations route', (tester) async {
    final router = GoRouter(
      initialLocation: '/for-you',
      routes: <RouteBase>[
        GoRoute(
          path: '/for-you',
          builder: (context, state) => const FeedScreen(),
        ),
        GoRoute(
          path: '/recommendations',
          builder: (context, state) =>
              const Scaffold(body: Text('Recommendations route')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          feedServiceProvider.overrideWithValue(feed),
          enrichmentServiceProvider.overrideWithValue(FakeEnrichmentService()),
          tokenStoreProvider.overrideWithValue(MemoryTokenStore()),
        ],
        child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
      ),
    );
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    final button = find.byKey(const Key('feed-recommendations'));
    expect(button, findsOneWidget);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Recommendations route'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
