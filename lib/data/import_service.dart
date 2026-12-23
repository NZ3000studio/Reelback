import '../domain/import_parsers.dart';
import '../domain/models.dart';
import 'entry_builder.dart';
import 'library_repository.dart';
import 'tmdb/tmdb_client.dart';
import 'tmdb/tmdb_models.dart';
import 'tmdb/tmdb_repository.dart';

/// How confidently a parsed row matched a TMDB title.
enum ImportMatchStatus {
  /// Exact title (and year) match or an IMDb id match — selected by default.
  matched,

  /// A candidate was found but needs the user's confirmation.
  needsReview,

  /// Nothing usable came back from TMDB.
  notFound,

  /// The matched title already has an entry in the library.
  alreadyInLibrary,
}

/// One parsed row together with its TMDB match state.
class ImportPreviewItem {
  const ImportPreviewItem({
    required this.row,
    required this.status,
    this.match,
    this.alternatives = const <TmdbTitle>[],
  });

  final ImportRow row;
  final ImportMatchStatus status;

  /// Best candidate (for matched, needsReview and alreadyInLibrary).
  final TmdbTitle? match;

  /// Other search results the user can pick instead.
  final List<TmdbTitle> alternatives;
}

class ImportPreview {
  const ImportPreview({
    required this.source,
    required this.items,
    required this.skippedRows,
  });

  final ImportSource source;
  final List<ImportPreviewItem> items;

  /// Rows skipped by the parser (unsupported types, empty titles…).
  final int skippedRows;

  List<ImportPreviewItem> get matched => items
      .where((item) => item.status == ImportMatchStatus.matched)
      .toList(growable: false);

  List<ImportPreviewItem> get needsReview => items
      .where((item) => item.status == ImportMatchStatus.needsReview)
      .toList(growable: false);

  List<ImportPreviewItem> get notFound => items
      .where((item) => item.status == ImportMatchStatus.notFound)
      .toList(growable: false);

  List<ImportPreviewItem> get alreadyInLibrary => items
      .where((item) => item.status == ImportMatchStatus.alreadyInLibrary)
      .toList(growable: false);

  int get totalTitles => items.length;
}

/// A title the user chose to import (auto-matched or manually confirmed).
class ImportSelection {
  const ImportSelection({required this.row, required this.title});

  final ImportRow row;
  final TmdbTitle title;
}

class ImportSummary {
  const ImportSummary({
    required this.added,
    required this.skippedExisting,
    required this.skippedDuplicates,
  });

  final int added;
  final int skippedExisting;
  final int skippedDuplicates;
}

/// Matches parsed export rows to TMDB and saves confirmed titles to the
/// library. Never creates duplicate entries for the same (mediaType, tmdbId).
class ImportService {
  ImportService({required this.tmdb, required this.library});

  final TmdbRepository tmdb;
  final LibraryRepository library;

  /// Matches every row in [file] against TMDB. Network errors bubble up as
  /// [TmdbException] so the screen can offer a retry.
  Future<ImportPreview> preview(
    ImportFile file, {
    void Function(int done, int total)? onProgress,
  }) async {
    final existing = await library.all();
    final existingKeys = <String>{for (final entry in existing) entry.key};
    final items = <ImportPreviewItem>[];
    final total = file.rows.length;
    for (var index = 0; index < total; index++) {
      final row = file.rows[index];
      final result = await _matchRow(row);
      final ImportPreviewItem item;
      if (result.match == null) {
        item = ImportPreviewItem(row: row, status: ImportMatchStatus.notFound);
      } else if (existingKeys.contains(result.match!.key)) {
        item = ImportPreviewItem(
          row: row,
          status: ImportMatchStatus.alreadyInLibrary,
          match: result.match,
          alternatives: result.alternatives,
        );
      } else if (result.exact) {
        item = ImportPreviewItem(
          row: row,
          status: ImportMatchStatus.matched,
          match: result.match,
          alternatives: result.alternatives,
        );
      } else {
        item = ImportPreviewItem(
          row: row,
          status: ImportMatchStatus.needsReview,
          match: result.match,
          alternatives: result.alternatives,
        );
      }
      items.add(item);
      onProgress?.call(index + 1, total);
    }
    return ImportPreview(
      source: file.source,
      items: items,
      skippedRows: file.skipped,
    );
  }

