import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/tmdb/tmdb_models.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/domain/tonight_pick.dart';
import 'package:reelback/domain/up_next.dart';

LibraryEntry _entry({
  int tmdbId = 1,
  String title = 'Show',
  MediaType mediaType = MediaType.tv,
  EntryStatus status = EntryStatus.watched,
  int? releaseYear,
  String? releaseDate,
  List<SeasonInfo> seasons = const <SeasonInfo>[],
  List<int>? watchedSeasons,
  int? progressSeason,
  int? progressEpisode,
  EpisodeInfo? nextEpisode,
  EpisodeInfo? lastEpisode,
  String? showStatus,
  int? watchSoonRank,
  List<String> genres = const <String>[],
  int? runtime,
  double? rating,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: mediaType,
    status: status,
    title: title,
    releaseYear: releaseYear,
    releaseDate: releaseDate,
    seasons: seasons,
    watchedSeasons: watchedSeasons,
    progressSeason: progressSeason,
    progressEpisode: progressEpisode,
    nextEpisode: nextEpisode,
    lastEpisode: lastEpisode,
    showStatus: showStatus,
    watchSoonRank: watchSoonRank,
    genres: genres,
    runtime: runtime,
    rating: rating,
    addedAt: at,
    updatedAt: at,
  );
}

const _seasons = <SeasonInfo>[
  SeasonInfo(
    number: 1,
    name: 'Season 1',
    episodeCount: 4,
    airDate: '2024-01-01',
  ),
  SeasonInfo(
    number: 2,
    name: 'Season 2',
    episodeCount: 3,
    airDate: '2026-01-01',
  ),
];

