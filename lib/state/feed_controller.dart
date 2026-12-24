import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/feed_service.dart';
import '../domain/models.dart';
import 'library_actions.dart';
import 'providers.dart';

/// Everything needed to undo the last feed answer.
class FeedUndo {
  const FeedUndo({
    required this.item,
    required this.index,
    required this.previousEntry,
    required this.previousWeights,
    required this.status,
  });

  final FeedItem item;
  final int index;
  final LibraryEntry? previousEntry;
  final TasteWeights previousWeights;
  final EntryStatus status;
}

/// State of the For You feed: unanswered cards, cursor, undo slot and the
/// non-blocking quick panel shown right after marking something watched.
class FeedSession {
  const FeedSession({
    this.items = const <FeedItem>[],
    this.index = 0,
    this.lastUndo,
    this.quickItem,
    this.quickEntry,
    this.loadingMore = false,
  });

  final List<FeedItem> items;
  final int index;
  final FeedUndo? lastUndo;

  /// The card and saved entry the quick rating / "when?" panel refers to.
  final FeedItem? quickItem;
  final LibraryEntry? quickEntry;
  final bool loadingMore;

  bool get isEmpty => items.isEmpty;
  bool get isExhausted => items.isEmpty && !loadingMore;

  FeedItem? get current {
    if (items.isEmpty) return null;
    return items[index.clamp(0, items.length - 1)];
  }

  bool get canGoPrevious => index > 0;
  bool get canGoNext => index < items.length - 1;

