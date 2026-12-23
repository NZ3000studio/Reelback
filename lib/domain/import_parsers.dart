import 'package:csv/csv.dart';

import 'models.dart';

/// Supported watch-history exports.
enum ImportSource { imdb, letterboxd, netflix }

extension ImportSourceX on ImportSource {
  String get key => name;

  String get label => switch (this) {
    ImportSource.imdb => 'IMDb',
    ImportSource.letterboxd => 'Letterboxd',
    ImportSource.netflix => 'Netflix',
  };

  String get formatHint => switch (this) {
    ImportSource.imdb => 'ratings.csv or watchlist.csv',
    ImportSource.letterboxd => 'watched.csv, ratings.csv or diary.csv',
    ImportSource.netflix => 'ViewingActivity.csv',
  };

  String get description => switch (this) {
    ImportSource.imdb =>
      'IMDb → Your ratings (ratings.csv) or Your watchlist export.',
    ImportSource.letterboxd =>
      'Letterboxd → Settings → Import & Export → Export your data.',
    ImportSource.netflix =>
      'Netflix → Account → Download your personal information → Viewing Activity.',
  };
}

/// One parsed row from an export, normalised across sources.
class ImportRow {
  const ImportRow({
    required this.source,
    required this.title,
    required this.rawTitle,
    this.year,
    this.imdbId,
    this.mediaType = MediaType.movie,
    this.watchYear,
    this.rating,
    this.watchedSeasons,
  });

  final ImportSource source;

  /// Cleaned title to search TMDB for.
  final String title;

  /// The title exactly as it appeared in the file (Netflix includes episode
  /// info here).
  final String rawTitle;

  /// Original release year from the file, when present.
  final int? year;
  final String? imdbId;
  final MediaType mediaType;
  final int? watchYear;

  /// Personal rating on Reelback's 0.5–5 star scale, when the export has one.
  final double? rating;

  /// Explicit seasons watched (Netflix TV aggregation); null = whole show.
  final List<int>? watchedSeasons;

  /// Stable identity used for deduplication inside one import.
  String get dedupeKey {
    final id = imdbId;
    if (id != null && id.isNotEmpty) return 'imdb:$id';
    if (mediaType == MediaType.tv) {
      return 'tv:${normalizeTitle(title)}';
    }
    final y = year;
    return 'movie:${normalizeTitle(title)}${y == null ? '' : ':$y'}';
  }
}

/// Result of parsing an export file.
class ImportFile {
  const ImportFile({
    required this.source,
    required this.rows,
    this.skipped = 0,
    this.warnings = const <String>[],
  });

  final ImportSource source;
  final List<ImportRow> rows;

  /// Rows that could not be used (unsupported title types, empty titles…).
  final int skipped;
  final List<String> warnings;

  int get totalRows => rows.length + skipped;
  bool get isEmpty => rows.isEmpty;
}

/// Parses a CSV export into normalised [ImportRow]s.
///
/// The source is detected from the header when not provided. Throws a
/// [FormatException] with a user-friendly message for unreadable files.
ImportFile parseImportCsv(String content, {ImportSource? sourceHint}) {
  var clean = content;
  if (clean.startsWith('\uFEFF')) clean = clean.substring(1);
  clean = clean.trim();
  if (clean.isEmpty) {
    throw const FormatException('That file is empty.');
  }

  List<List<dynamic>> table;
  try {
    table = Csv(skipEmptyLinesGreedy: true, autoDetect: true).decode(clean);
  } catch (_) {
    throw const FormatException('That file could not be read as CSV.');
  }
  if (table.isEmpty) {
    throw const FormatException('That file is empty.');
  }

  final header = table.first
      .map((cell) => cell.toString().trim().toLowerCase())
      .toList(growable: false);
  final source = sourceHint ?? _detectSource(header);
  if (source == null) {
    throw const FormatException(
      'Couldn’t tell which export this is. Use an IMDb, Letterboxd or Netflix CSV file.',
    );
  }

  final dataRows = table
      .skip(1)
      .where((row) {
        return row.any((cell) => cell.toString().trim().isNotEmpty);
      })
      .toList(growable: false);

  return switch (source) {
    ImportSource.imdb => _parseImdb(header, dataRows),
    ImportSource.letterboxd => _parseLetterboxd(header, dataRows),
    ImportSource.netflix => _parseNetflix(header, dataRows),
  };
}

ImportSource? _detectSource(List<String> header) {
  bool has(String name) => header.contains(name);
  if (has('letterboxd uri') || (has('name') && has('year') && has('date'))) {
    return ImportSource.letterboxd;
  }
  if (has('const') && has('title')) return ImportSource.imdb;
  if (has('title') && (has('date') || has('start time'))) {
    return ImportSource.netflix;
  }
  return null;
}

