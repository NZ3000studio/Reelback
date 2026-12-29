import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/home_widget_bridge.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/domain/home_widget.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/state/deep_links.dart';
import 'package:reelback/state/home_widget_sync.dart';
import 'package:reelback/state/providers.dart';

LibraryEntry _entry({
  required int tmdbId,
  required String title,
  MediaType mediaType = MediaType.movie,
  EntryStatus status = EntryStatus.want,
  int? releaseYear,
  String? posterPath,
  List<String> genres = const <String>[],
  int? runtime,
  int? watchSoonRank,
  List<SeasonInfo> seasons = const <SeasonInfo>[],
  List<int>? watchedSeasons,
  Map<int, List<int>>? watchedEpisodes,
  int? progressSeason,
  EpisodeInfo? nextEpisode,
  EpisodeInfo? lastEpisode,
}) {
  final at = DateTime.utc(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: mediaType,
    status: status,
    title: title,
    releaseYear: releaseYear,
    posterPath: posterPath,
    genres: genres,
    runtime: runtime,
    watchSoonRank: watchSoonRank,
    seasons: seasons,
    watchedSeasons: watchedSeasons,
    watchedEpisodes: watchedEpisodes,
    progressSeason: progressSeason,
    nextEpisode: nextEpisode,
    lastEpisode: lastEpisode,
    addedAt: at,
    updatedAt: at,
  );
}

final DateTime _now = DateTime(2026, 12, 28, 20);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 30));
  }
}

Future<void> _cleanup(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
}

class _FakeHomeWidgetBridge implements HomeWidgetBridge {
  final List<HomeWidgetSnapshot> snapshots = <HomeWidgetSnapshot>[];
  String? nextLaunchTarget;
  int consumeCalls = 0;

  @override
  Future<void> update(HomeWidgetSnapshot snapshot) async {
    snapshots.add(snapshot);
  }

  @override
  Future<String?> consumeLaunchTarget() async {
    consumeCalls++;
    final target = nextLaunchTarget;
    nextLaunchTarget = null;
    return target;
  }
}

