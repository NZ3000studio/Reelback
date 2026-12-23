import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/domain/taste.dart';

LibraryEntry _entry({
  int tmdbId = 1,
  MediaType type = MediaType.movie,
  EntryStatus status = EntryStatus.watched,
  String title = 'Title',
  List<String> genres = const <String>[],
  List<String> cast = const <String>[],
  String? director,
  int? releaseYear,
  int? runtime,
  double? rating,
  bool loved = false,
  int rewatchCount = 0,
  List<SeasonInfo> seasons = const <SeasonInfo>[],
  List<int>? watchedSeasons,
  String? originalLanguage,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: type,
    status: status,
    title: title,
    genres: genres,
    cast: cast,
    director: director,
    releaseYear: releaseYear,
    runtime: runtime,
    rating: rating,
    loved: loved,
    rewatchCount: rewatchCount,
    seasons: seasons,
    watchedSeasons: watchedSeasons,
    originalLanguage: originalLanguage,
    addedAt: at,
    updatedAt: at,
  );
}

void main() {
  test('empty audience and only-watched filtering', () {
    expect(TasteDna.fromEntries(const <LibraryEntry>[]).isEmpty, isTrue);
    final dna = TasteDna.fromEntries(<LibraryEntry>[
      _entry(
        tmdbId: 1,
        status: EntryStatus.want,
        genres: const <String>['Action'],
        runtime: 120,
      ),
      _entry(
        tmdbId: 2,
        status: EntryStatus.notSeen,
        genres: const <String>['Drama'],
        runtime: 100,
      ),
    ]);
    expect(dna.isEmpty, isTrue);
    expect(dna.watchedCount, 0);
    expect(dna.totalHours, 0);
  });

  test('hours count movies, TV seasons, fallbacks and rewatches', () {
    final dna = TasteDna.fromEntries(<LibraryEntry>[
      _entry(
        tmdbId: 1,
        title: 'Movie',
        runtime: 120,
        rewatchCount: 1,
        releaseYear: 1999,
        genres: const <String>['Action', 'Sci-Fi'],
        cast: const <String>['Keanu Reeves', 'Carrie-Anne Moss'],
        director: 'Lana Wachowski',
        originalLanguage: 'en',
        rating: 5,
        loved: true,
      ),
      _entry(
        tmdbId: 2,
        type: MediaType.tv,
        title: 'Show',
        runtime: 30,
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, name: 'S1', episodeCount: 10),
          SeasonInfo(number: 2, name: 'S2', episodeCount: 10),
        ],
        watchedSeasons: const <int>[1],
        genres: const <String>['Comedy'],
        cast: const <String>['Keanu Reeves'],
        director: 'Creator',
        releaseYear: 2005,
        originalLanguage: 'en',
        rating: 3.5,
      ),
      _entry(
        tmdbId: 3,
        type: MediaType.tv,
        title: 'Unknown runtime show',
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, name: 'S1', episodeCount: 2),
        ],
        watchedSeasons: null,
        genres: const <String>['Drama'],
        releaseYear: 2015,
        originalLanguage: 'ja',
      ),
    ]);

    expect(dna.watchedCount, 3);
    expect(dna.movieCount, 1);
    expect(dna.tvCount, 2);
    expect(dna.episodeCount, 12); // 10 from Show + 2 from whole-show
    expect(dna.movieHours, closeTo(4.0, 0.001)); // 120m × 2 / 60
    expect(
      dna.tvHours,
      closeTo(5.0 + 1.4, 0.001),
    ); // 30m × 10 / 60 + 42m × 2 / 60
    expect(dna.totalHours, closeTo(10.4, 0.001));
    expect(dna.lovedCount, 1);
    expect(dna.rewatchCount, 1);
    expect(dna.ratedCount, 2);
    expect(dna.averageRating, closeTo(4.25, 0.001));

    expect(dna.topGenre, 'Action');
    expect(dna.topGenres.map((s) => s.label), <String>[
      'Action',
      'Comedy',
      'Drama',
      'Sci-Fi',
    ]);
    // Tie between Action and Comedy sorted alphabetically; counts right.
    expect(dna.topGenres.first.count, 1);
    expect(dna.topGenres.first.percent, 25);

    expect(dna.topActor, 'Keanu Reeves');
    expect(dna.topActors.first.count, 2);
    expect(dna.topActors.first.percent, 67);
    expect(dna.topDirectors.map((s) => s.label), <String>[
      'Creator',
      'Lana Wachowski',
    ]);
    expect(dna.decades.map((s) => s.label), <String>[
      '1990s',
      '2000s',
      '2010s',
    ]);
    expect(dna.decades.map((s) => s.count), <int>[1, 1, 1]);
    expect(dna.topLanguages.map((s) => s.label), <String>[
      'English',
      'Japanese',
    ]);
  });

  test('topDecade picks the most-watched decade and labels are readable', () {
    final dna = TasteDna.fromEntries(<LibraryEntry>[
      _entry(tmdbId: 1, releaseYear: 1985),
      _entry(tmdbId: 2, releaseYear: 1989),
      _entry(tmdbId: 3, releaseYear: 1995),
      _entry(tmdbId: 4, releaseYear: 2001, rating: 4),
    ]);
    expect(dna.topDecade, '1980s');
    expect(dna.topGenres, isEmpty);
    expect(dna.topActors, isEmpty);
    expect(dna.topDirector, isNull);
    expect(dna.topLanguages, isEmpty);
  });

  test('shares are fractions of occurrences in each breakdown', () {
    final dna = TasteDna.fromEntries(<LibraryEntry>[
      _entry(tmdbId: 1, genres: const <String>['Action']),
      _entry(tmdbId: 2, genres: const <String>['Comedy']),
      _entry(tmdbId: 3, genres: const <String>['Comedy']),
    ]);
    final comedy = dna.topGenres.firstWhere((s) => s.label == 'Comedy');
    expect(comedy.count, 2);
    expect(comedy.share, closeTo(2 / 3, 0.0001));
    expect(comedy.percent, 67);
  });
}