int _columnIndex(List<String> header, List<String> candidates) {
  for (final candidate in candidates) {
    final index = header.indexOf(candidate);
    if (index >= 0) return index;
  }
  return -1;
}

String _cell(List<dynamic> row, int index) {
  if (index < 0 || index >= row.length) return '';
  return row[index].toString().trim();
}

int? _parseYear(String raw) {
  final match = RegExp(r'\d{4}').firstMatch(raw);
  if (match == null) return null;
  final year = int.tryParse(match.group(0)!);
  if (year == null || year < 1870 || year > 2100) return null;
  return year;
}

ImportFile _parseImdb(List<String> header, List<List<dynamic>> rows) {
  final idIndex = _columnIndex(header, const <String>['const']);
  final titleIndex = _columnIndex(header, const <String>[
    'title',
    'original title',
  ]);
  final originalIndex = _columnIndex(header, const <String>['original title']);
  final typeIndex = _columnIndex(header, const <String>['title type']);
  final yearIndex = _columnIndex(header, const <String>['year']);
  final ratedIndex = _columnIndex(header, const <String>['date rated']);
  final ratingIndex = _columnIndex(header, const <String>['your rating']);

  final parsed = <ImportRow>[];
  final seen = <String>{};

  for (final row in rows) {
    final rawTitle = _cell(row, titleIndex);
    final originalTitle = _cell(row, originalIndex);
    final title = rawTitle.isNotEmpty ? rawTitle : originalTitle;
    if (title.isEmpty) {
      continue;
    }
    final rawType = _cell(row, typeIndex).toLowerCase();
    final type = _imdbMediaType(rawType);
    if (type == _ImdbType.unsupported) {
      continue;
    }
    final idRaw = _cell(row, idIndex).toLowerCase();
    final imdbId = RegExp(r'^tt\d+$').hasMatch(idRaw) ? idRaw : null;
    final year = _parseYear(_cell(row, yearIndex));

    double? rating;
    final rawRating = _cell(row, ratingIndex);
    final numeric = double.tryParse(rawRating);
    if (numeric != null && numeric >= 1 && numeric <= 10) {
      rating = (numeric / 2).clamp(0.5, 5.0);
    }

    final ratedYear = _parseYear(_cell(row, ratedIndex));
    final importRow = ImportRow(
      source: ImportSource.imdb,
      title: title,
      rawTitle: title,
      year: year,
      imdbId: imdbId,
      mediaType: type == _ImdbType.tv ? MediaType.tv : MediaType.movie,
      watchYear: ratedYear,
      rating: rating,
    );
    if (seen.add(importRow.dedupeKey)) parsed.add(importRow);
  }

  return ImportFile(
    source: ImportSource.imdb,
    rows: parsed,
    skipped: rows.length - parsed.length,
  );
}

enum _ImdbType { movie, tv, unsupported }

_ImdbType _imdbMediaType(String raw) {
  if (raw.isEmpty) return _ImdbType.movie;
  if (raw == 'tvepisode' ||
      raw == 'videogame' ||
      raw == 'podcastseries' ||
      raw == 'podcastepisode' ||
      raw == 'musicvideo' ||
      raw == 'audiobook') {
    return _ImdbType.unsupported;
  }
  if (raw.startsWith('tv')) return _ImdbType.tv;
  return _ImdbType.movie;
}

ImportFile _parseLetterboxd(List<String> header, List<List<dynamic>> rows) {
  final dateIndex = _columnIndex(header, const <String>[
    'watched date',
    'date',
  ]);
  final nameIndex = _columnIndex(header, const <String>['name']);
  final yearIndex = _columnIndex(header, const <String>['year']);
  final ratingIndex = _columnIndex(header, const <String>['rating']);

  final parsed = <ImportRow>[];
  final seen = <String>{};

  for (final row in rows) {
    final name = _cell(row, nameIndex);
    if (name.isEmpty) {
      continue;
    }
    final year = _parseYear(_cell(row, yearIndex));
    final watchYear = _parseYear(_cell(row, dateIndex));
    double? rating;
    final rawRating = _cell(row, ratingIndex);
    final numeric = double.tryParse(rawRating);
    if (numeric != null && numeric >= 0.5 && numeric <= 5) {
      rating = numeric;
    }
    final importRow = ImportRow(
      source: ImportSource.letterboxd,
      title: name,
      rawTitle: name,
      year: year,
      mediaType: MediaType.movie,
      watchYear: watchYear,
      rating: rating,
    );
    if (seen.add(importRow.dedupeKey)) {
      parsed.add(importRow);
    }
  }

  return ImportFile(
    source: ImportSource.letterboxd,
    rows: parsed,
    skipped: rows.length - parsed.length,
  );
}

