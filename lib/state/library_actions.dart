import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/entry_builder.dart';
import '../data/tmdb/tmdb_models.dart';
import '../domain/guessing_engine.dart';
import '../domain/models.dart';
import '../domain/up_next.dart';
import 'providers.dart';

final libraryActionsProvider = Provider<LibraryActions>(
  (ref) => LibraryActions(ref),
);

/// Single entry point for every library mutation in the UI. Keeps the
/// guessing-engine learning and timestamps consistent.
class LibraryActions {
  LibraryActions(this._ref);

  final Ref _ref;

  AppSettings get _settings =>
      _ref.read(appSettingsProvider).value ?? const AppSettings();

  Future<void> _learn(LibraryEntry entry) async {
    final current =
        _ref.read(appSettingsProvider).value?.weights ?? const TasteWeights();
    final next = learnFromAnswer(
      weights: current,
      status: entry.status,
      loved: entry.loved,
      genreIds: entry.genreIds,
      releaseYear: entry.releaseYear,
      originalLanguage: entry.originalLanguage,
    );
    await _ref.read(appSettingsProvider.notifier).setWeights(next);
  }

  /// Sets any status for a title whose full TMDB details are loaded (title
  /// page, time machine, imports).
  Future<LibraryEntry> setStatusFromDetails(
    TmdbDetails details,
    EntryStatus status, {
    String source = 'title',
    int? watchYear,
    int? watchAge,
    double? rating,
    bool? loved,
    List<int>? watchedSeasons,
    Map<int, List<int>>? watchedEpisodes,
  }) async {
    final library = _ref.read(libraryRepositoryProvider);
    final country = _settings.profile.countryCode;
    final now = DateTime.now();
    final existing = await library.byKey(
      details.summary.id,
      details.summary.mediaType,
    );

    LibraryEntry entry;
    if (existing == null) {
      entry = buildEntryFromDetails(
        details,
        status: status,
        source: source,
        region: country,
        watchYear: status == EntryStatus.watched ? watchYear : null,
        watchAge: status == EntryStatus.watched ? watchAge : null,
        rating: status == EntryStatus.watched ? rating : null,
        loved: loved ?? false,
        watchedSeasons: status == EntryStatus.watched ? watchedSeasons : null,
        watchedEpisodes: status == EntryStatus.watched ? watchedEpisodes : null,
        now: now,
      );
    } else {
      entry = enrichEntryWithDetails(
        existing,
        details,
        region: country,
      ).copyWith(status: status, updatedAt: now);
      if (status == EntryStatus.watched) {
        if (watchYear != null || watchAge != null) {
          entry = entry.copyWith(watchYear: watchYear, watchAge: watchAge);
        }
        if (rating != null) entry = entry.copyWith(rating: rating);
        if (loved != null) entry = entry.copyWith(loved: loved);
        if (watchedSeasons != null) {
          entry = entry.copyWith(
            watchedSeasons: watchedSeasons,
            watchedEpisodes: watchedEpisodes,
            clearWatchedEpisodes: watchedEpisodes == null,
            clearProgress: true,
          );
        } else if (watchedEpisodes != null) {
          entry = entry.copyWith(watchedEpisodes: watchedEpisodes);
        }
      } else if (loved != null) {
        entry = entry.copyWith(loved: loved);
      }
    }
    final hadQueueRank = existing?.watchSoonRank != null;
    if (entry.status != EntryStatus.want && entry.watchSoonRank != null) {
      entry = entry.copyWith(clearWatchSoonRank: true);
    }

    final saved = await library.save(entry);
    if (hadQueueRank && saved.watchSoonRank == null) {
      await _compactWatchSoon();
    }
    await _learn(saved);
    return saved;
  }

  /// Marks a title watched straight from a TMDB list result (Time Machine
  /// onboarding). Metadata is filled in later by the enrichment service.
  FeedCandidate _candidateFromSummary(TmdbTitle title, String source) {
    return FeedCandidate(
      tmdbId: title.id,
      mediaType: title.mediaType,
      title: title.title,
      originalTitle: title.originalTitle,
      overview: title.overview,
      posterPath: title.posterPath,
      backdropPath: title.backdropPath,
      releaseYear: title.releaseYear,
      voteAverage: title.voteAverage,
      voteCount: title.voteCount,
      popularity: title.popularity,
      genreIds: title.genreIds,
      originalLanguage: title.originalLanguage,
      source: source,
    );
  }

  Future<LibraryEntry> markWatchedFromSummary(
    TmdbTitle title, {
    int? watchYear,
    int? watchAge,
    String source = 'onboarding',
  }) {
    return answerFromCandidate(
      _candidateFromSummary(title, source),
      EntryStatus.watched,
      source: source,
      watchYear: watchYear,
      watchAge: watchAge,
    );
  }

