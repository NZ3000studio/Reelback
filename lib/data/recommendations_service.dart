import '../domain/models.dart';
import '../domain/recommendations.dart';
import 'tmdb/tmdb_models.dart';
import 'tmdb/tmdb_repository.dart';

/// Builds the "Because you loved…" rows from TMDB recommendations of the
/// user's watched favourites, using the cached [TmdbRepository] so offline
/// revisits keep working with previously fetched metadata.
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
          for (final rec in details.recommendations) {
            if (rec.id <= 0 || rec.adult || rec.title.trim().isEmpty) continue;
            if (!seen.add(rec.key)) continue;
            candidates.add(_fromTmdb(rec, seed.title));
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