void main() {
  group('home widget snapshot', () {
    test('picks the next episode from tracked TV shows', () {
      final show = _entry(
        tmdbId: 10,
        title: 'Tracked Show',
        mediaType: MediaType.tv,
        status: EntryStatus.watched,
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 1, episodeCount: 2, airDate: '2024-01-01'),
          SeasonInfo(number: 2, episodeCount: 4, airDate: '2026-01-01'),
        ],
        watchedSeasons: const <int>[1],
        progressSeason: 2,
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1],
        },
        lastEpisode: const EpisodeInfo(seasonNumber: 2, episodeNumber: 4),
      );
      final snapshot = buildHomeWidgetSnapshot(
        <LibraryEntry>[show],
        now: _now,
        random: Random(1),
      );
      final next = snapshot.nextEpisode;
      expect(next, isNotNull);
      expect(next!.title, 'Tracked Show');
      expect(next.eyebrow, 'Next episode');
      expect(next.subtitle, 'S2 E2');
      expect(next.mediaType, MediaType.tv);
      expect(next.tmdbId, 10);
      expect(snapshot.tonightPick, isNull);
      expect(snapshot.randomWatchlist, isNull);
    });

    test('waiting next episode includes its code, name and air date', () {
      final show = _entry(
        tmdbId: 11,
        title: 'Waiting Show',
        mediaType: MediaType.tv,
        status: EntryStatus.watched,
        seasons: const <SeasonInfo>[
          SeasonInfo(number: 2, episodeCount: 4, airDate: '2026-01-01'),
        ],
        watchedSeasons: const <int>[],
        progressSeason: 2,
        watchedEpisodes: const <int, List<int>>{
          2: <int>[1, 2],
        },
        lastEpisode: const EpisodeInfo(seasonNumber: 2, episodeNumber: 2),
        nextEpisode: const EpisodeInfo(
          seasonNumber: 2,
          episodeNumber: 3,
          name: 'The Return',
          airDate: '2027-01-05',
        ),
      );
      final next = buildHomeWidgetSnapshot(<LibraryEntry>[
        show,
      ], now: _now).nextEpisode;
      expect(next, isNotNull);
      expect(next!.subtitle, 'S2 E3 · The Return · Jan 5, 2027');
    });

    test('builds Tonight’s Pick and a distinct random watchlist pick', () {
      final entries = <LibraryEntry>[
        _entry(
          tmdbId: 1,
          title: 'Queued Movie',
          releaseYear: 1999,
          genres: const <String>['Action'],
          runtime: 100,
          watchSoonRank: 0,
        ),
        _entry(
          tmdbId: 2,
          title: 'Other Movie',
          releaseYear: 2001,
          genres: const <String>['Drama'],
          runtime: 110,
          mediaType: MediaType.tv,
        ),
      ];
      final snapshot = buildHomeWidgetSnapshot(
        entries,
        now: _now,
        random: Random(7),
      );
      expect(snapshot.tonightPick?.kind, HomeWidgetKind.tonightPick);
      expect(snapshot.tonightPick?.title, 'Queued Movie');
      expect(snapshot.tonightPick?.eyebrow, 'Tonight’s Pick');
      expect(snapshot.tonightPick?.subtitle, contains('Watch soon'));
      expect(snapshot.randomWatchlist?.kind, HomeWidgetKind.randomWatchlist);
      expect(snapshot.randomWatchlist?.title, 'Other Movie');
      expect(snapshot.randomWatchlist?.eyebrow, 'From your watchlist');
      expect(
        snapshot.randomWatchlist?.subtitle,
        '2001 · TV · Drama · 110m episodes',
      );
      expect(snapshot.nextEpisode, isNull);

      final json = snapshot.toJson();
      expect(
        json.keys,
        containsAll(<String>[
          'updatedAt',
          'nextEpisode',
          'tonightPick',
          'randomWatchlist',
          'comingSoon',
        ]),
      );
      expect((json['tonightPick'] as Map<String, dynamic>)['tmdbId'], 1);
      expect(json['nextEpisode'], isNull);
    });

    test('builds a Coming soon suggestion from the release radar', () {
      final snapshot = buildHomeWidgetSnapshot(
        <LibraryEntry>[
          _entry(tmdbId: 77, title: 'Coming Movie', releaseYear: 2027),
        ],
        now: _now,
        random: Random(1),
      );
      expect(snapshot.comingSoon, isNotNull);
      expect(snapshot.comingSoon!.eyebrow, 'Coming soon');
      expect(snapshot.comingSoon!.subtitle, 'New movie');

      final wanted = _entry(
        tmdbId: 78,
        title: 'Coming Movie',
        releaseYear: 2027,
      );
      final withRelease = LibraryEntry(
        tmdbId: wanted.tmdbId,
        mediaType: wanted.mediaType,
        status: wanted.status,
        title: wanted.title,
        releaseYear: wanted.releaseYear,
        releaseDate: '2027-01-10',
        addedAt: wanted.addedAt,
        updatedAt: wanted.updatedAt,
      );
      final upcoming = buildHomeWidgetSnapshot(
        <LibraryEntry>[withRelease],
        now: _now,
        random: Random(1),
      );
      expect(upcoming.comingSoon, isNotNull);
      expect(upcoming.comingSoon!.kind, HomeWidgetKind.comingSoon);
      expect(upcoming.comingSoon!.title, 'Coming Movie');
      expect(upcoming.comingSoon!.eyebrow, 'Coming soon');
      expect(upcoming.comingSoon!.subtitle, 'New movie · Jan 10, 2027');
      final json = upcoming.toJson();
      expect(json.keys, contains('comingSoon'));
      expect((json['comingSoon'] as Map<String, dynamic>)['tmdbId'], 78);
    });

    test('empty and watched-only libraries produce an empty snapshot', () {
      final snapshot = buildHomeWidgetSnapshot(<LibraryEntry>[
        _entry(
          tmdbId: 1,
          title: 'Already Watched',
          status: EntryStatus.watched,
        ),
      ], now: _now);
      expect(snapshot.isEmpty, isTrue);
      expect(snapshot.nextEpisode, isNull);
      expect(snapshot.tonightPick, isNull);
      expect(snapshot.randomWatchlist, isNull);
      final decoded =
          jsonDecode(jsonEncode(snapshot.toJson())) as Map<String, dynamic>;
      expect(decoded['updatedAt'], '2026-12-28T18:00:00.000Z');
      expect(decoded['tonightPick'], isNull);
    });
  });

  testWidgets('platform bridge sends the snapshot JSON over the channel', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    MethodCall? captured;
    messenger.setMockMethodCallHandler(PlatformHomeWidgetBridge.channel, (
      call,
    ) async {
      captured = call;
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        PlatformHomeWidgetBridge.channel,
        null,
      ),
    );

    final snapshot = HomeWidgetSnapshot(
      updatedAt: DateTime.utc(2026, 12, 28),
      nextEpisode: const HomeWidgetSuggestion(
        kind: HomeWidgetKind.nextEpisode,
        eyebrow: 'Next episode',
        title: 'Show',
        subtitle: 'S1 E2',
        mediaType: MediaType.tv,
        tmdbId: 5,
      ),
    );
    await PlatformHomeWidgetBridge().update(snapshot);
    expect(captured?.method, 'update');
    expect(captured?.arguments, isA<String>());
    final decoded =
        jsonDecode(captured!.arguments as String) as Map<String, dynamic>;
    expect(decoded['updatedAt'], '2026-12-28T00:00:00.000Z');
    expect((decoded['nextEpisode'] as Map)['title'], 'Show');
    expect(decoded['tonightPick'], isNull);
  });

  testWidgets('platform bridge consumes a widget launch route', (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    MethodCall? captured;
    messenger.setMockMethodCallHandler(PlatformHomeWidgetBridge.channel, (
      call,
    ) async {
      captured = call;
      return '/title/tv/1399';
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        PlatformHomeWidgetBridge.channel,
        null,
      ),
    );

    final route = await PlatformHomeWidgetBridge().consumeLaunchTarget();
    expect(captured?.method, 'consumeLaunchTarget');
    expect(route, '/title/tv/1399');
  });

  testWidgets('host pushes a fresh snapshot when the library changes', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final library = LibraryRepository(db: db);
    final fake = _FakeHomeWidgetBridge();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          homeWidgetBridgeProvider.overrideWithValue(fake),
        ],
        child: const MaterialApp(
          home: HomeWidgetHost(child: Scaffold(body: Text('Home'))),
        ),
      ),
    );
    await _settle(tester);
    expect(fake.snapshots, isNotEmpty);
    expect(fake.snapshots.first.isEmpty, isTrue);

    await library.save(
      _entry(tmdbId: 603, title: 'The Matrix', releaseYear: 1999, runtime: 136),
    );
    await _settle(tester);
    expect(fake.snapshots.last.tonightPick?.title, 'The Matrix');
    expect(fake.snapshots.last.randomWatchlist?.title, 'The Matrix');
    expect(fake.snapshots.last.isEmpty, isFalse);

    await _cleanup(tester);
  });

  testWidgets('host consumes and routes a widget tap target', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final fake = _FakeHomeWidgetBridge()..nextLaunchTarget = '/title/movie/603';
    final routes = <String>[];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          homeWidgetBridgeProvider.overrideWithValue(fake),
          deepLinkNavigatorProvider.overrideWithValue((route) async {
            routes.add(route);
          }),
        ],
        child: const MaterialApp(
          home: HomeWidgetHost(child: Scaffold(body: Text('Home'))),
        ),
      ),
    );
    await _settle(tester);
    expect(fake.consumeCalls, greaterThanOrEqualTo(1));
    expect(routes, contains('/title/movie/603'));

    await _cleanup(tester);
  });

  test('Android manifest and resources wire the home screen widget', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android.appwidget.action.APPWIDGET_UPDATE'));
    expect(manifest, contains('android.appwidget.action.APPWIDGET_CONFIGURE'));
    expect(manifest, contains('.widget.ReelbackWidgetProvider'));
    expect(manifest, contains('.widget.ReelbackWidgetConfigureActivity'));
    expect(manifest, contains('@xml/reelback_widget_info'));
    expect(manifest, contains('@style/WidgetConfigTheme'));

    final info = File(
      'android/app/src/main/res/xml/reelback_widget_info.xml',
    ).readAsStringSync();
    expect(
      info,
      contains(
        'android:configure="com.reelback.app.widget.ReelbackWidgetConfigureActivity"',
      ),
    );
    expect(info, contains('@layout/reelback_widget'));
    expect(info, contains('android:targetCellWidth="3"'));
    expect(info, contains('android:targetCellHeight="2"'));
    expect(info, contains('android:minWidth="110dp"'));
    expect(info, contains('android:minHeight="40dp"'));
    expect(info, contains('android:minResizeWidth="110dp"'));
    expect(info, contains('android:minResizeHeight="40dp"'));
    expect(info, contains('android:resizeMode="horizontal|vertical"'));

    for (final path in <String>[
      'android/app/src/main/res/layout/reelback_widget.xml',
      'android/app/src/main/res/layout/reelback_widget_compact.xml',
      'android/app/src/main/res/layout/reelback_widget_configure.xml',
      'android/app/src/main/res/drawable/widget_background.xml',
      'android/app/src/main/res/drawable/widget_icon_background.xml',
      'android/app/src/main/res/drawable/widget_background_black.xml',
      'android/app/src/main/res/drawable/widget_background_light.xml',
      'android/app/src/main/res/drawable/widget_icon_background_light.xml',
      'android/app/src/main/res/drawable/ic_widget_reelback.xml',
      'android/app/src/main/res/values/strings.xml',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: '$path should exist');
    }

    final activity = File(
      'android/app/src/main/kotlin/com/reelback/app/MainActivity.kt',
    ).readAsStringSync();
    expect(activity, contains('com.reelback.app/home_widget'));
    expect(activity, contains('ReelbackWidgetProvider.writeSnapshot'));
    expect(activity, contains('ReelbackWidgetProvider.updateAllWidgets'));
    expect(activity, contains('consumeLaunchTarget'));
    expect(activity, contains('captureLaunchRoute'));

    final provider = File(
      'android/app/src/main/kotlin/com/reelback/app/widget/ReelbackWidgetProvider.kt',
    ).readAsStringSync();
    expect(provider, contains('nextEpisode'));
    expect(provider, contains('tonightPick'));
    expect(provider, contains('randomWatchlist'));
    expect(provider, contains('MODE_NEXT'));
    expect(provider, contains('MODE_TONIGHT'));
    expect(provider, contains('MODE_RANDOM'));
    expect(provider, contains('MODE_COMING'));
    expect(provider, contains('MODE_SMART'));
    expect(provider, contains('STYLE_DARK'));
    expect(provider, contains('STYLE_BLACK'));
    expect(provider, contains('STYLE_LIGHT'));
    expect(provider, contains('LAYOUT_AUTO'));
    expect(provider, contains('LAYOUT_COMPACT'));
    expect(provider, contains('LAYOUT_STANDARD'));
    expect(provider, contains('OPTION_APPWIDGET_MIN_WIDTH'));
    expect(provider, contains('OPTION_APPWIDGET_MIN_HEIGHT'));
    expect(provider, contains('reelback_widget_compact'));
    expect(provider, contains('EXTRA_OPEN_ROUTE'));
    expect(provider, contains('/title/'));

    final compact = File(
      'android/app/src/main/res/layout/reelback_widget_compact.xml',
    ).readAsStringSync();
    expect(compact, contains('widget_root'));
    expect(compact, contains('widget_icon'));
    expect(compact, contains('widget_title'));
    expect(compact, contains('android:maxLines="1"'));

    final configure = File(
      'android/app/src/main/res/layout/reelback_widget_configure.xml',
    ).readAsStringSync();
    expect(configure, contains('widget_config_mode_coming'));
    expect(configure, contains('widget_config_styles'));
    expect(configure, contains('widget_config_layouts'));
    expect(configure, contains('widget_config_layout_auto'));
    expect(configure, contains('widget_config_layout_compact'));
    expect(configure, contains('widget_config_layout_standard'));
    expect(configure, contains('widget_config_show_logo'));
    expect(configure, contains('widget_config_show_subtitle'));
  });
}
