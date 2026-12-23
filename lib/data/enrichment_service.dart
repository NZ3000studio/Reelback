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