  FeedSession copyWith({
    List<FeedItem>? items,
    int? index,
    FeedUndo? lastUndo,
    bool clearUndo = false,
    FeedItem? quickItem,
    LibraryEntry? quickEntry,
    bool clearQuick = false,
    bool? loadingMore,
  }) {
    return FeedSession(
      items: items ?? this.items,
      index: index ?? this.index,
      lastUndo: clearUndo ? null : (lastUndo ?? this.lastUndo),
      quickItem: clearQuick ? null : (quickItem ?? this.quickItem),
      quickEntry: clearQuick ? null : (quickEntry ?? this.quickEntry),
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

final feedControllerProvider =
    AsyncNotifierProvider<FeedController, FeedSession>(FeedController.new);

class FeedController extends AsyncNotifier<FeedSession> {
  /// How many deeper TMDB batches to try in one go before showing the empty
  /// state. Usually the first batch already contains fresh titles.
  static const int _batchAttempts = 4;

  /// Next unused discover batch. Batches walk deeper into TMDB so each
  /// load-more / refresh surfaces titles that were not in earlier pools.
  int _nextBatch = 0;

  @override
  Future<FeedSession> build() async {
    // Read (not watch): settings changes (e.g. learned weights) must not
    // rebuild the session mid-feed.
    final settings = await ref.read(appSettingsProvider.future);
    var batch = _nextBatch;
    var items = const <FeedItem>[];
    for (var attempt = 0; attempt < _batchAttempts; attempt++) {
      items = await _loadQueue(settings: settings, pageBatch: batch);
      batch++;
      if (items.isNotEmpty) break;
    }
    _nextBatch = batch;
    _prefetchFrom(items, 0);
    return FeedSession(items: items);
  }

  Future<List<FeedItem>> _loadQueue({
    required AppSettings settings,
    Set<String> excludeKeys = const <String>{},
    bool forceRefresh = false,
    int limit = 80,
    int pageBatch = 0,
  }) async {
    final library = ref.read(libraryRepositoryProvider);
    final answered = <String>{
      for (final entry in await library.all()) entry.key,
    };
    return ref
        .read(feedServiceProvider)
        .buildQueue(
          settings: settings,
          answeredKeys: answered,
          excludeKeys: excludeKeys,
          limit: limit,
          forceRefresh: forceRefresh,
          pageBatch: pageBatch,
        );
  }

  void _prefetchFrom(List<FeedItem> items, int index) {
    if (items.isEmpty) return;
    final start = (index + 1).clamp(0, items.length);
    final end = math.min(items.length, start + 5);
    if (start >= end) return;
    final service = ref.read(feedServiceProvider);
    unawaited(service.prefetch(items.sublist(start, end)));
  }

  void _enrichInBackground() {
    final region =
        ref.read(appSettingsProvider).value?.profile.countryCode ?? 'US';
    unawaited(
      ref
          .read(enrichmentServiceProvider)
          .enrichPending(region: region)
          .catchError((Object _) {}),
    );
  }

  /// Answers the current card. Returns the saved entry, or null when the feed
  /// is empty. The answered card is removed from the session immediately.
  Future<LibraryEntry?> answerCurrent({
    required EntryStatus status,
    bool loved = false,
  }) async {
    final session = state.value;
    final item = session?.current;
    if (session == null || item == null) return null;

    final actions = ref.read(libraryActionsProvider);
    final library = ref.read(libraryRepositoryProvider);
    final previousEntry = await library.byKey(
      item.candidate.tmdbId,
      item.candidate.mediaType,
    );
    final previousWeights =
        ref.read(appSettingsProvider).value?.weights ?? const TasteWeights();
    final saved = await actions.answerFromCandidate(
      item.candidate,
      status,
      source: 'feed',
      loved: loved,
    );

    final latest = state.value ?? session;
    final items = latest.items.toList()..removeAt(latest.index);
    final index = items.isEmpty ? 0 : latest.index.clamp(0, items.length - 1);
    final undo = FeedUndo(
      item: item,
      index: latest.index,
      previousEntry: previousEntry,
      previousWeights: previousWeights,
      status: status,
    );
    final isWatched = status == EntryStatus.watched;
    state = AsyncData(
      latest.copyWith(
        items: items,
        index: index,
        lastUndo: undo,
        quickItem: isWatched ? item : null,
        quickEntry: isWatched ? saved : null,
        clearQuick: !isWatched,
      ),
    );
    _enrichInBackground();
    _prefetchFrom(items, index);
    if (items.isEmpty || items.length - index <= 3) {
      unawaited(loadMore());
    }
    return saved;
  }

  /// Saves edits from the non-blocking quick panel (rating, when, seasons).
  Future<void> updateQuickEntry(LibraryEntry entry) async {
    final session = state.value;
    if (session == null) return;
    final saved = await ref.read(libraryActionsProvider).updateEntry(entry);
    final latest = state.value ?? session;
    if (latest.quickEntry == null) return;
    if (latest.quickEntry!.key != saved.key) return;
    state = AsyncData(latest.copyWith(quickEntry: saved));
  }

  void dismissQuickPanel() {
    final session = state.value;
    if (session == null || session.quickEntry == null) return;
    state = AsyncData(session.copyWith(clearQuick: true));
  }

  /// Restores the last answered card (entry, position and learned weights).
  Future<void> undo() async {
    final session = state.value;
    final undo = session?.lastUndo;
    if (session == null || undo == null) return;
    final library = ref.read(libraryRepositoryProvider);
    final candidate = undo.item.candidate;
    final previous = undo.previousEntry;
    if (previous == null) {
      await library.deleteByKey(candidate.tmdbId, candidate.mediaType);
    } else {
      await library.save(previous);
    }
    await ref
        .read(appSettingsProvider.notifier)
        .setWeights(undo.previousWeights);

    final latest = state.value ?? session;
    final items = latest.items.toList();
    final at = undo.index.clamp(0, items.length);
    items.insert(at, undo.item);
    state = AsyncData(
      latest.copyWith(
        items: items,
        index: at,
        clearUndo: true,
        clearQuick: true,
      ),
    );
    _prefetchFrom(items, at);
  }

  /// Moves to the next card (swipe up). Loads more cards at the end.
  Future<void> next() async {
    final session = state.value;
    if (session == null) return;
    if (session.index < session.items.length - 1) {
      state = AsyncData(
        session.copyWith(index: session.index + 1, clearQuick: true),
      );
      _prefetchFrom(session.items, session.index + 1);
      return;
    }
    if (session.loadingMore) return;
    await loadMore();
    final updated = state.value;
    if (updated == null) return;
    if (updated.index < updated.items.length - 1) {
      state = AsyncData(
        updated.copyWith(index: updated.index + 1, clearQuick: true),
      );
      _prefetchFrom(updated.items, updated.index + 1);
    }
  }

  /// Moves back to the previous card (swipe down).
  void previous() {
    final session = state.value;
    if (session == null || session.index <= 0) return;
    state = AsyncData(
      session.copyWith(index: session.index - 1, clearQuick: true),
    );
    _prefetchFrom(session.items, session.index - 1);
  }

  /// Appends another slice of candidates from the next deeper TMDB batches.
  Future<void> loadMore() async {
    final session = state.value;
    if (session == null || session.loadingMore) return;
    state = AsyncData(session.copyWith(loadingMore: true));
    var batch = _nextBatch;
    try {
      final existing = session.items.map((item) => item.key).toSet();
      final settings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      var fresh = const <FeedItem>[];
      for (var attempt = 0; attempt < _batchAttempts; attempt++) {
        final more = await _loadQueue(
          settings: settings,
          excludeKeys: existing,
          limit: 40,
          pageBatch: batch,
        );
        batch++;
        fresh = more
            .where((item) => !existing.contains(item.key))
            .toList(growable: false);
        if (fresh.isNotEmpty) break;
      }
      _nextBatch = batch;
      final latest = state.value ?? session;
      final latestKeys = latest.items.map((item) => item.key).toSet();
      final uniqueFresh = fresh
          .where((item) => !latestKeys.contains(item.key))
          .toList(growable: false);
      final merged = <FeedItem>[...latest.items, ...uniqueFresh];
      state = AsyncData(latest.copyWith(items: merged, loadingMore: false));
      _prefetchFrom(merged, latest.index);
    } catch (_) {
      final latest = state.value ?? session;
      state = AsyncData(latest.copyWith(loadingMore: false));
    }
  }

  /// Rebuilds the feed from the next deeper batch, so even a fully answered
  /// feed finds fresh titles instead of repeating the same pool.
  Future<void> refresh({bool forceRefresh = false}) async {
    state = const AsyncLoading();
    var batch = _nextBatch;
    try {
      final settings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      var items = const <FeedItem>[];
      for (var attempt = 0; attempt < _batchAttempts; attempt++) {
        items = await _loadQueue(
          settings: settings,
          forceRefresh: forceRefresh,
          pageBatch: batch,
        );
        batch++;
        if (items.isNotEmpty) break;
      }
      _nextBatch = batch;
      _prefetchFrom(items, 0);
      state = AsyncData(FeedSession(items: items));
    } catch (error, stack) {
      state = AsyncError<FeedSession>(error, stack);
    }
  }
}
