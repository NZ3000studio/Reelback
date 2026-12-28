import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/backup_service.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/settings_repository.dart';
import 'package:reelback/domain/models.dart';

LibraryEntry _entry(
  int tmdbId,
  String title, {
  MediaType type = MediaType.movie,
  EntryStatus status = EntryStatus.watched,
  DateTime? updatedAt,
  double? rating,
  List<int>? watchedSeasons,
  Map<int, List<int>>? watchedEpisodes,
  int? collectionId,
  String? notes,
  String? director,
  List<String> cast = const <String>[],
  List<String> genres = const <String>[],
  int? runtime,
  bool loved = false,
  int? watchYear,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: type,
    status: status,
    title: title,
    releaseYear: 1999,
    rating: rating,
    loved: loved,
    notes: notes,
    director: director,
    cast: cast,
    genres: genres,
    runtime: runtime,
    watchYear: watchYear,
    watchedSeasons: watchedSeasons,
    watchedEpisodes: watchedEpisodes,
    collectionId: collectionId,
    enriched: true,
    addedAt: at,
    updatedAt: updatedAt ?? at,
  );
}

void main() {
  late AppDatabase db;
  late LibraryRepository library;
  late SettingsRepository settingsRepo;
  late BackupService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    library = LibraryRepository(db: db);
    settingsRepo = SettingsRepository(db);
    service = BackupService(
      library: library,
      settingsRepo: settingsRepo,
      clock: () => DateTime.utc(2026, 12, 23, 10, 30),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'export includes entries, presets and settings but never a token',
    () async {
      await library.save(
        _entry(
          1,
          'The Matrix',
          rating: 5,
          loved: true,
          notes: 'Still holds up',
          director: 'Lana Wachowski',
          cast: const <String>['Keanu Reeves'],
          genres: const <String>['Action', 'Science Fiction'],
          runtime: 136,
          watchYear: 1999,
          collectionId: 2344,
        ),
      );
      final show = _entry(
        2,
        'The Office',
        type: MediaType.tv,
        watchedSeasons: const <int>[1, 2],
      );
      await library.save(show);
      await library.savePreset(
        name: '90s favourites',
        filter: const EntryFilter(
          decade: 1990,
          lovedOnly: true,
          genre: 'Action',
        ),
      );
      await settingsRepo.saveProfile(
        const UserProfile(
          birthYear: 1990,
          languageCodes: <String>['en', 'he'],
          countryCode: 'IL',
          favoriteGenreIds: <int>[28],
          favoriteGenreNames: <String>['Action'],
        ),
      );
      await settingsRepo.saveOnboarding(
        const OnboardingState(completed: true, started: true, eraIndex: 2),
      );
      await settingsRepo.saveWeights(
        const TasteWeights(
          genreWeights: <int, double>{28: 1.5},
          decadeWeights: <int, double>{1990: 0.5},
          languageWeights: <String, double>{'en': 0.25},
          answers: 7,
        ),
      );
      await settingsRepo.saveThemeMode('light');
      await settingsRepo.saveGridDensity(4);
      await settingsRepo.saveListView(true);

      final data = await service.exportData();
      expect(data.entries, hasLength(2));
      expect(data.presets, hasLength(1));
      expect(data.presets.single.filter.genre, 'Action');
      expect(data.settings.profile.birthYear, 1990);
      expect(data.settings.onboarding.completed, isTrue);
      expect(data.settings.weights.answers, 7);
      expect(data.settings.themeModeKey, 'light');

      final raw = await service.exportJson();
      expect(raw, contains('"app": "reelback"'));
      expect(raw, contains('"schema": 1'));
      expect(raw.toLowerCase(), isNot(contains('token')));
      expect(raw.toLowerCase(), isNot(contains('secret')));
      expect(raw.toLowerCase(), isNot(contains('bearer')));

      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect((decoded['entries'] as List), hasLength(2));
      expect((decoded['presets'] as List), hasLength(1));
      final settings = decoded['settings'] as Map<String, dynamic>;
      expect(settings['themeMode'], 'light');
      expect(settings['gridDensity'], 4);
      expect(settings['listView'], true);
      expect(settings.containsKey('token'), isFalse);
    },
  );

  test('parseJson rejects files that are not valid Reelback backups', () {
    expect(
      () => service.parseJson('not json at all'),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('valid JSON'),
        ),
      ),
    );
    expect(() => service.parseJson('[]'), throwsFormatException);
    expect(() => service.parseJson('{"app":"other"}'), throwsFormatException);
    expect(
      () => service.parseJson('{"app":"reelback","schema":1}'),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('missing its library'),
        ),
      ),
    );
    expect(
      () => service.parseJson('{"app":"reelback","schema":99,"entries":[]}'),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('newer version'),
        ),
      ),
    );
    expect(
      () => service.parseJson('{"app":"reelback","schema":0,"entries":[]}'),
      throwsFormatException,
    );
  });

  test('export -> import round trip replaces everything exactly', () async {
    await library.save(
      _entry(
        1,
        'The Matrix',
        rating: 4.5,
        loved: true,
        notes: 'Great',
        cast: const <String>['Keanu Reeves'],
        genres: const <String>['Action'],
        watchYear: 2001,
        watchedSeasons: const <int>[2],
        watchedEpisodes: const <int, List<int>>{
          3: <int>[1, 4],
        },
        type: MediaType.tv,
        status: EntryStatus.watched,
      ),
    );
    await library.save(_entry(2, 'Heat', status: EntryStatus.want));
    await library.savePreset(
      name: 'Favourites',
      filter: const EntryFilter(lovedOnly: true, minRating: 4),
    );
    await settingsRepo.saveProfile(
      const UserProfile(birthYear: 1988, countryCode: 'GB'),
    );
    await settingsRepo.saveThemeMode('black');
    await settingsRepo.saveListView(true);
    final raw = await service.exportJson();

    // Wipe everything and import in replace mode.
    await library.clearAll();
    await settingsRepo.saveAll(const AppSettings());
    expect(await library.all(), isEmpty);

    final result = await service.importJson(
      raw,
      mode: BackupImportMode.replace,
    );
    expect(result.mode, BackupImportMode.replace);
    expect(result.added, 2);
    expect(result.presetsReplaced, 1);
    expect(result.settingsApplied, isTrue);

    final entries = await library.all();
    expect(entries.map((e) => e.title).toSet(), <String>{'The Matrix', 'Heat'});
    final matrix = entries.firstWhere((e) => e.tmdbId == 1);
    expect(matrix.rating, 4.5);
    expect(matrix.loved, isTrue);
    expect(matrix.notes, 'Great');
    expect(matrix.watchedSeasons, <int>[2]);
    expect(matrix.watchedEpisodes, const <int, List<int>>{
      3: <int>[1, 4],
    });
    expect(matrix.watchYear, 2001);
    expect(matrix.cast, <String>['Keanu Reeves']);

    final settings = await settingsRepo.load();
    expect(settings.profile.birthYear, 1988);
    expect(settings.profile.countryCode, 'GB');
    expect(settings.themeModeKey, 'black');
    expect(settings.listView, isTrue);

    final presets = await library.presets();
    expect(presets.single.name, 'Favourites');
    expect(presets.single.filter.minRating, 4);
  });

  test(
    'backups without watchedEpisodes still import legacy TV progress',
    () async {
      final raw = jsonEncode(<String, dynamic>{
        'app': 'reelback',
        'schema': 1,
        'exportedAt': '2026-01-01T00:00:00.000Z',
        'entries': <dynamic>[
          <String, dynamic>{
            'tmdbId': 5,
            'mediaType': 'tv',
            'status': 'watched',
            'title': 'Legacy Show',
            'seasons': <dynamic>[
              <String, dynamic>{'number': 1, 'episodeCount': 2},
              <String, dynamic>{'number': 2, 'episodeCount': 4},
            ],
            'watchedSeasons': <int>[1],
            'progressSeason': 2,
            'progressEpisode': 1,
            'addedAt': '2026-01-01T00:00:00.000Z',
            'updatedAt': '2026-01-01T00:00:00.000Z',
          },
        ],
        'settings': <String, dynamic>{},
        'presets': <dynamic>[],
      });

      final result = await service.importJson(
        raw,
        mode: BackupImportMode.replace,
      );
      expect(result.added, 1);
      final legacy = await library.byKey(5, MediaType.tv);
      expect(legacy, isNotNull);
      expect(legacy!.watchedEpisodes, isNull);
      expect(legacy.watchedSeasons, <int>[1]);
      expect(legacy.progressSeason, 2);
      expect(legacy.progressEpisode, 1);
      expect(legacy.watchedEpisodeCount, 3);
    },
  );

  test(
    'merge adds new titles, updates newer ones and keeps local changes',
    () async {
      await library.save(
        _entry(1, 'Existing newer', updatedAt: DateTime(2026, 6, 1), rating: 5),
        preserveTimestamps: true,
      );
      await library.save(
        _entry(2, 'Existing older', updatedAt: DateTime(2026, 1, 1), rating: 2),
        preserveTimestamps: true,
      );
      final existingId = (await library.byKey(2, MediaType.movie))!.id;

      final backup = BackupData(
        exportedAt: DateTime.utc(2026, 2, 1),
        entries: <LibraryEntry>[
          // Older than local: skipped.
          _entry(1, 'Existing newer', updatedAt: DateTime(2026, 2, 1)),
          // Newer than local: updated, but local row id kept.
          _entry(
            2,
            'Existing older',
            updatedAt: DateTime(2026, 5, 1),
            rating: 4,
          ),
          _entry(3, 'Brand new', updatedAt: DateTime(2026, 3, 1)),
        ],
        settings: const AppSettings(
          profile: UserProfile(birthYear: 1991, countryCode: 'IL'),
          onboarding: OnboardingState(completed: true, started: true),
          weights: TasteWeights(answers: 4),
          themeModeKey: 'light',
        ),
        presets: <FilterPreset>[
          FilterPreset(
            name: 'Local clash',
            filter: const EntryFilter(lovedOnly: true),
            createdAt: DateTime(2026, 2, 1),
          ),
          FilterPreset(
            name: 'From backup',
            filter: const EntryFilter(decade: 1980),
            createdAt: DateTime(2026, 2, 1),
          ),
        ],
      );

      // Used device with an existing profile: merge keeps local profile, fills
      // missing onboarding/weights.
      await settingsRepo.saveProfile(
        const UserProfile(birthYear: 1985, countryCode: 'US'),
      );
      await library.savePreset(
        name: 'Local clash',
        filter: const EntryFilter(minRating: 3),
      );

      final result = await service.importData(backup);
      expect(result.mode, BackupImportMode.merge);
      expect(result.added, 1);
      expect(result.updated, 1);
      expect(result.skipped, 1);
      expect(result.presetsAdded, 1);
      expect(result.settingsApplied, isTrue);

      final entries = await library.all();
      expect(entries, hasLength(3));
      final updated = entries.firstWhere((e) => e.tmdbId == 2);
      expect(updated.id, existingId);
      expect(updated.title, 'Existing older');
      expect(updated.rating, 4);
      expect(entries.firstWhere((e) => e.tmdbId == 1).title, 'Existing newer');
      expect(entries.firstWhere((e) => e.tmdbId == 3).title, 'Brand new');

      final settings = await settingsRepo.load();
      // Local profile is kept; empty onboarding/weights are filled from backup.
      expect(settings.profile.birthYear, 1985);
      expect(settings.profile.countryCode, 'US');
      expect(settings.onboarding.completed, isTrue);
      expect(settings.weights.answers, 4);
      expect(
        settings.themeModeKey,
        'dark',
        reason: 'theme only comes from backup on a fresh install',
      );

      final presets = await library.presets();
      expect(presets.map((p) => p.name).toSet(), <String>{
        'Local clash',
        'From backup',
      });
      final clash = presets.firstWhere((p) => p.name == 'Local clash');
      expect(clash.filter.minRating, 3, reason: 'local preset is kept');
    },
  );

  test(
    'merge on a fresh install takes the backup settings wholesale',
    () async {
      final backup = BackupData(
        exportedAt: DateTime.utc(2026, 2, 1),
        entries: <LibraryEntry>[_entry(1, 'Only title')],
        settings: const AppSettings(
          profile: UserProfile(birthYear: 1991, countryCode: 'IL'),
          onboarding: OnboardingState(completed: true, started: true),
          weights: TasteWeights(answers: 4),
          themeModeKey: 'light',
          gridDensity: 5,
          listView: true,
        ),
        presets: const <FilterPreset>[],
      );

      final result = await service.importData(backup);
      expect(result.added, 1);
      expect(result.settingsApplied, isTrue);
      final settings = await settingsRepo.load();
      expect(settings.profile.birthYear, 1991);
      expect(settings.themeModeKey, 'light');
      expect(settings.gridDensity, 5);
      expect(settings.listView, isTrue);
    },
  );

  test(
    'parse tolerates a malformed entry inside an otherwise valid backup',
    () async {
      final raw = jsonEncode(<String, dynamic>{
        'app': 'reelback',
        'schema': 1,
        'entries': <dynamic>[
          <String, dynamic>{'tmdbId': 'broken'},
          <String, dynamic>{
            'tmdbId': 42,
            'mediaType': 'movie',
            'status': 'watched',
            'title': 'Good One',
            'addedAt': '2026-01-01T00:00:00.000',
            'updatedAt': '2026-01-01T00:00:00.000',
          },
        ],
        'settings': <String, dynamic>{'themeMode': 'sepia'},
        'presets': 'not a list',
      });
      final data = service.parseJson(raw);
      expect(data.entries, hasLength(1));
      expect(data.entries.single.title, 'Good One');
      expect(data.settings.themeModeKey, 'dark');
      expect(data.presets, isEmpty);
    },
  );
}
