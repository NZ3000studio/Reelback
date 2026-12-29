import '../domain/models.dart';
import '../domain/recommendations.dart';
import 'tmdb/tmdb_models.dart';
import 'tmdb/tmdb_repository.dart';

/// Top up short rows from TMDB's similar endpoint and genre discover so a
/// watched title with few (or already-seen) recommendations still yields picks.
const int _fallbackThreshold = 4;

/// Builds recommendation rows from TMDB recommendations of watched titles,
/// preferring loved and highly rated favourites and falling back to any
/// watched title. Uses the cached [TmdbRepository] so offline revisits keep
/// working with previously fetched metadata.
class RecommendationsService {
  RecommendationsService({required this.tmdb});

  final TmdbRepository tmdb;

  Future<List<RecommendationRow>> buildRows({
    required List<LibraryEntry> entries,
    int maxRows = maxRecommendationRows,
    int itemsPerRow = recommendationsPerRow,
    bool forceRefresh = false,
  }) async {
    final seeds = recommendationSeeds(entries, limit: maxRows);
    if (seeds.isEmpty) return const <RecommendationRow>[];

    final libraryKeys = <String>{for (final entry in entries) entry.key};
    final bySeed = <String, List<FeedCandidate>>{};
    var succeeded = 0;
    var failed = 0;
    Object? firstError;

    await Future.wait(
      seeds.map((seed) async {
        try {
          final details = await tmdb.details(
            seed.mediaType,
            seed.tmdbId,
            forceRefresh: forceRefresh,
          );
          succeeded++;
          final seen = <String>{};
          final candidates = <FeedCandidate>[];
          void addTitles(Iterable<TmdbTitle> titles) {
            for (final title in titles) {
              if (candidates.length >= itemsPerRow) break;
              if (title.id <= 0 || title.adult || title.title.trim().isEmpty) {
                continue;
              }
              if (!seen.add(title.key)) continue;
              if (libraryKeys.contains(title.key)) continue;
              candidates.add(_fromTmdb(title, seed.title));
            }
          }

          addTitles(details.recommendations);

          if (candidates.length < _fallbackThreshold) {
            try {
              final similar = await tmdb.similar(
                seed.mediaType,
                seed.tmdbId,
                forceRefresh: forceRefresh,
              );
              addTitles(similar.results);
            } catch (_) {
              // A failing fallback should not hide the recommendations we have.
            }
          }

          if (candidates.length < _fallbackThreshold) {
            final genreIds = <int>{
              for (final genre in details.genres)
                if (genre.id > 0) genre.id,
              for (final id in details.summary.genreIds)
                if (id > 0) id,
            }.toList();
            for (final genreId in genreIds.take(2)) {
              if (candidates.length >= _fallbackThreshold) break;
              for (var page = 1; page <= 2; page++) {
                if (candidates.length >= _fallbackThreshold) break;
                try {
                  final discovered = await tmdb.discover(
                    seed.mediaType,
                    query: <String, dynamic>{'with_genres': '$genreId'},
                    page: page,
                    forceRefresh: forceRefresh,
                  );
                  addTitles(discovered.results);
                } catch (_) {
                  break;
                }
              }
            }
          }

          bySeed[seed.key] = candidates;
        } catch (error) {
          failed++;
          firstError ??= error;
        }
      }),
    );

    final error = firstError;
    if (succeeded == 0 && failed > 0 && error != null) {
      throw error;
    }
    return buildRecommendationRows(
      entries: entries,
      recommendationsBySeed: bySeed,
      maxRows: maxRows,
      itemsPerRow: itemsPerRow,
    );
  }

  FeedCandidate _fromTmdb(TmdbTitle title, String seedTitle) {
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
      source: 'recommendations',
      reasonTitle: seedTitle,
    );
  }
}
