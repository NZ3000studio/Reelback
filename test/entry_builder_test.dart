import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/entry_builder.dart';
import 'package:reelback/data/tmdb/tmdb_models.dart';
import 'package:reelback/domain/models.dart';

TmdbDetails movieDetails() => TmdbDetails(
  summary: const TmdbTitle(
    id: 603,
    mediaType: MediaType.movie,
    title: 'The Matrix',
    originalTitle: 'The Matrix',
    releaseDate: '1999-03-30',
    overview: 'A hacker learns the truth.',
    posterPath: '/poster.jpg',
    backdropPath: '/backdrop.jpg',
    originalLanguage: 'en',
    genreIds: [28, 878],
    voteAverage: 8.2,
    voteCount: 25000,
    popularity: 90,
  ),
  genres: const [
    TmdbGenre(id: 28, name: 'Action'),
    TmdbGenre(id: 878, name: 'Science Fiction'),
  ],
  runtime: 136,
  directors: const ['Lana Wachowski', 'Lilly Wachowski'],
  cast: const [
    TmdbCastMember(id: 1, name: 'Keanu Reeves', character: 'Neo', order: 0),
    TmdbCastMember(id: 2, name: 'Laurence Fishburne', order: 1),
    TmdbCastMember(id: 3, name: 'Carrie-Anne Moss', order: 2),
  ],
  collectionId: 2344,
  collectionName: 'The Matrix Collection',
  imdbId: 'tt0133093',
  providersByCountry: const {
    'US': TmdbProviderGroup(
      link: 'https://www.themoviedb.org/movie/603/watch?locale=US',
      flatrate: [TmdbWatchProvider(id: 1899, name: 'HBO Max')],
      rent: [TmdbWatchProvider(id: 8, name: 'Netflix')],
    ),
  },
);

TmdbDetails tvDetails() => TmdbDetails(
  summary: const TmdbTitle(
    id: 1396,
    mediaType: MediaType.tv,
    title: 'Breaking Bad',
    releaseDate: '2008-01-20',
    originalLanguage: 'en',
  ),
  genres: const [TmdbGenre(id: 18, name: 'Drama')],
  runtime: 47,
  numberOfSeasons: 5,
  numberOfEpisodes: 62,
  seasons: const [
    TmdbSeason(seasonNumber: 0, name: 'Specials', episodeCount: 11),
    TmdbSeason(
      seasonNumber: 1,
      name: 'Season 1',
      episodeCount: 7,
      airDate: '2008-01-20',
    ),
    TmdbSeason(seasonNumber: 2, name: 'Season 2', episodeCount: 13),
  ],
  directors: const ['Vince Gilligan'],
);