  Future<({TmdbTitle? match, bool exact, List<TmdbTitle> alternatives})>
  _matchRow(ImportRow row) async {
    final imdbId = row.imdbId;
    if (imdbId != null && imdbId.isNotEmpty) {
      List<TmdbTitle> found;
      try {
        found = await tmdb.findByImdb(imdbId);
      } on TmdbException catch (error) {
        if (error.isNetwork || error.isUnauthorized || error.isRateLimited) {
          rethrow;
        }
        found = const <TmdbTitle>[];
      }
      if (found.isNotEmpty) {
        final preferred = found
            .where((title) => title.mediaType == row.mediaType)
            .toList();
        final pool = preferred.isNotEmpty ? preferred : found;
        pool.sort((a, b) => b.voteCount.compareTo(a.voteCount));
        final best = pool.first;
        final alternatives = found
            .where((title) => title.key != best.key)
            .take(5)
            .toList();
        return (match: best, exact: true, alternatives: alternatives);
      }
    }

    var page = await tmdb.search(row.title, type: row.mediaType);
    if (page.results.isEmpty) {
      page = await tmdb.search(row.title);
    }
    final results = page.results
        .where((title) => title.id > 0 && title.title.trim().isNotEmpty)
        .toList();
    if (results.isEmpty) {
      return (match: null, exact: false, alternatives: const <TmdbTitle>[]);
    }

    final wanted = normalizeTitle(row.title);
    bool sameTitle(TmdbTitle title) {
      if (normalizeTitle(title.title) == wanted) return true;
      final original = title.originalTitle;
      return original != null && normalizeTitle(original) == wanted;
    }

    final exactCandidates =
        results.where((title) {
          if (!sameTitle(title)) return false;
          if (row.year == null) return true;
          return yearDistance(title.releaseYear, row.year) <= 1;
        }).toList()..sort((a, b) {
          final byYear = yearDistance(
            a.releaseYear,
            row.year,
          ).compareTo(yearDistance(b.releaseYear, row.year));
          if (byYear != 0) return byYear;
          return b.voteCount.compareTo(a.voteCount);
        });

    if (exactCandidates.isNotEmpty) {
      final best = exactCandidates.first;
      final alternatives = <TmdbTitle>[
        ...exactCandidates.skip(1),
        ...results.where(
          (title) =>
              title.key != best.key &&
              !exactCandidates.any((c) => c.key == title.key),
        ),
      ].take(6).toList();
      return (match: best, exact: true, alternatives: alternatives);
    }

    // No exact title+year: surface the top search hit for confirmation.
    final alternatives = results.take(6).toList();
    return (match: results.first, exact: false, alternatives: alternatives);
  }

  /// Finds alternatives for a row that needs manual confirmation (used by
  /// the "Choose another match" sheet to search TMDB freely).
  Future<List<TmdbTitle>> searchAlternatives(
    String query, {
    MediaType? type,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const <TmdbTitle>[];
    final page = await tmdb.search(trimmed, type: type);
    return page.results.take(10).toList();
  }

  /// Saves [selections] as watched entries. Existing titles (and duplicates
  /// inside the selection) are skipped, never overwritten.
  Future<ImportSummary> importSelections(
    List<ImportSelection> selections, {
    String region = 'US',
  }) async {
    if (selections.isEmpty) {
      return const ImportSummary(
        added: 0,
        skippedExisting: 0,
        skippedDuplicates: 0,
      );
    }
    final existing = await library.all();
    final existingKeys = <String>{for (final entry in existing) entry.key};
    Map<int, String> genreMap;
    try {
      genreMap = await tmdb.genreMap();
    } on TmdbException {
      genreMap = const <int, String>{};
    }

    final now = DateTime.now();
    final entries = <LibraryEntry>[];
    final seen = <String>{};
    var skippedExisting = 0;
    var skippedDuplicates = 0;

    for (final selection in selections) {
      final title = selection.title;
      final key = title.key;
      if (existingKeys.contains(key)) {
        skippedExisting++;
        continue;
      }
      if (!seen.add(key)) {
        skippedDuplicates++;
        continue;
      }
      final row = selection.row;
      final candidate = FeedCandidate(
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
        source: 'import:${row.source.key}',
      );
      entries.add(
        buildEntryFromCandidate(
          candidate,
          status: EntryStatus.watched,
          source: 'import:${row.source.key}',
          genreMap: genreMap,
          region: region,
          watchYear: row.watchYear,
          rating: row.rating,
          watchedSeasons: title.mediaType == MediaType.tv
              ? row.watchedSeasons
              : null,
          now: now,
        ),
      );
    }

    if (entries.isNotEmpty) {
      await library.saveAll(entries);
    }
    return ImportSummary(
      added: entries.length,
      skippedExisting: skippedExisting,
      skippedDuplicates: skippedDuplicates,
    );
  }
}