void main() {
  group('dates', () {
    final now = DateTime(2026, 12, 24);

    test('labels today, tomorrow, this week and dates', () {
      expect(upNextDateLabel('2026-12-24', now: now), 'Today');
      expect(upNextDateLabel('2026-12-25', now: now), 'Tomorrow');
      expect(upNextDateLabel('2026-12-27', now: now), 'In 3 days');
      expect(upNextDateLabel('2027-01-10', now: now), 'Jan 10, 2027');
      expect(upNextDateLabel(null, now: now), 'Date TBA');
      expect(upNextDateLabel('not-a-date', now: now), 'Date TBA');
    });
  });

  group('continue watching', () {
    final now = DateTime(2026, 12, 24);

    test('untracked unfinished shows stay out until explicitly followed', () {
      final entry = _entry(seasons: _seasons, watchedSeasons: const <int>[1]);
      // Merely having an unticked season no longer floods Continue watching.
      expect(continueWatchingFor(entry, now: now), isNull);

      final tracked = startContinueWatching(entry, now: now)!;
      expect(tracked.progressSeason, 2);
      expect(tracked.progressEpisode, 0);
      expect(tracked.watchedSeasons, <int>[1]);

      final stopped = stopContinueWatching(tracked, now: now);
      expect(stopped.progressSeason, isNull);
      expect(stopped.progressEpisode, isNull);
      expect(stopped.watchedSeasons, <int>[1]);
      expect(continueWatchingFor(stopped, now: now), isNull);
    });

    test(
      'starts the next missing season and advances one episode at a time',
      () {
        final entry = startContinueWatching(
          _entry(seasons: _seasons, watchedSeasons: const <int>[1]),
          now: now,
        )!;
        final item = continueWatchingFor(entry, now: now)!;
        expect(item.caughtUp, isFalse);
        expect(item.waiting, isFalse);
        expect(item.season!.number, 2);
        expect(item.nextEpisodeNumber, 1);
        expect(item.canAdvance, isTrue);
        expect(item.watchedInSeason, 0);
        expect(item.progressFraction, 0);

        final advanced = advanceContinueWatching(item.entry, now: now)!;
        expect(advanced.progressSeason, 2);
        expect(advanced.progressEpisode, 1);
        expect(advanced.watchedSeasons, <int>[1]);

        final advancedAgain = advanceContinueWatching(advanced, now: now)!;
        expect(advancedAgain.progressSeason, 2);
        expect(advancedAgain.progressEpisode, 2);
      },
    );

    test('finishing the last episode marks the season and clears progress', () {
      final entry = _entry(
        seasons: _seasons,
        watchedSeasons: const <int>[1, 2],
        progressSeason: 2,
        progressEpisode: 2,
      );
      // Season 2 has 3 episodes; watching episode 3 finishes the show.
      final finishing = entry.copyWith(
        watchedSeasons: const <int>[1],
        progressSeason: 2,
        progressEpisode: 2,
      );
      final done = advanceContinueWatching(finishing, now: now)!;
      expect(done.watchedSeasons, isNull);
      expect(done.progressSeason, isNull);
      expect(continueWatchingFor(done, now: now), isNull);
    });

    test('whole show watched disappears from continue watching', () {
      final entry = _entry(seasons: _seasons, watchedSeasons: null);
      expect(continueWatchingFor(entry, now: now), isNull);
    });

    test('future episodes wait instead of being advanceable', () {
      final entry = _entry(
        seasons: _seasons,
        watchedSeasons: const <int>[1],
        progressSeason: 2,
        progressEpisode: 1,
        lastEpisode: const EpisodeInfo(
          seasonNumber: 2,
          episodeNumber: 1,
          airDate: '2026-12-17',
        ),
        nextEpisode: const EpisodeInfo(
          seasonNumber: 2,
          episodeNumber: 2,
          name: 'The Return',
          airDate: '2026-12-31',
        ),
      );
      final item = continueWatchingFor(entry, now: now)!;
      expect(item.waiting, isTrue);
      expect(item.canAdvance, isFalse);
      expect(item.watchedInSeason, 1);
      expect(item.nextEpisodeNumber, 2);
      expect(item.nextAirDate, '2026-12-31');
      expect(item.episodeTitle, 'The Return');
      expect(item.availableEpisodes, 1);
      expect(advanceContinueWatching(entry, now: now), isNull);

      // On release day the episode becomes available to mark watched.
      final aired = continueWatchingFor(entry, now: DateTime(2026, 12, 31))!;
      expect(aired.waiting, isFalse);
      expect(aired.canAdvance, isTrue);
      expect(aired.nextEpisodeNumber, 2);
    });

    test('caught up between seasons shows the next episode when known', () {
      final entry = _entry(
        seasons: _seasons,
        watchedSeasons: const <int>[1, 2],
        nextEpisode: const EpisodeInfo(
          seasonNumber: 3,
          episodeNumber: 1,
          name: 'New chapter',
          airDate: '2027-02-01',
        ),
      );
      final item = continueWatchingFor(entry, now: now)!;
      expect(item.caughtUp, isTrue);
      expect(item.canAdvance, isFalse);
      expect(item.nextEpisode!.seasonNumber, 3);
      expect(item.nextAirDate, '2027-02-01');
      expect(item.progressFraction, 1);
    });

    test(
      'advancing last episode keeps explicit seasons when more is coming',
      () {
        final entry = _entry(
          seasons: _seasons,
          watchedSeasons: const <int>[1],
          progressSeason: 2,
          progressEpisode: 2,
          nextEpisode: const EpisodeInfo(
            seasonNumber: 3,
            episodeNumber: 1,
            airDate: '2027-02-01',
          ),
        );
        final updated = advanceContinueWatching(entry, now: now)!;
        expect(updated.watchedSeasons, <int>[1, 2]);
        expect(updated.progressSeason, isNull);
        final item = continueWatchingFor(updated, now: now)!;
        expect(item.caughtUp, isTrue);
        expect(item.nextEpisodeNumber, 1);
      },
    );

    test('upcoming season with no episodes available waits for its date', () {
      final entry = _entry(
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, episodeCount: 4, airDate: '2024-01-01'),
          SeasonInfo(number: 2, episodeCount: 0, airDate: '2027-03-01'),
        ],
        watchedSeasons: const <int>[1],
        progressSeason: 2,
        progressEpisode: 0,
        lastEpisode: const EpisodeInfo(seasonNumber: 1, episodeNumber: 4),
      );
      final item = continueWatchingFor(entry, now: now)!;
      expect(item.season!.number, 2);
      expect(item.waiting, isTrue);
      expect(item.canAdvance, isFalse);
      expect(item.nextAirDate, '2027-03-01');
    });

    test('sorts actionable shows before waiting ones', () {
      final waiting = _entry(
        tmdbId: 1,
        title: 'Waiting',
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, episodeCount: 2, airDate: '2024-01-01'),
          SeasonInfo(number: 2, episodeCount: 2, airDate: '2027-03-01'),
        ],
        watchedSeasons: const <int>[1],
        progressSeason: 2,
        progressEpisode: 0,
      );
      final actionable = _entry(
        tmdbId: 2,
        title: 'Actionable',
        seasons: _seasons,
        watchedSeasons: const <int>[1],
        progressSeason: 2,
        progressEpisode: 0,
      );
      final list = buildContinueWatching(<LibraryEntry>[
        waiting,
        actionable,
      ], now: now);
      expect(list.map((item) => item.entry.title), <String>[
        'Actionable',
        'Waiting',
      ]);
    });
  });

  group('watch soon', () {
    test('orders by rank, ignores non-want and caps at three', () {
      final entries = <LibraryEntry>[
        _entry(
          tmdbId: 1,
          title: 'C',
          status: EntryStatus.want,
          watchSoonRank: 2,
        ),
        _entry(
          tmdbId: 2,
          title: 'A',
          status: EntryStatus.want,
          watchSoonRank: 0,
        ),
        _entry(
          tmdbId: 3,
          title: 'Watched with stale rank',
          status: EntryStatus.watched,
          watchSoonRank: 0,
        ),
        _entry(
          tmdbId: 4,
          title: 'B',
          status: EntryStatus.want,
          watchSoonRank: 1,
        ),
        _entry(
          tmdbId: 5,
          title: 'D',
          status: EntryStatus.want,
          watchSoonRank: 3,
        ),
        _entry(tmdbId: 6, title: 'E', status: EntryStatus.want),
      ];
      final queue = watchSoonEntries(entries);
      expect(queue.map((entry) => entry.title), <String>['A', 'B', 'C']);
      final suggestions = watchSoonSuggestions(entries);
      expect(suggestions.map((entry) => entry.title), <String>['E']);
    });
  });

  group('coming soon', () {
    final now = DateTime(2026, 12, 24);

    test('groups movies into out now / this week / later / TBA', () {
      final items = buildComingSoon(<LibraryEntry>[
        _entry(
          tmdbId: 1,
          title: 'Out today',
          mediaType: MediaType.movie,
          status: EntryStatus.want,
          releaseDate: '2026-12-24',
        ),
        _entry(
          tmdbId: 2,
          title: 'Recent release',
          mediaType: MediaType.movie,
          status: EntryStatus.want,
          releaseDate: '2026-12-10',
        ),
        _entry(
          tmdbId: 3,
          title: 'Too old',
          mediaType: MediaType.movie,
          status: EntryStatus.want,
          releaseDate: '2026-10-01',
        ),
        _entry(
          tmdbId: 4,
          title: 'This week',
          mediaType: MediaType.movie,
          status: EntryStatus.want,
          releaseDate: '2026-12-27',
        ),
        _entry(
          tmdbId: 5,
          title: 'Later',
          mediaType: MediaType.movie,
          status: EntryStatus.want,
          releaseDate: '2027-02-14',
        ),
        _entry(
          tmdbId: 6,
          title: 'No date yet',
          mediaType: MediaType.movie,
          status: EntryStatus.want,
          releaseYear: 2027,
        ),
        _entry(
          tmdbId: 7,
          title: 'Not interested',
          mediaType: MediaType.movie,
          status: EntryStatus.notInterested,
          releaseDate: '2027-01-01',
        ),
      ], now: now);

      expect(
        items.map((item) => item.entry.title),
        containsAll(<String>[
          'Out today',
          'Recent release',
          'This week',
          'Later',
          'No date yet',
        ]),
      );
      expect(items.map((item) => item.entry.title), isNot(contains('Too old')));
      expect(
        items.map((item) => item.entry.title),
        isNot(contains('Not interested')),
      );

      ComingSoonItem byTitle(String title) =>
          items.firstWhere((item) => item.entry.title == title);
      expect(
        comingSoonBucket(byTitle('Out today'), now: now),
        ComingSoonBucket.outNow,
      );
      expect(
        comingSoonBucket(byTitle('Recent release'), now: now),
        ComingSoonBucket.outNow,
      );
      expect(
        comingSoonBucket(byTitle('This week'), now: now),
        ComingSoonBucket.thisWeek,
      );
      expect(
        comingSoonBucket(byTitle('Later'), now: now),
        ComingSoonBucket.later,
      );
      expect(
        comingSoonBucket(byTitle('No date yet'), now: now),
        ComingSoonBucket.tba,
      );
      expect(byTitle('No date yet').date, isNull);
      expect(byTitle('Out today').kind, ComingSoonKind.movie);
    });

    test('includes returning seasons and next episodes for shows', () {
      final items = buildComingSoon(<LibraryEntry>[
        _entry(
          tmdbId: 10,
          title: 'Weekly show',
          seasons: _seasons,
          watchedSeasons: const <int>[1],
          nextEpisode: const EpisodeInfo(
            seasonNumber: 2,
            episodeNumber: 3,
            name: 'Finale',
            airDate: '2026-12-26',
          ),
        ),
        _entry(
          tmdbId: 11,
          title: 'Returning next season',
          seasons: _seasons,
          watchedSeasons: const <int>[1],
          nextEpisode: const EpisodeInfo(
            seasonNumber: 3,
            episodeNumber: 1,
            airDate: '2027-01-15',
          ),
        ),
        _entry(
          tmdbId: 12,
          title: 'New series',
          status: EntryStatus.want,
          nextEpisode: const EpisodeInfo(
            seasonNumber: 1,
            episodeNumber: 1,
            airDate: '2027-01-20',
          ),
        ),
        _entry(
          tmdbId: 13,
          title: 'Season without episode info',
          seasons: const <SeasonInfo>[
            SeasonInfo(number: 1, episodeCount: 2, airDate: '2024-01-01'),
            SeasonInfo(number: 2, episodeCount: 2, airDate: '2027-03-01'),
          ],
          watchedSeasons: const <int>[1],
        ),
        _entry(
          tmdbId: 14,
          title: 'Finished show',
          seasons: _seasons,
          watchedSeasons: const <int>[1, 2],
        ),
      ], now: now);
      final byTitle = <String, ComingSoonItem>{
        for (final item in items) item.entry.title: item,
      };
      expect(byTitle['Weekly show']!.kind, ComingSoonKind.episode);
      expect(byTitle['Weekly show']!.label, 'New episode');
      expect(byTitle['Weekly show']!.detail, 'S2 E3');
      expect(byTitle['Weekly show']!.episodeName, 'Finale');
      expect(byTitle['Returning next season']!.kind, ComingSoonKind.season);
      expect(byTitle['Returning next season']!.label, 'New season');
      expect(byTitle['New series']!.kind, ComingSoonKind.show);
      expect(byTitle['New series']!.label, 'Series premiere');
      expect(
        byTitle['Season without episode info']!.kind,
        ComingSoonKind.season,
      );
      expect(byTitle['Season without episode info']!.airDate, '2027-03-01');
      expect(byTitle.containsKey('Finished show'), isFalse);
    });

    test('an in-progress next episode moves to Out now on release day', () {
      final entry = _entry(
        tmdbId: 20,
        title: 'Just aired',
        seasons: _seasons,
        watchedSeasons: const <int>[1],
        nextEpisode: const EpisodeInfo(
          seasonNumber: 2,
          episodeNumber: 1,
          airDate: '2026-12-24',
        ),
      );
      final items = buildComingSoon(<LibraryEntry>[entry], now: now);
      expect(items, hasLength(1));
      expect(comingSoonBucket(items.first, now: now), ComingSoonBucket.outNow);
    });
  });

  group('Tonight’s Pick honors Watch soon', () {
    LibraryEntry movie({
      required int id,
      required String title,
      int? rank,
      List<String> genres = const <String>[],
      int? runtime,
      double? rating,
    }) {
      return _entry(
        tmdbId: id,
        title: title,
        mediaType: MediaType.movie,
        status: EntryStatus.want,
        watchSoonRank: rank,
        genres: genres,
        runtime: runtime,
        rating: rating,
      );
    }

    test('prefers a watch-soon title over a higher-rated watchlist title', () {
      final suggestion = pickTonight(
        <LibraryEntry>[
          movie(
            id: 1,
            title: 'Highly rated',
            runtime: 90,
            rating: 5,
            genres: const <String>['Comedy'],
          ),
          movie(
            id: 2,
            title: 'Queued',
            rank: 1,
            runtime: 100,
            genres: const <String>['Comedy'],
          ),
        ],
        mood: TonightMood.laugh,
        availableMinutes: 120,
        random: Random(1),
      );
      expect(suggestion!.entry.title, 'Queued');
      expect(suggestion.reason, contains('From your Watch soon queue'));
    });

    test('respects queue order when several queued titles fit', () {
      final suggestion = pickTonight(
        <LibraryEntry>[
          movie(id: 1, title: 'Second', rank: 1, runtime: 90),
          movie(id: 2, title: 'First', rank: 0, runtime: 95),
        ],
        mood: TonightMood.any,
        availableMinutes: 120,
        random: Random(1),
      );
      expect(suggestion!.entry.title, 'First');
    });

    test('still honors an explicit mood when the queue misses it', () {
      final suggestion = pickTonight(
        <LibraryEntry>[
          movie(
            id: 1,
            title: 'Queued drama',
            rank: 0,
            runtime: 90,
            genres: const <String>['Drama'],
          ),
          movie(
            id: 2,
            title: 'Scary movie',
            runtime: 90,
            genres: const <String>['Horror'],
          ),
        ],
        mood: TonightMood.scary,
        availableMinutes: 120,
        random: Random(1),
      );
      expect(suggestion!.entry.title, 'Scary movie');
    });
  });

  group('TMDB Up Next metadata', () {
    test('parses release dates and picks a regional wide date', () {
      final details = TmdbDetails.fromJson(<String, dynamic>{
        'id': 42,
        'title': 'Future Film',
        'release_date': '2026-06-01',
        'release_dates': <String, dynamic>{
          'results': <dynamic>[
            <String, dynamic>{
              'iso_3166_1': 'US',
              'release_dates': <dynamic>[
                <String, dynamic>{'release_date': '2026-01-20', 'type': 1},
                <String, dynamic>{'release_date': '2027-01-15', 'type': 3},
              ],
            },
          ],
        },
      }, MediaType.movie);
      expect(details.releaseDateFor('us'), '2027-01-15');
      expect(details.releaseDateFor('GB'), '2026-06-01');
    });

    test('parses next and last episode plus production status', () {
      final details = TmdbDetails.fromJson(<String, dynamic>{
        'id': 9,
        'name': 'A Show',
        'first_air_date': '2024-02-01',
        'status': 'Returning Series',
        'in_production': true,
        'next_episode_to_air': <String, dynamic>{
          'season_number': 2,
          'episode_number': 4,
          'name': 'Next One',
          'air_date': '2027-01-05',
        },
        'last_episode_to_air': <String, dynamic>{
          'season_number': 2,
          'episode_number': 3,
          'air_date': '2026-12-29',
        },
      }, MediaType.tv);
      expect(details.nextEpisodeToAir!.seasonNumber, 2);
      expect(details.nextEpisodeToAir!.episodeNumber, 4);
      expect(details.nextEpisodeToAir!.name, 'Next One');
      expect(details.lastEpisodeToAir!.episodeNumber, 3);
      expect(details.inProduction, isTrue);
      expect(details.status, 'Returning Series');
    });
  });
}
