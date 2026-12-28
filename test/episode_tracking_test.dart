import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/domain/episode_tracking.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/domain/up_next.dart';

const _seasons = <SeasonInfo>[
  SeasonInfo(
    number: 1,
    name: 'Season 1',
    episodeCount: 2,
    airDate: '2024-01-01',
  ),
  SeasonInfo(
    number: 2,
    name: 'Season 2',
    episodeCount: 4,
    airDate: '2025-01-01',
  ),
  SeasonInfo(
    number: 3,
    name: 'Season 3',
    episodeCount: 2,
    airDate: '2027-01-01',
  ),
];

LibraryEntry _show({
  List<SeasonInfo> seasons = _seasons,
  List<int>? watchedSeasons,
  Map<int, List<int>>? watchedEpisodes,
  int? progressSeason,
  int? progressEpisode,
  EpisodeInfo? nextEpisode,
  EntryStatus status = EntryStatus.watched,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: 10,
    mediaType: MediaType.tv,
    status: status,
    title: 'Test Show',
    seasons: seasons,
    watchedSeasons: watchedSeasons,
    watchedEpisodes: watchedEpisodes,
    progressSeason: progressSeason,
    progressEpisode: progressEpisode,
    nextEpisode: nextEpisode,
    addedAt: at,
    updatedAt: at,
  );
}

