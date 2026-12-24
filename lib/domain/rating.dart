/// Reelback stores personal ratings as half-star units (0.5–5.0) so existing
/// databases, backups and CSV imports stay compatible. The UI presents and
/// edits them as a simple whole-number 1–10 score.
int? ratingToScore(double? rating) {
  if (rating == null) return null;
  return (rating * 2).round().clamp(1, 10);
}

double scoreToRating(int score) => score.clamp(1, 10) / 2;

String formatRatingScore(double? rating) {
  final score = ratingToScore(rating);
  return score == null ? 'Not rated' : '$score/10';
}