void main() {
  group('buildEntryFromDetails', () {
    test('movie snapshot keeps genres, cast, collections and providers', () {
      final now = DateTime(2026, 1, 2);
      final entry = buildEntryFromDetails(
        movieDetails(),
        status: EntryStatus.watched,
        region: 'US',
        rating: 4.5,
        loved: true,
        watchYear: 2001,
        watchAge: 14,
        now: now,
      );
      expect(entry.tmdbId, 603);
      expect(entry.mediaType, MediaType.movie);
      expect(entry.status, EntryStatus.watched);
      expect(entry.title, 'The Matrix');
      expect(entry.releaseYear, 1999);
      expect(entry.genres, ['Action', 'Science Fiction']);
      expect(entry.genreIds, [28, 878]);
      expect(entry.runtime, 136);
      expect(entry.director, 'Lana Wachowski');
      expect(entry.cast, [
        'Keanu Reeves',
        'Laurence Fishburne',
        'Carrie-Anne Moss',
      ]);
      expect(entry.collectionId, 2344);
      expect(entry.collectionName, 'The Matrix Collection');
      expect(entry.providers.map((p) => p.id), [1899, 8]);
      expect(entry.enriched, isTrue);
      expect(entry.rating, 4.5);
      expect(entry.loved, isTrue);
      expect(entry.watchYear, 2001);
      expect(entry.watchAge, 14);
      expect(entry.addedAt, now);
      expect(entry.seasons, isEmpty);
      expect(entry.watchedSeasons, isNull);
    });

    test('watchlist entries do not store watch dates or watched seasons', () {
      final entry = buildEntryFromDetails(
        tvDetails(),
        status: EntryStatus.want,
        region: 'US',
        watchYear: 2012,
        watchAge: 25,
        watchedSeasons: const [1],
      );
      expect(entry.watchYear, isNull);
      expect(entry.watchAge, isNull);
      expect(entry.watchedSeasons, isNull);
    });

    test('TV snapshot stores explicit episode-level progress', () {
      final entry = buildEntryFromDetails(
        tvDetails(),
        status: EntryStatus.watched,
        region: 'US',
        watchedSeasons: const [1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 2],
        },
      );
      expect(entry.watchedSeasons, const [1]);
      expect(entry.watchedEpisodes, const <int, List<int>>{
        2: <int>[1, 2],
      });
      expect(entry.watchedEpisodeCount, 9);
    });

    test('TV snapshot uses regular seasons and keeps whole-show default', () {
      final entry = buildEntryFromDetails(
        tvDetails(),
        status: EntryStatus.watched,
        region: 'US',
      );
      expect(entry.seasons.map((s) => s.number), [0, 1, 2]);
      expect(entry.regularSeasons.map((s) => s.number), [1, 2]);
      expect(entry.runtime, 47);
      expect(entry.watchedSeasons, isNull);
      expect(entry.isWholeShowWatched, isTrue);
      expect(entry.hasUnwatchedSeasons, isFalse);
      expect(entry.providers, isEmpty);
    });

    test('TV with explicit seasons tracks partial watching', () {
      final entry = buildEntryFromDetails(
        tvDetails(),
        status: EntryStatus.watched,
        region: 'US',
        watchedSeasons: const [1],
      );
      expect(entry.hasExplicitSeasons, isTrue);
      expect(entry.isWholeShowWatched, isFalse);
      expect(entry.hasWatchedSeason(1), isTrue);
      expect(entry.hasWatchedSeason(2), isFalse);
      expect(entry.hasUnwatchedSeasons, isTrue);
    });

    test('synthetic seasons when TMDB has none but a count', () {
      final details = TmdbDetails(
        summary: const TmdbTitle(id: 5, mediaType: MediaType.tv, title: 'Show'),
        numberOfSeasons: 3,
      );
      final entry = buildEntryFromDetails(details, status: EntryStatus.watched);
      expect(entry.seasons.map((s) => s.number), [1, 2, 3]);
      expect(entry.seasons.first.name, 'Season 1');
    });
  });

  group('enrichEntryWithDetails', () {
    test('adds metadata but preserves all user data', () {
      final original = LibraryEntry(
        id: 9,
        tmdbId: 603,
        mediaType: MediaType.movie,
        status: EntryStatus.watched,
        title: 'The Matrix',
        enriched: false,
        rating: 3.5,
        loved: true,
        notes: 'Watched on VHS',
        watchYear: 2001,
        watchAge: 14,
        rewatchCount: 2,
        source: 'feed',
        addedAt: DateTime(2024, 5, 1),
        updatedAt: DateTime(2024, 5, 2),
      );
      final enriched = enrichEntryWithDetails(
        original,
        movieDetails(),
        region: 'US',
      );
      expect(enriched.id, 9);
      expect(enriched.enriched, isTrue);
      expect(enriched.cast, isNotEmpty);
      expect(enriched.runtime, 136);
      expect(enriched.providers, isNotEmpty);
      expect(enriched.genres, ['Action', 'Science Fiction']);
      // User data untouched.
      expect(enriched.status, EntryStatus.watched);
      expect(enriched.rating, 3.5);
      expect(enriched.loved, isTrue);
      expect(enriched.notes, 'Watched on VHS');
      expect(enriched.watchYear, 2001);
      expect(enriched.watchAge, 14);
      expect(enriched.rewatchCount, 2);
      expect(enriched.source, 'feed');
      expect(enriched.addedAt, DateTime(2024, 5, 1));
      expect(enriched.updatedAt, DateTime(2024, 5, 2));
    });

    test('preserves partial TV season selection when enriching', () {
      final original = LibraryEntry(
        tmdbId: 1396,
        mediaType: MediaType.tv,
        status: EntryStatus.watched,
        title: 'Breaking Bad',
        watchedSeasons: const [1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 3],
        },
        progressSeason: 2,
        progressEpisode: 2,
        addedAt: DateTime(2024, 5, 1),
        updatedAt: DateTime(2024, 5, 2),
      );
      final enriched = enrichEntryWithDetails(original, tvDetails());
      expect(enriched.watchedSeasons, [1]);
      expect(enriched.watchedEpisodes, const <int, List<int>>{
        2: <int>[1, 3],
      });
      expect(enriched.progressSeason, 2);
      expect(enriched.progressEpisode, 2);
      expect(enriched.hasUnwatchedSeasons, isTrue);
      expect(enriched.seasons.map((s) => s.number), [0, 1, 2]);
    });
  });

  group('buildEntryFromCandidate', () {
    test('maps candidate fields and leaves enriched false', () {
      final now = DateTime(2026, 3, 4);
      final entry = buildEntryFromCandidate(
        const FeedCandidate(
          tmdbId: 12,
          mediaType: MediaType.movie,
          title: 'Finding Nemo',
          releaseYear: 2003,
          genreIds: [16, 10751],
          originalLanguage: 'en',
          posterPath: '/nemo.jpg',
        ),
        status: EntryStatus.watched,
        genreMap: const {16: 'Animation'},
        watchYear: 2004,
        watchAge: 8,
        rating: 5,
        now: now,
      );
      expect(entry.enriched, isFalse);
      expect(entry.genres, ['Animation']);
      expect(entry.genreIds, [16, 10751]);
      expect(entry.watchYear, 2004);
      expect(entry.watchAge, 8);
      expect(entry.rating, 5);
      expect(entry.source, 'feed');
      expect(entry.addedAt, now);
    });
  });
}
