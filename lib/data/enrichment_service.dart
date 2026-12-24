import 'dart:async';

import '../domain/models.dart';
import 'entry_builder.dart';
import 'library_repository.dart';
import 'tmdb/tmdb_client.dart';
import 'tmdb/tmdb_repository.dart';

/// Fills metadata snapshots (cast, runtime, seasons, providers, genres) for
/// entries that were created from list endpoints (onboarding, feed, import).
///
/// Runs in the background with one at a time so TMDB rate limits are respected
/// by the client's built-in retry/backoff.
class EnrichmentService {
  EnrichmentService({required this.tmdb, required this.library});

  final TmdbRepository tmdb;
  final LibraryRepository library;

  bool _running = false;
  Future<void>? _current;

  bool get isRunning => _running;

  /// Enriches every pending entry. Safe to call repeatedly.
  Future<void> enrichPending({required String region}) {
    if (_running) return _current ?? Future<void>.value();
    final future = _run(region);
    _current = future;
    return future;
  }

  Future<void> _run(String region) async {
    _running = true;
    try {
      final pending = await library.entriesNeedingEnrichment();
      for (final entry in pending) {
        try {
          final details = await tmdb.details(entry.mediaType, entry.tmdbId);
          final enriched = enrichEntryWithDetails(
            entry,
            details,
            region: region,
          );
          await library.save(enriched);
        } on TmdbException catch (error) {
          // Offline or unauthorized: stop for now, retry on a later trigger.
          if (error.isNetwork || error.isUnauthorized || error.isRateLimited) {
            break;
          }
        } catch (_) {
          // Skip a malformed entry and continue with the rest.
        }
      }
    } finally {
      _running = false;
    }
  }

  /// Background refresh for time-sensitive Up Next metadata: release dates
  /// for watchlisted titles and next-episode/season info for TV shows the user
  /// watches. Skips entries refreshed within [maxAge] unless [force] is set.
  /// Cached library data stays visible the whole time; failures are silent.
  Future<int> refreshUpNext({
    required String region,
    Duration maxAge = const Duration(hours: 12),
    bool force = false,
  }) async {
    if (_running) return 0;
    final future = _runUpNext(region, maxAge: maxAge, force: force);
    _current = future.then((_) {});
    return future;
  }

  Future<int> _runUpNext(
    String region, {
    required Duration maxAge,
    required bool force,
  }) async {
    _running = true;
    try {
      final now = DateTime.now();
      final all = await library.all();
      final targets = all
          .where((entry) {
            if (entry.status == EntryStatus.want) return true;
            if (entry.status != EntryStatus.watched) return false;
            if (entry.mediaType != MediaType.tv) return false;
            if (entry.hasExplicitSeasons || entry.nextEpisode != null) {
              return true;
            }
            final status = entry.showStatus?.toLowerCase();
            return status == 'returning series' ||
                status == 'in production' ||
                status == 'planned';
          })
          .toList(growable: false);

      var refreshed = 0;
      for (final entry in targets) {
        if (!force) {
          final last = entry.metadataRefreshedAt;
          if (last != null && now.difference(last) < maxAge) continue;
        }
        try {
          final details = await tmdb.details(
            entry.mediaType,
            entry.tmdbId,
            forceRefresh: true,
          );
          await library.save(
            enrichEntryWithDetails(
              entry,
              details,
              region: region,
              refreshedAt: now,
            ),
          );
          refreshed++;
        } on TmdbException catch (error) {
          if (error.isNetwork || error.isUnauthorized || error.isRateLimited) {
            break;
          }
        } catch (_) {
          // Skip a single malformed entry and keep refreshing the rest.
        }
      }
      return refreshed;
    } finally {
      _running = false;
    }
  }

  /// Force-refreshes metadata for every watched or watchlisted entry from
  /// TMDB (used by Settings -> Refresh metadata). Returns how many entries
  /// were refreshed before stopping; network/auth failures stop early.
  Future<int> refreshAll({
    required String region,
    void Function(int done, int total)? onProgress,
  }) async {
    final all = await library.all();
    final targets = all
        .where(
          (entry) =>
              entry.status == EntryStatus.watched ||
              entry.status == EntryStatus.want,
        )
        .toList(growable: false);
    var refreshed = 0;
    for (var index = 0; index < targets.length; index++) {
      final entry = targets[index];
      try {
        final details = await tmdb.details(
          entry.mediaType,
          entry.tmdbId,
          forceRefresh: true,
        );
        await library.save(
          enrichEntryWithDetails(entry, details, region: region),
        );
        refreshed++;
      } on TmdbException catch (error) {
        if (error.isNetwork || error.isUnauthorized || error.isRateLimited) {
          break;
        }
      } catch (_) {
        // Skip malformed entries and keep refreshing the rest.
      }
      onProgress?.call(index + 1, targets.length);
    }
    return refreshed;
  }

  /// Enriches a single entry immediately (used by tests and manual refresh).
  Future<LibraryEntry> enrichEntry(
    LibraryEntry entry, {
    required String region,
  }) async {
    final details = await tmdb.details(entry.mediaType, entry.tmdbId);
    final enriched = enrichEntryWithDetails(entry, details, region: region);
    return library.save(enriched);
  }
}
