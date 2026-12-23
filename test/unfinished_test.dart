import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/domain/unfinished.dart';

LibraryEntry _show({
  int tmdbId = 1,
  String title = 'Show',
  List<int>? watchedSeasons,
  EntryStatus status = EntryStatus.watched,
  List<SeasonInfo>? seasons,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: MediaType.tv,
    status: status,
    title: title,
    seasons:
        seasons ??
        const <SeasonInfo>[
          SeasonInfo(number: 1, name: 'Season 1', episodeCount: 10),
          SeasonInfo(number: 2, name: 'Season 2', episodeCount: 8),
          SeasonInfo(number: 3, name: 'Season 3', episodeCount: 6),
        ],
    watchedSeasons: watchedSeasons,
    addedAt: at,
    updatedAt: at,
  );
}

LibraryEntry _movie({
  required int tmdbId,
  String title = 'Movie',
  EntryStatus status = EntryStatus.watched,
  int? collectionId,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: MediaType.movie,
    status: status,
    title: title,
    collectionId: collectionId,
    addedAt: at,
    updatedAt: at,
  );
}

void main() {
  group('unwatched seasons', () {
    test(
      'finds partial shows and lists missing seasons with episode counts',
      () {
        final shows = buildUnwatchedSeasons(<LibraryEntry>[
          _show(tmdbId: 1, title: 'Whole show', watchedSeasons: null),
          _show(
            tmdbId: 2,
            title: 'All explicit',
            watchedSeasons: <int>[1, 2, 3],
          ),
          _show(tmdbId: 3, title: 'Partway', watchedSeasons: <int>[1, 3]),
          _show(
            tmdbId: 4,
            title: 'Wanted show',
            watchedSeasons: <int>[1],
            status: EntryStatus.want,
          ),
          _show(tmdbId: 5, title: 'Lots missing', watchedSeasons: <int>[]),
        ]);

        expect(shows.map((s) => s.entry.title), <String>[
          'Lots missing',
          'Partway',
        ]);
        final partway = shows.firstWhere((s) => s.entry.tmdbId == 3);
        expect(partway.missingSeasons.map((s) => s.number), <int>[2]);
        expect(partway.missingEpisodes, 8);
        expect(
          partway.progressLabel,
          '2 of 3 seasons watched · 8 episodes left',
        );
        expect(partway.totalSeasonCount, 3);

        final lots = shows.firstWhere((s) => s.entry.tmdbId == 5);
        expect(lots.missingSeasons.map((s) => s.number), <int>[1, 2, 3]);
        expect(lots.missingEpisodes, 24);
        expect(lots.progressLabel, '0 of 3 seasons watched · 24 episodes left');
      },
    );

    test('whole show with no explicit seasons is not unfinished', () {
      final shows = buildUnwatchedSeasons(<LibraryEntry>[
        _show(tmdbId: 1, watchedSeasons: null),
      ]);
      expect(shows, isEmpty);
    });

    test('single missing episode wording is singular', () {
      final entry = _show(
        tmdbId: 1,
        watchedSeasons: <int>[1],
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, name: 'S1', episodeCount: 1),
          SeasonInfo(number: 2, name: 'S2', episodeCount: 1),
        ],
      );
      final shows = buildUnwatchedSeasons(<LibraryEntry>[entry]);
      expect(
        shows.single.progressLabel,
        '1 of 2 seasons watched · 1 episode left',
      );
    });
  });

  group('missing collections', () {
    const parts = <CollectionTitle>[
      CollectionTitle(tmdbId: 3, title: 'Part Three', year: 2010),
      CollectionTitle(tmdbId: 1, title: 'Part One', year: 2001),
      CollectionTitle(tmdbId: 2, title: 'Part Two', year: 2004),
      CollectionTitle(tmdbId: 2, title: 'Duplicate', year: 2004),
      CollectionTitle(tmdbId: 0, title: 'Invalid'),
      CollectionTitle(tmdbId: 4, title: '', year: 2020),
    ];

    test('filters answered parts, dedupes and sorts by release year', () {
      final missing = missingCollectionTitles(
        parts: parts,
        answeredKeys: const <String>{'movie:1'},
      );
      expect(missing.map((p) => p.title), <String>['Part Two', 'Part Three']);
    });

    test('builds only started collections that still have missing parts', () {
      final collections =
          <
            int,
            ({String name, String? posterPath, List<CollectionTitle> parts})
          >{
            10: (name: 'Trilogy', posterPath: '/a.jpg', parts: parts),
            20: (
              name: 'Complete',
              posterPath: null,
              parts: const <CollectionTitle>[
                CollectionTitle(tmdbId: 5, title: 'Only One', year: 2000),
              ],
            ),
            30: (
              name: 'Unstarted',
              posterPath: null,
              parts: const <CollectionTitle>[
                CollectionTitle(tmdbId: 6, title: 'Other', year: 2000),
              ],
            ),
          };
      final entries = <LibraryEntry>[
        _movie(tmdbId: 1, title: 'Part One', collectionId: 10),
        _movie(tmdbId: 3, title: 'Part Three', collectionId: 10),
        _movie(tmdbId: 5, title: 'Only One', collectionId: 20),
        // Wanted, not watched: does not start a collection.
        _movie(
          tmdbId: 6,
          title: 'Other',
          status: EntryStatus.want,
          collectionId: 30,
        ),
        // Answered but not watched parts still count as answered.
        _movie(
          tmdbId: 2,
          title: 'Part Two',
          status: EntryStatus.notInterested,
          collectionId: 10,
        ),
      ];

      final result = buildMissingCollections(
        entries: entries,
        collections: collections,
      );
      // Part Two is answered (notInterested), so Trilogy is actually complete.
      expect(result, isEmpty);

      entries.removeWhere((e) => e.tmdbId == 2);
      final withSequel = buildMissingCollections(
        entries: entries,
        collections: collections,
      );
      expect(withSequel, hasLength(1));
      expect(withSequel.single.name, 'Trilogy');
      expect(withSequel.single.collectionId, 10);
      expect(withSequel.single.watchedCount, 2);
      expect(withSequel.single.totalParts, 3);
      expect(withSequel.single.missing.single.title, 'Part Two');
    });

    test('sorts collections by how many parts are missing', () {
      final collections =
          <
            int,
            ({String name, String? posterPath, List<CollectionTitle> parts})
          >{
            1: (
              name: 'One missing',
              posterPath: null,
              parts: const <CollectionTitle>[
                CollectionTitle(tmdbId: 10, title: 'Seen', year: 2000),
                CollectionTitle(tmdbId: 11, title: 'Missing A', year: 2001),
              ],
            ),
            2: (
              name: 'Two missing',
              posterPath: null,
              parts: const <CollectionTitle>[
                CollectionTitle(tmdbId: 20, title: 'Seen', year: 2000),
                CollectionTitle(tmdbId: 21, title: 'Missing B', year: 2001),
                CollectionTitle(tmdbId: 22, title: 'Missing C', year: 2002),
              ],
            ),
          };
      final result = buildMissingCollections(
        entries: <LibraryEntry>[
          _movie(tmdbId: 10, collectionId: 1),
          _movie(tmdbId: 20, collectionId: 2),
        ],
        collections: collections,
      );
      expect(result.map((c) => c.name), <String>['Two missing', 'One missing']);
    });
  });
}
