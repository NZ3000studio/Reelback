import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/domain/import_parsers.dart';
import 'package:reelback/domain/models.dart';

void main() {
  group('IMDb', () {
    const ratingsCsv = '''
Const,Your Rating,Date Rated,Title,Original Title,URL,Title Type,Year,Genres,Runtime (mins),Directors
tt0111161,10,2020-05-03,The Shawshank Redemption,The Shawshank Redemption,https://www.imdb.com/title/tt0111161/,movie,1994,Drama,142,Frank Darabont
tt0068646,9,2021-01-15,The Godfather,The Godfather,https://www.imdb.com/title/tt0068646/,movie,1972,Crime,175,Francis Ford Coppola
tt0903747,10,2022-02-01,Breaking Bad,Breaking Bad,https://www.imdb.com/title/tt0903747/,tvSeries,2008,Drama,49,Vince Gilligan
tt0959621,8,2022-03-01,Pilot,Pilot,https://www.imdb.com/title/tt0959621/,tvEpisode,2008,Drama,58,
tt1234567,,2022-04-01,Some Game,Some Game,https://www.imdb.com/title/tt1234567/,videoGame,2020,,,
tt0111161,10,2020-05-03,The Shawshank Redemption,The Shawshank Redemption,https://www.imdb.com/title/tt0111161/,movie,1994,Drama,142,Frank Darabont
''';

    test(
      'parses ratings, converts to 5 stars, detects TV and skips extras',
      () {
        final file = parseImportCsv(ratingsCsv);
        expect(file.source, ImportSource.imdb);
        expect(file.rows, hasLength(3));
        expect(file.skipped, 3); // tvEpisode + videoGame + duplicate
        expect(file.totalRows, 6);

        final shawshank = file.rows[0];
        expect(shawshank.title, 'The Shawshank Redemption');
        expect(shawshank.year, 1994);
        expect(shawshank.imdbId, 'tt0111161');
        expect(shawshank.mediaType, MediaType.movie);
        expect(shawshank.rating, 5.0);
        expect(shawshank.watchYear, 2020);

        expect(file.rows[1].rating, 4.5);
        final breakingBad = file.rows[2];
        expect(breakingBad.mediaType, MediaType.tv);
        expect(breakingBad.imdbId, 'tt0903747');
        expect(breakingBad.year, 2008);
        expect(breakingBad.rating, 5.0);
      },
    );

    test('parses watchlist exports without ratings', () {
      const watchlistCsv =
          'Const,Created,Modified,Description,Title,Original Title,URL,Title Type,Year,Genres\n'
          'tt0133093,2020-01-01,2020-01-01,,The Matrix,The Matrix,https://www.imdb.com/title/tt0133093/,movie,1999,Action\n';
      final file = parseImportCsv(watchlistCsv);
      expect(file.source, ImportSource.imdb);
      expect(file.rows, hasLength(1));
      expect(file.rows.single.rating, isNull);
      expect(file.rows.single.watchYear, isNull);
      expect(file.rows.single.title, 'The Matrix');
    });

    test('dedupeKey prefers the IMDb id and otherwise title/year', () {
      const row = ImportRow(
        source: ImportSource.letterboxd,
        title: 'Heat',
        rawTitle: 'Heat',
        year: 1995,
      );
      expect(row.dedupeKey, 'movie:heat:1995');
      const imdbRow = ImportRow(
        source: ImportSource.imdb,
        title: 'Heat',
        rawTitle: 'Heat',
        imdbId: 'tt0113277',
      );
      expect(imdbRow.dedupeKey, 'imdb:tt0113277');
      const showRow = ImportRow(
        source: ImportSource.netflix,
        title: 'The Office',
        rawTitle: 'The Office',
        mediaType: MediaType.tv,
      );
      expect(showRow.dedupeKey, 'tv:the office');
    });
  });

  group('Letterboxd', () {
    test('parses watched.csv with quoted commas and dedupes rewatches', () {
      const csv = '''
Date,Name,Year,Letterboxd URI
2021-06-01,"Paddington, the Bear",2014,https://boxd.it/1
2021-06-02,Heat,1995,https://boxd.it/2
2021-06-03,Heat,1995,https://boxd.it/3
''';
      final file = parseImportCsv(csv);
      expect(file.source, ImportSource.letterboxd);
      expect(file.rows, hasLength(2));
      expect(file.skipped, 1);
      expect(file.rows[0].title, 'Paddington, the Bear');
      expect(file.rows[0].year, 2014);
      expect(file.rows[0].watchYear, 2021);
      expect(file.rows[0].mediaType, MediaType.movie);
      expect(file.rows[1].title, 'Heat');
      expect(file.rows[1].watchYear, 2021);
    });

    test('parses ratings.csv ratings on the 5-star scale', () {
      const csv = '''
Date,Name,Year,Letterboxd URI,Rating
2022-01-01,Arrival,2016,https://boxd.it/a,4.5
2022-01-02,No Rating,2010,https://boxd.it/b,
2022-01-03,Six Stars,2011,https://boxd.it/c,6
''';
      final file = parseImportCsv(csv);
      expect(file.source, ImportSource.letterboxd);
      expect(file.rows[0].rating, 4.5);
      expect(file.rows[1].rating, isNull);
      expect(file.rows[2].rating, isNull);
      expect(file.rows[0].title, 'Arrival');
    });
  });

  group('Netflix', () {
    const viewingCsv = '''
Profile Name,Start Time,Duration,Attributes,Title,Supplemental Video Type,Device Type,Bookmark,Latest Bookmark,Country
Natan,2023-01-05 20:14:22,00:52:10,,"The Shawshank Redemption",MOVIE,Chrome Browser,00:52:10,00:52:10,IL
Natan,2023-01-06 21:00:00,00:22:30,,"The Office: Season 2: Episode 1: The Dundies",EPISODE,Chrome Browser,00:22:30,00:22:30,IL
Natan,2023-01-07 21:00:00,00:22:30,,"The Office: Season 2: Episode 2: App Development",EPISODE,Chrome Browser,00:22:30,00:22:30,IL
Natan,2023-01-08 21:00:00,00:22:30,,"The Office: Season 3: Episode 1: Gay Witch Hunt",EPISODE,Chrome Browser,00:22:30,00:22:30,IL
Natan,2023-01-09 21:00:00,00:22:30,,"The Office: Season 2: Episode 1: The Dundies",EPISODE,Chrome Browser,00:22:30,00:22:30,IL
Natan,2023-02-01 19:00:00,00:55:00,,"Stranger Things: Season 1: Episode 1: Chapter One",EPISODE,Chrome Browser,00:55:00,00:55:00,IL
Natan,2023-02-02 19:00:00,00:55:00,,"Stranger Things: Season 1: Episode 2: Chapter Two",EPISODE,Chrome Browser,00:55:00,00:55:00,IL
Natan,2023-03-01 19:00:00,00:02:00,,"The Office: Season 1 Trailer",TRAILER,Chrome Browser,00:02:00,00:02:00,IL
Natan,12/23/2021 08:00:00,01:20:00,,Klaus,MOVIE,Chrome Browser,01:20:00,01:20:00,IL
Natan,12/24/2022 08:00:00,01:20:00,,Klaus,MOVIE,Chrome Browser,01:20:00,01:20:00,IL
''';

    test('aggregates episodes into seasons and dedupes movies', () {
      final file = parseImportCsv(viewingCsv);
      expect(file.source, ImportSource.netflix);
      expect(file.skipped, 1); // trailer
      expect(file.rows, hasLength(4));

      final movies = file.rows
          .where((row) => row.mediaType == MediaType.movie)
          .toList();
      expect(movies, hasLength(2));
      expect(movies[0].title, 'The Shawshank Redemption');
      expect(movies[0].watchYear, 2023);
      final klaus = movies.firstWhere((row) => row.title == 'Klaus');
      expect(klaus.watchYear, 2022, reason: 'latest viewing year wins');

      final shows = file.rows
          .where((row) => row.mediaType == MediaType.tv)
          .toList();
      expect(shows, hasLength(2));
      final office = shows.firstWhere((row) => row.title == 'The Office');
      expect(office.watchedSeasons, <int>[2, 3]);
      expect(office.watchYear, 2023);
      final stranger = shows.firstWhere(
        (row) => row.title == 'Stranger Things',
      );
      expect(stranger.watchedSeasons, <int>[1]);
      expect(stranger.watchYear, 2023);
    });

    test('handles US date format and season-only rows', () {
      const csv =
          'Title,Date,Supplemental Video Type\n'
          'Some Anime: Season 1,01/05/2020 10:00,SHOW\n'
          'Some Movie,12/31/2001,MOVIE\n'
          ',,MOVIE\n';
      final file = parseImportCsv(csv);
      expect(file.source, ImportSource.netflix);
      expect(file.rows, hasLength(2));
      expect(file.skipped, 1);
      expect(file.rows[0].title, 'Some Movie');
      expect(file.rows[0].watchYear, 2001);
      expect(file.rows[1].title, 'Some Anime');
      expect(file.rows[1].mediaType, MediaType.tv);
      expect(file.rows[1].watchedSeasons, <int>[1]);
      expect(file.rows[1].watchYear, 2020);
    });
  });

  group('error handling', () {
    test('rejects empty, unreadable and unknown files', () {
      expect(() => parseImportCsv(''), throwsFormatException);
      expect(() => parseImportCsv('   \n\n'), throwsFormatException);
      expect(() => parseImportCsv('foo,bar\n1,2\n'), throwsFormatException);
    });

    test('strips a UTF-8 BOM and honours a source hint', () {
      const csv =
          '\uFEFFConst,Title,Year,Title Type\r\n'
          'tt1,The Matrix,1999,movie\r\n';
      final file = parseImportCsv(csv, sourceHint: ImportSource.imdb);
      expect(file.rows.single.title, 'The Matrix');
      expect(file.rows.single.year, 1999);
    });
  });
}