  /// Adds a TMDB search/collection result to the watchlist.
  Future<LibraryEntry> markWantFromSummary(
    TmdbTitle title, {
    String source = 'unfinished',
  }) {
    return answerFromCandidate(
      _candidateFromSummary(title, source),
      EntryStatus.want,
      source: source,
    );
  }

  /// Answers a candidate from the For You feed (details may be prefetched).
  Future<LibraryEntry> answerFromCandidate(
    FeedCandidate candidate,
    EntryStatus status, {
    TmdbDetails? details,
    String source = 'feed',
    int? watchYear,
    int? watchAge,
    double? rating,
    bool? loved,
    List<int>? watchedSeasons,
    Map<int, List<int>>? watchedEpisodes,
  }) async {
    final library = _ref.read(libraryRepositoryProvider);
    final settings = _settings;
    final country = settings.profile.countryCode;
    final now = DateTime.now();
    final existing = await library.byKey(candidate.tmdbId, candidate.mediaType);

    if (existing != null) {
      return _answerExisting(
        existing,
        status,
        details: details,
        country: country,
        watchYear: watchYear,
        watchAge: watchAge,
        rating: rating,
        loved: loved,
        watchedSeasons: watchedSeasons,
        watchedEpisodes: watchedEpisodes,
      );
    }

    LibraryEntry created;
    if (details != null) {
      created = buildEntryFromDetails(
        details,
        status: status,
        source: source,
        region: country,
        watchYear: status == EntryStatus.watched ? watchYear : null,
        watchAge: status == EntryStatus.watched ? watchAge : null,
        rating: status == EntryStatus.watched ? rating : null,
        loved: loved ?? false,
        watchedSeasons: status == EntryStatus.watched ? watchedSeasons : null,
        watchedEpisodes: status == EntryStatus.watched ? watchedEpisodes : null,
        now: now,
      );
    } else {
      created = buildEntryFromCandidate(
        candidate,
        status: status,
        source: source,
        genreMap: _ref.read(genreMapProvider).value ?? const <int, String>{},
        region: country,
        watchYear: status == EntryStatus.watched ? watchYear : null,
        watchAge: status == EntryStatus.watched ? watchAge : null,
        rating: status == EntryStatus.watched ? rating : null,
        loved: loved ?? false,
        watchedSeasons: status == EntryStatus.watched ? watchedSeasons : null,
        watchedEpisodes: status == EntryStatus.watched ? watchedEpisodes : null,
        now: now,
      );
    }
    final saved = await library.save(created);
    await _learn(saved);
    return saved;
  }

  Future<LibraryEntry> _answerExisting(
    LibraryEntry existing,
    EntryStatus status, {
    TmdbDetails? details,
    required String country,
    int? watchYear,
    int? watchAge,
    double? rating,
    bool? loved,
    List<int>? watchedSeasons,
    Map<int, List<int>>? watchedEpisodes,
  }) async {
    final library = _ref.read(libraryRepositoryProvider);
    final now = DateTime.now();
    var entry = details != null
        ? enrichEntryWithDetails(existing, details, region: country)
        : existing;
    entry = entry.copyWith(status: status, updatedAt: now);
    if (status == EntryStatus.watched) {
      if (watchYear != null || watchAge != null) {
        entry = entry.copyWith(watchYear: watchYear, watchAge: watchAge);
      }
      if (rating != null) entry = entry.copyWith(rating: rating);
      if (loved != null) entry = entry.copyWith(loved: loved);
      if (watchedSeasons != null) {
        entry = entry.copyWith(
          watchedSeasons: watchedSeasons,
          watchedEpisodes: watchedEpisodes,
          clearWatchedEpisodes: watchedEpisodes == null,
          clearProgress: true,
        );
      } else if (watchedEpisodes != null) {
        entry = entry.copyWith(watchedEpisodes: watchedEpisodes);
      }
    } else if (loved != null) {
      entry = entry.copyWith(loved: loved);
    }
    final hadQueueRank = existing.watchSoonRank != null;
    if (entry.status != EntryStatus.want && entry.watchSoonRank != null) {
      entry = entry.copyWith(clearWatchSoonRank: true);
    }
    final saved = await library.save(entry);
    if (hadQueueRank && saved.watchSoonRank == null) {
      await _compactWatchSoon();
    }
    await _learn(saved);
    return saved;
  }

  /// Saves edits (rating, notes, seasons, rewatch count…). Learning is not
  /// re-applied for pure edits.
  Future<LibraryEntry> updateEntry(LibraryEntry entry) async {
    final normalized = _normalizedEntry(entry);
    final saved = await _ref.read(libraryRepositoryProvider).save(normalized);
    if (normalized.watchSoonRank == null && entry.watchSoonRank != null) {
      await _compactWatchSoon();
    }
    return saved;
  }

