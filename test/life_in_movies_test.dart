import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/domain/life_in_movies.dart';
import 'package:reelback/domain/models.dart';

LibraryEntry _entry({
  required int tmdbId,
  required String title,
  EntryStatus status = EntryStatus.watched,
  int? watchYear,
  int? watchAge,
  DateTime? addedAt,
  int? releaseYear = 2000,
}) {
  final at = addedAt ?? DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: MediaType.movie,
    status: status,
    title: title,
    releaseYear: releaseYear,
    watchYear: watchYear,
    watchAge: watchAge,
    addedAt: at,
    updatedAt: at,
  );
}

void main() {
  test('empty and unwatched entries produce an empty timeline', () {
    expect(LifeInMovies.fromEntries(const <LibraryEntry>[]).isEmpty, isTrue);
    final life = LifeInMovies.fromEntries(<LibraryEntry>[
      _entry(
        tmdbId: 1,
        title: 'Wanted',
        status: EntryStatus.want,
        watchYear: 2010,
      ),
      _entry(
        tmdbId: 2,
        title: 'Skipped',
        status: EntryStatus.notSeen,
        watchYear: 2011,
      ),
    ]);
    expect(life.isEmpty, isTrue);
    expect(life.totalCount, 0);
  });

  test('groups watched titles by year and computes age from birth year', () {
    final life = LifeInMovies.fromEntries(<LibraryEntry>[
      _entry(
        tmdbId: 1,
        title: 'Later',
        watchYear: 2005,
        addedAt: DateTime(2026, 1, 2),
      ),
      _entry(tmdbId: 2, title: 'Alpha', watchYear: 2005),
      _entry(tmdbId: 3, title: 'First', watchYear: 2001),
      _entry(tmdbId: 4, title: 'Undated'),
    ], birthYear: 1990);

    expect(life.totalCount, 4);
    expect(life.firstYear, 2001);
    expect(life.lastYear, 2005);
    expect(life.moments.map((m) => m.year), <int>[2001, 2005]);
    expect(life.moments.first.age, 11);
    expect(life.moments.first.ageLabel, 'Age 11');
    expect(life.moments.last.age, 15);
    expect(life.moments.last.entries.map((e) => e.title), <String>[
      'Alpha',
      'Later',
    ]);
    expect(life.undated.map((e) => e.title), <String>['Undated']);
    expect(life.isEmpty, isFalse);
  });

  test('falls back to watchAge when the year is missing', () {
    final life = LifeInMovies.fromEntries(<LibraryEntry>[
      _entry(tmdbId: 1, title: 'Young', watchAge: 8),
      _entry(tmdbId: 2, title: 'Teen', watchAge: 14),
      _entry(tmdbId: 3, title: 'YearWins', watchYear: 2012, watchAge: 5),
    ], birthYear: 1990);

    expect(life.moments.map((m) => m.year), <int>[1998, 2004, 2012]);
    expect(life.moments.map((m) => m.age), <int>[8, 14, 22]);
    expect(life.undated, isEmpty);
  });

  test('age without birth year and impossible years are undated', () {
    final life = LifeInMovies.fromEntries(<LibraryEntry>[
      _entry(tmdbId: 1, title: 'AgeOnly', watchAge: 10),
      _entry(tmdbId: 2, title: 'Ancient', watchYear: 1700),
      _entry(tmdbId: 3, title: 'Dated', watchYear: 2019),
    ]);

    expect(life.moments.single.entries.single.title, 'Dated');
    expect(life.moments.single.age, isNull);
    expect(life.moments.single.ageLabel, '');
    expect(life.undated.map((e) => e.title), <String>['AgeOnly', 'Ancient']);
  });
}