ImportFile _parseNetflix(List<String> header, List<List<dynamic>> rows) {
  final titleIndex = _columnIndex(header, const <String>['title']);
  final dateIndex = _columnIndex(header, const <String>['date', 'start time']);
  final typeIndex = _columnIndex(header, const <String>[
    'supplemental video type',
  ]);

  final movies = <String, ImportRow>{};
  final movieOrder = <String>[];
  final shows = <String, _NetflixShow>{};
  final showOrder = <String>[];
  var skipped = 0;

  final episodePattern = RegExp(
    r'^(.*?):\s*Season\s+(\d+)\s*:\s*Episode\s+\d+',
    caseSensitive: false,
  );
  final seasonPattern = RegExp(
    r'^(.*?):\s*Season\s+(\d+)\s*$',
    caseSensitive: false,
  );

  for (final row in rows) {
    final rawTitle = _cell(row, titleIndex);
    if (rawTitle.isEmpty) {
      skipped++;
      continue;
    }
    final supplementalType = _cell(row, typeIndex).toLowerCase();
    if (supplementalType == 'trailer' ||
        supplementalType == 'promo' ||
        supplementalType == 'recap') {
      skipped++;
      continue;
    }
    final watchYear = _parseNetflixDateYear(_cell(row, dateIndex));

    final episodeMatch = episodePattern.firstMatch(rawTitle);
    final seasonOnlyMatch = episodeMatch == null
        ? seasonPattern.firstMatch(rawTitle)
        : null;
    final match = episodeMatch ?? seasonOnlyMatch;
    if (match != null) {
      final showTitle = match.group(1)!.trim();
      final season = int.tryParse(match.group(2)!);
      if (showTitle.isEmpty || season == null) {
        skipped++;
        continue;
      }
      final key = normalizeTitle(showTitle);
      if (key.isEmpty) {
        skipped++;
        continue;
      }
      final show = shows.putIfAbsent(key, () {
        showOrder.add(key);
        return _NetflixShow(title: showTitle);
      });
      show.seasons.add(season);
      if (watchYear != null &&
          (show.lastWatchedYear == null || watchYear > show.lastWatchedYear!)) {
        show.lastWatchedYear = watchYear;
      }
      continue;
    }

    // A plain title is a movie (or a show without episode breakdown).
    final key = normalizeTitle(rawTitle);
    if (key.isEmpty) {
      skipped++;
      continue;
    }
    final existing = movies[key];
    if (existing == null) {
      movieOrder.add(key);
      movies[key] = ImportRow(
        source: ImportSource.netflix,
        title: rawTitle,
        rawTitle: rawTitle,
        mediaType: MediaType.movie,
        watchYear: watchYear,
      );
    } else if (watchYear != null &&
        (existing.watchYear == null || watchYear > existing.watchYear!)) {
      movies[key] = ImportRow(
        source: ImportSource.netflix,
        title: existing.title,
        rawTitle: existing.rawTitle,
        mediaType: MediaType.movie,
        watchYear: watchYear,
      );
    }
  }

  final rowsOut = <ImportRow>[];
  for (final key in movieOrder) {
    rowsOut.add(movies[key]!);
  }
  for (final key in showOrder) {
    final show = shows[key]!;
    final seasons = show.seasons.toList()..sort();
    rowsOut.add(
      ImportRow(
        source: ImportSource.netflix,
        title: show.title,
        rawTitle: show.title,
        mediaType: MediaType.tv,
        watchYear: show.lastWatchedYear,
        watchedSeasons: seasons,
      ),
    );
  }

  return ImportFile(
    source: ImportSource.netflix,
    rows: rowsOut,
    skipped: skipped,
  );
}

class _NetflixShow {
  _NetflixShow({required this.title});

  final String title;
  final Set<int> seasons = <int>{};
  int? lastWatchedYear;
}

int? _parseNetflixDateYear(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return null;
  final iso = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})').firstMatch(value);
  if (iso != null) {
    return int.tryParse(iso.group(1)!);
  }
  final us = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{2,4})').firstMatch(value);
  if (us != null) {
    var year = int.tryParse(us.group(3)!);
    if (year == null) return null;
    if (us.group(3)!.length == 2) {
      year += year <= 68 ? 2000 : 1900;
    }
    return year;
  }
  return _parseYear(value);
}