void main() {
  group('episode state helpers', () {
    test('legacy linear progress is exposed as watched episodes', () {
      final entry = _show(
        watchedSeasons: const <int>[1],
        progressSeason: 2,
        progressEpisode: 2,
      );
      expect(watchedEpisodesInSeason(entry, 2), <int>{1, 2});
      expect(isEpisodeWatched(entry, 2, 2), isTrue);
      expect(isEpisodeWatched(entry, 2, 3), isFalse);
      expect(watchedEpisodesInSeason(entry, 1), <int>{1, 2});
      expect(watchedEpisodeCountInSeason(entry, _seasons[1]), 2);
      expect(entry.hasWatchedSeason(2), isFalse);
      expect(entry.watchedEpisodeCount, 4);
    });

    test('whole-show watches and full seasons report every episode', () {
      final whole = _show();
      expect(isEpisodeWatched(whole, 2, 4), isTrue);
      expect(watchedEpisodesInSeason(whole, 2), <int>{1, 2, 3, 4});
      expect(whole.hasWatchedSeason(2), isTrue);

      final explicit = _show(watchedSeasons: const <int>[1]);
      expect(explicit.hasWatchedSeason(1), isTrue);
      expect(explicit.hasWatchedSeason(2), isFalse);
      expect(explicit.hasUnwatchedSeasons, isTrue);
    });

    test(
      'episode map overrides legacy progress and clamps to episode count',
      () {
        final entry = _show(
          watchedSeasons: const <int>[1],
          watchedEpisodes: const <int, List<int>>{
            2: <int>[1, 3, 99],
          },
          progressSeason: 2,
          progressEpisode: 1,
        );
        expect(watchedEpisodesInSeason(entry, 2), <int>{1, 3});
        expect(isEpisodeWatched(entry, 2, 1), isTrue);
        expect(isEpisodeWatched(entry, 2, 2), isFalse);
        expect(isEpisodeWatched(entry, 2, 3), isTrue);
        expect(entry.watchedEpisodeCount, 4);
      },
    );

    test('watchlist entries never expose watched episodes', () {
      final entry = _show(
        status: EntryStatus.want,
        watchedSeasons: const <int>[1],
      );
      expect(isEpisodeWatched(entry, 1, 1), isFalse);
      expect(watchedEpisodesInSeason(entry, 1), isEmpty);
      expect(entry.watchedEpisodeCount, 0);
    });
  });

  group('next unwatched episode', () {
    test('finds the first gap across partially watched seasons', () {
      final entry = _show(
        watchedSeasons: const <int>[1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 3, 4],
        },
      );
      expect(nextUnwatchedEpisode(entry), (seasonNumber: 2, episodeNumber: 2));

      final legacy = _show(
        watchedSeasons: const <int>[1],
        progressSeason: 2,
        progressEpisode: 1,
      );
      expect(nextUnwatchedEpisode(legacy), (seasonNumber: 2, episodeNumber: 2));
    });

    test('skips completed seasons and returns null when caught up', () {
      final entry = _show(watchedSeasons: const <int>[1, 2]);
      expect(nextUnwatchedEpisode(entry), (seasonNumber: 3, episodeNumber: 1));
      expect(nextUnwatchedEpisode(_show()), isNull);
    });

    test('upcoming season with unknown episode count still points at E1', () {
      final entry = _show(
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, episodeCount: 2),
          SeasonInfo(number: 2, episodeCount: 0),
        ],
        watchedSeasons: const <int>[1],
      );
      expect(nextUnwatchedEpisode(entry), (seasonNumber: 2, episodeNumber: 1));
    });
  });

  group('toggleEpisodeWatched', () {
    test('ticks an episode and stores a partial map', () {
      final entry = _show(watchedSeasons: const <int>[1]);
      final updated = toggleEpisodeWatched(
        entry,
        seasons: _seasons,
        seasonNumber: 2,
        episodeNumber: 3,
        now: DateTime.utc(2026, 5, 1),
      );
      expect(updated.watchedSeasons, <int>[1]);
      expect(updated.watchedEpisodes, const <int, List<int>>{
        2: <int>[3],
      });
      expect(isEpisodeWatched(updated, 2, 3), isTrue);
      expect(isEpisodeWatched(updated, 2, 1), isFalse);
    });

    test('completing every episode promotes the season and clears the map', () {
      final entry = _show(
        watchedSeasons: const <int>[1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 2, 4],
        },
      );
      final completed = toggleEpisodeWatched(
        entry,
        seasons: _seasons,
        seasonNumber: 2,
        episodeNumber: 3,
      );
      expect(completed.watchedSeasons, <int>[1, 2]);
      expect(completed.watchedEpisodes, isNull);
      expect(completed.hasWatchedSeason(2), isTrue);
    });

    test('unticking one episode of a whole-show watch keeps the rest', () {
      final entry = _show();
      final updated = toggleEpisodeWatched(
        entry,
        seasons: _seasons,
        seasonNumber: 2,
        episodeNumber: 2,
      );
      expect(updated.isWholeShowWatched, isFalse);
      expect(updated.watchedSeasons, <int>[1, 3]);
      expect(updated.watchedEpisodes, const <int, List<int>>{
        2: <int>[1, 3, 4],
      });
      expect(isEpisodeWatched(updated, 2, 2), isFalse);
      expect(isEpisodeWatched(updated, 2, 1), isTrue);
      expect(updated.watchedEpisodeCount, 7);
    });

    test('ticking the last missing episode collapses back to whole show', () {
      final entry = _show(
        watchedSeasons: const <int>[1, 3],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 2, 3],
        },
      );
      final completed = toggleEpisodeWatched(
        entry,
        seasons: _seasons,
        seasonNumber: 2,
        episodeNumber: 4,
      );
      expect(completed.isWholeShowWatched, isTrue);
      expect(completed.watchedSeasons, isNull);
      expect(completed.watchedEpisodes, isNull);
    });
  });

  group('toggleSeasonWatched', () {
    test('ticking a season clears partial progress in that season', () {
      final entry = _show(
        watchedSeasons: const <int>[1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 3],
          3: <int>[2],
        },
      );
      final updated = toggleSeasonWatched(
        entry,
        seasons: _seasons,
        seasonNumber: 2,
        watched: true,
      );
      expect(updated.watchedSeasons, <int>[1, 2]);
      expect(updated.watchedEpisodes, const <int, List<int>>{
        3: <int>[2],
      });
    });

    test('unticking a season of a whole-show watch leaves the others', () {
      final entry = _show();
      final updated = toggleSeasonWatched(
        entry,
        seasons: _seasons,
        seasonNumber: 2,
        watched: false,
      );
      expect(updated.watchedSeasons, <int>[1, 3]);
      expect(updated.watchedEpisodes, isNull);
      expect(updated.hasWatchedSeason(2), isFalse);
    });

    test('unticking a full season keeps partial progress in other seasons', () {
      final entry = _show(
        watchedSeasons: const <int>[1, 2],
        watchedEpisodes: const <int, List<int>>{
          3: <int>[2],
        },
      );
      final updated = toggleSeasonWatched(
        entry,
        seasons: _seasons,
        seasonNumber: 2,
        watched: false,
      );
      expect(updated.watchedSeasons, <int>[1]);
      expect(updated.watchedEpisodes, const <int, List<int>>{
        3: <int>[2],
      });
    });
  });

  group('Up Next exact progress', () {
    final now = DateTime(2026, 12, 24);

    test('continue watching points at the first missing episode', () {
      final entry = _show(
        watchedSeasons: const <int>[1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 3],
        },
        progressSeason: 2,
        progressEpisode: 2,
      );
      final item = continueWatchingFor(entry, now: now)!;
      expect(item.season!.number, 2);
      expect(item.watchedInSeason, 2);
      expect(item.nextEpisodeNumber, 2);
      expect(item.progressFraction, 0.5);
      expect(item.canAdvance, isTrue);
    });

    test('advance marks the exact missing episode rather than a cursor', () {
      final entry = _show(
        watchedSeasons: const <int>[1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 3, 4],
        },
        progressSeason: 2,
        progressEpisode: 3,
      );
      final updated = advanceContinueWatching(entry, now: now)!;
      expect(updated.watchedSeasons, <int>[1, 2]);
      expect(updated.watchedEpisodes, isNull);
      // Season 2 is now complete; tracking moves to season 3 episode 1.
      expect(updated.progressSeason, 3);
      expect(updated.progressEpisode, 0);
      final item = continueWatchingFor(updated, now: now)!;
      expect(item.season!.number, 3);
      expect(item.nextEpisodeNumber, 1);
    });

    test('stopping and restarting tracking keeps partial episode progress', () {
      final entry = _show(
        watchedSeasons: const <int>[1],
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 2],
        },
        progressSeason: 2,
        progressEpisode: 2,
      );
      final stopped = stopContinueWatching(entry, now: now);
      expect(continueWatchingFor(stopped, now: now), isNull);
      expect(stopped.watchedEpisodes, const <int, List<int>>{
        2: <int>[1, 2],
      });
      final restarted = startContinueWatching(stopped, now: now)!;
      expect(restarted.progressSeason, 2);
      expect(restarted.progressEpisode, 2);
      expect(continueWatchingFor(restarted, now: now)!.nextEpisodeNumber, 3);
    });
  });

  test('JSON round-trip preserves watchedEpisodes', () {
    final entry = _show(
      watchedSeasons: const <int>[1],
      watchedEpisodes: const <int, List<int>>{
        2: <int>[1, 3],
      },
    );
    final decoded = jsonDecode(jsonEncode(entry.toJson()));
    final restored = LibraryEntry.fromJson(
      Map<String, dynamic>.from(decoded as Map),
    );
    expect(restored.watchedEpisodes, const <int, List<int>>{
      2: <int>[1, 3],
    });
    expect(restored.watchedSeasons, <int>[1]);
  });
}
