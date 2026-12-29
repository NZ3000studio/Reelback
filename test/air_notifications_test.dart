import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/app.dart';
import 'package:reelback/data/air_date_notifications.dart';
import 'package:reelback/data/backup_service.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/settings_repository.dart';
import 'package:reelback/domain/air_notifications.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/state/deep_links.dart';
import 'package:reelback/state/providers.dart';

LibraryEntry _entry({
  required int id,
  required String title,
  MediaType mediaType = MediaType.movie,
  EntryStatus status = EntryStatus.want,
  String? releaseDate,
  List<SeasonInfo> seasons = const <SeasonInfo>[],
  List<int>? watchedSeasons,
  int? progressSeason,
  EpisodeInfo? nextEpisode,
  EpisodeInfo? lastEpisode,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: id,
    mediaType: mediaType,
    status: status,
    title: title,
    releaseDate: releaseDate,
    seasons: seasons,
    watchedSeasons: watchedSeasons,
    progressSeason: progressSeason,
    nextEpisode: nextEpisode,
    lastEpisode: lastEpisode,
    addedAt: at,
    updatedAt: at,
  );
}

class _FakeNotifier implements AirDateNotifier {
  bool permissionGranted = true;
  int permissionRequests = 0;
  int cancelCalls = 0;
  List<AirNotificationPlan>? synced;
  final StreamController<String> taps = StreamController<String>.broadcast();
  String? launchPayload;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<int> sync(Iterable<AirNotificationPlan> plans) async {
    synced = plans.toList();
    return synced!.length;
  }

  @override
  Future<void> cancelAll() async {
    cancelCalls++;
  }

  @override
  Stream<String> get tapPayloads => taps.stream;

  @override
  Future<String?> takeLaunchPayload() async {
    final payload = launchPayload;
    launchPayload = null;
    return payload;
  }
}

