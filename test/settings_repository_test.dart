import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/settings_repository.dart';
import 'package:reelback/domain/models.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('defaults are sensible when nothing is stored', () async {
    final settings = await repo.load();
    expect(settings.profile.birthYear, isNull);
    expect(settings.onboarding.needsAttention, isTrue);
    expect(settings.weights.answers, 0);
    expect(settings.themeModeKey, 'dark');
    expect(settings.gridDensity, 3);
    expect(settings.listView, isFalse);
    expect(settings.airDateNotifications, isFalse);
  });

  test('saveAll round-trips profile, onboarding, weights and prefs', () async {
    final settings = AppSettings(
      profile: const UserProfile(
        birthYear: 1987,
        languageCodes: ['en', 'he'],
        favoriteGenreIds: [28, 35],
        favoriteGenreNames: ['Action', 'Comedy'],
        countryCode: 'IL',
      ),
      onboarding: const OnboardingState(
        started: true,
        completed: false,
        eraIndex: 2,
        selectedByEra: {
          'childhood': ['movie:1', 'movie:2'],
          'teens': ['tv:3'],
        },
      ),
      weights: const TasteWeights(
        genreWeights: {28: 1.4, 35: -0.6},
        decadeWeights: {1990: 0.8},
        languageWeights: {'en': 1.1},
        answers: 12,
      ),
      themeModeKey: 'black',
      gridDensity: 5,
      listView: true,
      airDateNotifications: true,
    );

    await repo.saveAll(settings);
    final loaded = await repo.load();

    expect(loaded.profile.birthYear, 1987);
    expect(loaded.profile.languageCodes, ['en', 'he']);
    expect(loaded.profile.favoriteGenreNames, ['Action', 'Comedy']);
    expect(loaded.profile.countryCode, 'IL');
    expect(loaded.onboarding.eraIndex, 2);
    expect(loaded.onboarding.selectedByEra['childhood'], [
      'movie:1',
      'movie:2',
    ]);
    expect(loaded.weights.genreWeights[28], 1.4);
    expect(loaded.weights.genreWeights[35], -0.6);
    expect(loaded.weights.decadeWeights[1990], 0.8);
    expect(loaded.weights.languageWeights['en'], 1.1);
    expect(loaded.weights.answers, 12);
    expect(loaded.themeModeKey, 'black');
    expect(loaded.gridDensity, 5);
    expect(loaded.listView, isTrue);
    expect(loaded.airDateNotifications, isTrue);
  });

  test('individual setters persist and grid density clamps', () async {
    await repo.saveThemeMode('light');
    await repo.saveGridDensity(99);
    await repo.saveListView(true);
    await repo.saveAirDateNotifications(true);
    final loaded = await repo.load();
    expect(loaded.themeModeKey, 'light');
    expect(loaded.gridDensity, 6);
    expect(loaded.listView, isTrue);
    expect(loaded.airDateNotifications, isTrue);
  });

  test('corrupt stored JSON falls back to defaults', () async {
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(key: 'profile', value: '{not json'),
        );
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(key: 'tasteWeights', value: '[]'),
        );
    final loaded = await repo.load();
    expect(loaded.profile.birthYear, isNull);
    expect(loaded.weights.answers, 0);
  });
}