  /// Saves edits and re-learns (used when status changes).
  Future<LibraryEntry> updateEntryAndLearn(LibraryEntry entry) async {
    final normalized = _normalizedEntry(entry);
    final saved = await _ref.read(libraryRepositoryProvider).save(normalized);
    if (normalized.watchSoonRank == null && entry.watchSoonRank != null) {
      await _compactWatchSoon();
    }
    await _learn(saved);
    return saved;
  }

  LibraryEntry _normalizedEntry(LibraryEntry entry) {
    if (entry.status != EntryStatus.want && entry.watchSoonRank != null) {
      return entry.copyWith(clearWatchSoonRank: true);
    }
    return entry;
  }

  /// Pins a watchlist title to the three-title "Watch soon" queue. Returns
  /// false when the queue is already full (the queue is never auto-filled).
  Future<bool> pinWatchSoon(LibraryEntry entry) async {
    if (entry.status != EntryStatus.want) return false;
    final library = _ref.read(libraryRepositoryProvider);
    final all = await library.all();
    final pinned = watchSoonEntries(all);
    if (pinned.any((item) => item.key == entry.key)) return true;
    if (pinned.length >= watchSoonLimit) return false;
    final usedRanks = pinned.map((item) => item.watchSoonRank!).toSet();
    var rank = 0;
    while (usedRanks.contains(rank)) {
      rank++;
    }
    final saved = await library.save(
      entry.copyWith(watchSoonRank: rank, updatedAt: DateTime.now()),
    );
    return saved.watchSoonRank != null;
  }

  /// Removes a title from "Watch soon" without deleting it from the watchlist.
  Future<void> unpinWatchSoon(LibraryEntry entry) async {
    await _ref
        .read(libraryRepositoryProvider)
        .save(
          entry.copyWith(clearWatchSoonRank: true, updatedAt: DateTime.now()),
        );
    await _compactWatchSoon();
  }

  /// Persists a new drag order for the watch-soon queue (index 0 = first).
  Future<void> reorderWatchSoon(List<LibraryEntry> ordered) async {
    final library = _ref.read(libraryRepositoryProvider);
    for (var index = 0; index < ordered.length; index++) {
      final entry = ordered[index];
      if (entry.watchSoonRank == index) continue;
      await library.save(
        entry.copyWith(watchSoonRank: index),
        preserveTimestamps: true,
      );
    }
  }

  /// Marks a watchlist/movie entry watched directly (one tap from Up Next).
  Future<LibraryEntry> markWatchedEntry(
    LibraryEntry entry, {
    List<int>? watchedSeasons,
    Map<int, List<int>>? watchedEpisodes,
  }) async {
    final hadQueueRank = entry.watchSoonRank != null;
    final saved = await updateEntryAndLearn(
      entry.copyWith(
        status: EntryStatus.watched,
        clearWatchSoonRank: true,
        watchedSeasons: watchedSeasons,
        watchedEpisodes: watchedEpisodes,
        clearWatchedEpisodes: watchedSeasons != null && watchedEpisodes == null,
        clearProgress: watchedSeasons != null && watchedEpisodes == null,
        updatedAt: DateTime.now(),
      ),
    );
    if (hadQueueRank) await _compactWatchSoon();
    return saved;
  }

  Future<void> _compactWatchSoon() async {
    final library = _ref.read(libraryRepositoryProvider);
    final all = await library.all();
    final ranked = all.where((entry) => entry.watchSoonRank != null).toList()
      ..sort((a, b) {
        final byRank = a.watchSoonRank!.compareTo(b.watchSoonRank!);
        if (byRank != 0) return byRank;
        return a.title.compareTo(b.title);
      });
    for (var index = 0; index < ranked.length; index++) {
      final entry = ranked[index];
      if (index < watchSoonLimit) {
        if (entry.watchSoonRank != index) {
          await library.save(
            entry.copyWith(watchSoonRank: index),
            preserveTimestamps: true,
          );
        }
      } else if (entry.watchSoonRank != null) {
        await library.save(
          entry.copyWith(clearWatchSoonRank: true),
          preserveTimestamps: true,
        );
      }
    }
  }

  Future<void> deleteEntry(LibraryEntry entry) async {
    final id = entry.id;
    if (id == null) {
      await _ref
          .read(libraryRepositoryProvider)
          .deleteByKey(entry.tmdbId, entry.mediaType);
    } else {
      await _ref.read(libraryRepositoryProvider).deleteById(id);
    }
  }

  /// Restores a previous answer (undo). `null` removes the entry entirely.
  Future<void> restore(
    LibraryEntry? previous, {
    required int tmdbId,
    required MediaType mediaType,
  }) async {
    final library = _ref.read(libraryRepositoryProvider);
    if (previous == null) {
      await library.deleteByKey(tmdbId, mediaType);
      return;
    }
    await library.save(previous);
  }
}