void main() {
  final now = DateTime(2026, 12, 24, 8);

  test('builds reminders for tracked episodes and watchlist releases', () {
    final trackedShow = _entry(
      id: 10,
      title: 'Tracked Show',
      mediaType: MediaType.tv,
      status: EntryStatus.watched,
      seasons: const <SeasonInfo>[
        SeasonInfo(number: 1, episodeCount: 2, airDate: '2024-01-01'),
        SeasonInfo(number: 2, episodeCount: 4, airDate: '2024-06-01'),
      ],
      watchedSeasons: const <int>[1],
      progressSeason: 2,
      nextEpisode: const EpisodeInfo(
        seasonNumber: 2,
        episodeNumber: 1,
        name: 'The Return',
        airDate: '2026-12-27',
      ),
      lastEpisode: const EpisodeInfo(seasonNumber: 1, episodeNumber: 2),
    );
    final watchlistedMovie = _entry(
      id: 20,
      title: 'Coming Movie',
      releaseDate: '2027-01-10',
    );
    final untrackedShow = _entry(
      id: 30,
      title: 'Untracked Show',
      mediaType: MediaType.tv,
      status: EntryStatus.watched,
      seasons: const <SeasonInfo>[
        SeasonInfo(number: 1, episodeCount: 4, airDate: '2024-01-01'),
        SeasonInfo(number: 2, episodeCount: 4, airDate: '2027-02-01'),
      ],
      watchedSeasons: const <int>[1],
      nextEpisode: const EpisodeInfo(
        seasonNumber: 2,
        episodeNumber: 1,
        airDate: '2027-02-01',
      ),
    );
    final pastRelease = _entry(
      id: 40,
      title: 'Already Out',
      releaseDate: '2026-12-01',
    );
    final ignored = _entry(
      id: 50,
      title: 'Not Interested',
      status: EntryStatus.notInterested,
      releaseDate: '2027-03-01',
    );

    final plans = buildAirNotificationPlans(<LibraryEntry>[
      trackedShow,
      watchlistedMovie,
      untrackedShow,
      pastRelease,
      ignored,
    ], now: now);

    expect(plans.map((p) => p.title), <String>[
      'New episode today: Tracked Show',
      'Released today: Coming Movie',
    ]);
    expect(plans.first.kind, AirNotificationKind.episode);
    expect(plans.first.body, contains('S2 E1'));
    expect(plans.first.body, contains('The Return'));
    expect(plans.first.date, DateTime(2026, 12, 27));
    expect(plans.last.kind, AirNotificationKind.release);
    expect(plans.last.date, DateTime(2027, 1, 10));
    expect(plans.map((p) => p.id).toSet(), hasLength(2));
    expect(
      airNotificationId(trackedShow, AirNotificationKind.episode),
      isNot(airNotificationId(trackedShow, AirNotificationKind.release)),
    );
  });

  test('today reminders schedule at 9 AM only if still ahead', () {
    final plan = AirNotificationPlan(
      id: 1,
      entryKey: 'movie:1',
      kind: AirNotificationKind.release,
      mediaType: MediaType.movie,
      tmdbId: 1,
      title: 'Out',
      body: 'On your watchlist',
      date: DateTime(2026, 12, 24),
    );
    expect(
      airNotificationTrigger(plan, now: DateTime(2026, 12, 24, 8)),
      DateTime(2026, 12, 24, 9),
    );
    expect(
      airNotificationTrigger(plan, now: DateTime(2026, 12, 24, 9)),
      isNull,
    );
    expect(
      airNotificationTrigger(plan, now: DateTime(2026, 12, 24, 10)),
      isNull,
    );

    final future = AirNotificationPlan(
      id: 2,
      entryKey: 'movie:2',
      kind: AirNotificationKind.release,
      mediaType: MediaType.movie,
      tmdbId: 2,
      title: 'Soon',
      body: 'On your watchlist',
      date: DateTime(2026, 12, 25),
    );
    expect(
      airNotificationTrigger(future, now: DateTime(2026, 12, 24, 20)),
      DateTime(2026, 12, 25, 9),
    );
  });

  test('a today watchlist release still gets a reminder before 9 AM', () {
    final plans = buildAirNotificationPlans(<LibraryEntry>[
      _entry(id: 1, title: 'Out Today', releaseDate: '2026-12-24'),
      _entry(
        id: 2,
        title: 'Series Premiere',
        mediaType: MediaType.tv,
        nextEpisode: const EpisodeInfo(
          seasonNumber: 1,
          episodeNumber: 1,
          airDate: '2026-12-24',
        ),
      ),
    ], now: now);
    expect(plans, hasLength(2));
    expect(
      plans.map((p) => p.title),
      containsAll(<String>[
        'Released today: Out Today',
        'Series premiere today: Series Premiere',
      ]),
    );
  });

  test('settings and backup preserve the air-date notification flag', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = SettingsRepository(db);
    final library = LibraryRepository(db: db);
    final backup = BackupService(library: library, settingsRepo: repo);

    expect((await repo.load()).airDateNotifications, isFalse);
    await repo.saveAll(const AppSettings(airDateNotifications: true));
    expect((await repo.load()).airDateNotifications, isTrue);

    final data = await backup.exportData();
    final parsed = backup.parseJson(backup.encodeData(data));
    expect(parsed.settings.airDateNotifications, isTrue);

    // Older backups without the key default to off.
    final oldBackup = backup
        .encodeData(data)
        .replaceAll(',\n    "airDateNotifications": true', '');
    expect(backup.parseJson(oldBackup).settings.airDateNotifications, isFalse);
  });

  testWidgets(
    'notification taps and launch payloads route to the right title',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final fake = _FakeNotifier()..launchPayload = 'movie:603';
      final routes = <String>[];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            airDateNotifierProvider.overrideWithValue(fake),
            deepLinkNavigatorProvider.overrideWithValue((route) async {
              routes.add(route);
            }),
          ],
          child: const MaterialApp(
            home: AirNotificationsHost(child: Scaffold(body: Text('App'))),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(routes, contains('/title/movie/603'));

      fake.taps.add('tv:1399');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(routes, contains('/title/tv/1399'));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
      await fake.taps.close();
    },
  );

  testWidgets(
    'enabling reminders asks permission, persists and syncs entries',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final library = LibraryRepository(db: db);
      await library.save(
        _entry(id: 7, title: 'Upcoming', releaseDate: '2027-04-02'),
      );
      final fake = _FakeNotifier();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            airDateNotifierProvider.overrideWithValue(fake),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: TextButton(
                  key: const Key('enable-notifications'),
                  onPressed: () async {
                    await setAirDateNotificationsEnabled(ref, true);
                  },
                  child: const Text('Enable'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.byKey(const Key('enable-notifications')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      expect(fake.permissionRequests, 1);
      expect(fake.synced, isNotNull);
      expect(
        fake.synced!.map((p) => p.title),
        contains('Released today: Upcoming'),
      );
      final loaded = await SettingsRepository(db).load();
      expect(loaded.airDateNotifications, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
