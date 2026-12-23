import 'models.dart';

/// One row of the "My Life in Movies" timeline: a single calendar year (and
/// the age the user was that year, when known) with everything watched then.
class LifeMoment {
  const LifeMoment({
    required this.year,
    required this.age,
    required this.entries,
  });

  final int year;
  final int? age;
  final List<LibraryEntry> entries;

  String get ageLabel {
    final value = age;
    if (value == null || value < 0) return '';
    return 'Age $value';
  }
}

/// The whole timeline, earliest year first, with entries whose watch date is
/// unknown collected separately so nothing disappears from the story.
class LifeInMovies {
  const LifeInMovies({
    this.moments = const <LifeMoment>[],
    this.undated = const <LibraryEntry>[],
    this.totalCount = 0,
  });

  factory LifeInMovies.fromEntries(
    Iterable<LibraryEntry> entries, {
    int? birthYear,
  }) {
    final watched = entries
        .where((entry) => entry.status == EntryStatus.watched)
        .toList(growable: false);
    if (watched.isEmpty) return const LifeInMovies();

    final byYear = <int, List<LibraryEntry>>{};
    final undated = <LibraryEntry>[];

    for (final entry in watched) {
      final year = _watchYearFor(entry, birthYear);
      if (year == null || year < 1850 || year > 2200) {
        undated.add(entry);
      } else {
        byYear.putIfAbsent(year, () => <LibraryEntry>[]).add(entry);
      }
    }

    final years = byYear.keys.toList()..sort();
    final moments = <LifeMoment>[];
    for (final year in years) {
      final list = byYear[year]!
        ..sort((a, b) {
          final byAdded = a.addedAt.compareTo(b.addedAt);
          if (byAdded != 0) return byAdded;
          return a.title.compareTo(b.title);
        });
      int? age;
      if (birthYear != null) {
        age = year - birthYear;
      } else {
        final ages = list
            .map((entry) => entry.watchAge)
            .whereType<int>()
            .toList();
        if (ages.isNotEmpty) {
          ages.sort();
          age = ages.first;
        }
      }
      moments.add(LifeMoment(year: year, age: age, entries: list));
    }

    return LifeInMovies(
      moments: moments,
      undated: undated,
      totalCount: watched.length,
    );
  }

  final List<LifeMoment> moments;
  final List<LibraryEntry> undated;
  final int totalCount;

  bool get isEmpty => moments.isEmpty && undated.isEmpty;

  int? get firstYear => moments.isEmpty ? null : moments.first.year;
  int? get lastYear => moments.isEmpty ? null : moments.last.year;

  static int? _watchYearFor(LibraryEntry entry, int? birthYear) {
    if (entry.watchYear != null) return entry.watchYear;
    final age = entry.watchAge;
    if (age != null && birthYear != null) return birthYear + age;
    return null;
  }
}
