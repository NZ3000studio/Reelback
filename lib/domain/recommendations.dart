import 'models.dart';
import 'rating.dart';

/// How many "Because you loved…" rows a recommendations page shows.
const int maxRecommendationRows = 6;

/// Maximum number of fresh titles in one recommendation row.
const int recommendationsPerRow = 12;

/// A watched title starts a recommendation row when it was loved or rated
/// 4.0/5.0 (8/10) or higher.
const double favouriteRatingThreshold = 4.0;

/// One "Because you loved…" row anchored to a watched favourite.
class RecommendationRow {
  const RecommendationRow({required this.seed, required this.items});

  final LibraryEntry seed;
  final List<FeedCandidate> items;

  String get seedKey => seed.key;
  String get title => recommendationRowTitle(seed);
  String get subtitle => recommendationSeedReason(seed);
}

bool isRecommendationFavourite(LibraryEntry entry) {
  if (entry.status != EntryStatus.watched) return false;
  if (entry.title.trim().isEmpty) return false;
  if (entry.loved) return true;
  final rating = entry.rating;
  return rating != null && rating >= favouriteRatingThreshold;
}

/// Watched favourites ordered by strongest signal first: loved before merely
/// rated, higher ratings next, then rewatches and most recently touched.
List<LibraryEntry> recommendationSeeds(
  Iterable<LibraryEntry> entries, {
  int limit = maxRecommendationRows,
}) {
  if (limit <= 0) return const <LibraryEntry>[];
  final seen = <String>{};
  final seeds = <LibraryEntry>[];
  for (final entry in entries) {
    if (!isRecommendationFavourite(entry)) continue;
    if (!seen.add(entry.key)) continue;
    seeds.add(entry);
  }
  seeds.sort((a, b) {
    final byLoved = (b.loved ? 1 : 0).compareTo(a.loved ? 1 : 0);
    if (byLoved != 0) return byLoved;
    final byRating = (b.rating ?? 0).compareTo(a.rating ?? 0);
    if (byRating != 0) return byRating;
    final byRewatches = b.rewatchCount.compareTo(a.rewatchCount);
    if (byRewatches != 0) return byRewatches;
    final byUpdated = b.updatedAt.compareTo(a.updatedAt);
    if (byUpdated != 0) return byUpdated;
    final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    if (byTitle != 0) return byTitle;
    return a.key.compareTo(b.key);
  });
  return seeds.take(limit).toList(growable: false);
}

String recommendationRowTitle(LibraryEntry seed) {
  if (seed.loved) return 'Because you loved ${seed.title}';
  final score = ratingToScore(seed.rating);
  if (score != null) return 'Because you rated ${seed.title} $score/10';
  return 'Because you watched ${seed.title}';
}

String recommendationSeedReason(LibraryEntry seed) {
  final parts = <String>[
    if (seed.loved) 'Loved',
    if (seed.loved && seed.rating != null)
      'rated ${formatRatingScore(seed.rating)}',
    if (!seed.loved && seed.rating != null)
      'rated ${formatRatingScore(seed.rating)}',
    if (seed.rewatchCount > 0) 'rewatched ${seed.rewatchCount}×',
  ];
  if (parts.isNotEmpty) return parts.join(' · ');
  return 'From your watched favourites';
}

/// Groups TMDB recommendations under their favourite seed, skipping every
/// title already in the library and avoiding duplicates across rows so each
/// row adds something new. Rows with nothing fresh are omitted.
List<RecommendationRow> buildRecommendationRows({
  required List<LibraryEntry> entries,
  required Map<String, List<FeedCandidate>> recommendationsBySeed,
  int maxRows = maxRecommendationRows,
  int itemsPerRow = recommendationsPerRow,
}) {
  if (maxRows <= 0 || itemsPerRow <= 0) {
    return const <RecommendationRow>[];
  }
  final seeds = recommendationSeeds(entries, limit: maxRows);
  if (seeds.isEmpty) return const <RecommendationRow>[];

  final used = <String>{for (final entry in entries) entry.key};
  final rows = <RecommendationRow>[];
  for (final seed in seeds) {
    final candidates =
        recommendationsBySeed[seed.key] ?? const <FeedCandidate>[];
    final items = <FeedCandidate>[];
    for (final candidate in candidates) {
      if (items.length >= itemsPerRow) break;
      if (candidate.tmdbId <= 0 || candidate.title.trim().isEmpty) continue;
      if (!used.add(candidate.key)) continue;
      items.add(candidate);
    }
    if (items.isNotEmpty) {
      rows.add(RecommendationRow(seed: seed, items: items));
    }
  }
  return rows;
}
