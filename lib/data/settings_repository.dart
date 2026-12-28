import 'dart:convert';

import '../domain/models.dart';
import 'db/app_database.dart';

/// Typed access to the key/value settings table.
class SettingsRepository {
  SettingsRepository(this.db);

  final AppDatabase db;

  static const String keyProfile = 'profile';
  static const String keyOnboarding = 'onboarding';
  static const String keyWeights = 'tasteWeights';
  static const String keyThemeMode = 'themeMode';
  static const String keyGridDensity = 'gridDensity';
  static const String keyListView = 'listView';
  static const String keyAirDateNotifications = 'airDateNotifications';

  Future<Map<String, String>> _readAll() async {
    final rows = await db.select(db.settings).get();
    return <String, String>{for (final row in rows) row.key: row.value};
  }

  Future<void> _write(String key, String value) async {
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(key: key, value: value),
        );
  }

  Future<void> _writeAll(Map<String, String> values) async {
    await db.transaction(() async {
      for (final entry in values.entries) {
        await _write(entry.key, entry.value);
      }
    });
  }

  Future<AppSettings> load() async {
    final raw = await _readAll();

    UserProfile profile = const UserProfile();
    final profileJson = decodeJsonOrNull(raw[keyProfile]);
    if (profileJson is Map) {
      try {
        profile = UserProfile.fromJson(Map<String, dynamic>.from(profileJson));
      } catch (_) {
        profile = const UserProfile();
      }
    }

    OnboardingState onboarding = const OnboardingState();
    final onboardingJson = decodeJsonOrNull(raw[keyOnboarding]);
    if (onboardingJson is Map) {
      try {
        onboarding = OnboardingState.fromJson(
          Map<String, dynamic>.from(onboardingJson),
        );
      } catch (_) {
        onboarding = const OnboardingState();
      }
    }

    TasteWeights weights = const TasteWeights();
    final weightsJson = decodeJsonOrNull(raw[keyWeights]);
    if (weightsJson is Map) {
      try {
        weights = TasteWeights.fromJson(Map<String, dynamic>.from(weightsJson));
      } catch (_) {
        weights = const TasteWeights();
      }
    }

    final themeKey = raw[keyThemeMode] ?? 'dark';
    final density = (int.tryParse(raw[keyGridDensity] ?? '') ?? 3).clamp(2, 6);
    final listView = raw[keyListView] == 'true';
    final airDateNotifications = raw[keyAirDateNotifications] == 'true';

    return AppSettings(
      profile: profile,
      onboarding: onboarding,
      weights: weights,
      themeModeKey: themeKey,
      gridDensity: density,
      listView: listView,
      airDateNotifications: airDateNotifications,
    );
  }

  Future<void> saveProfile(UserProfile profile) =>
      _write(keyProfile, jsonEncode(profile.toJson()));

  Future<void> saveOnboarding(OnboardingState onboarding) =>
      _write(keyOnboarding, jsonEncode(onboarding.toJson()));

  Future<void> saveWeights(TasteWeights weights) =>
      _write(keyWeights, jsonEncode(weights.toJson()));

  Future<void> saveThemeMode(String key) => _write(keyThemeMode, key);

  Future<void> saveGridDensity(int density) =>
      _write(keyGridDensity, '${density.clamp(2, 6)}');

  Future<void> saveListView(bool value) => _write(keyListView, '$value');

  Future<void> saveAirDateNotifications(bool value) =>
      _write(keyAirDateNotifications, '$value');

  Future<void> saveAll(AppSettings settings) => _writeAll(<String, String>{
    keyProfile: jsonEncode(settings.profile.toJson()),
    keyOnboarding: jsonEncode(settings.onboarding.toJson()),
    keyWeights: jsonEncode(settings.weights.toJson()),
    keyThemeMode: settings.themeModeKey,
    keyGridDensity: '${settings.gridDensity.clamp(2, 6)}',
    keyListView: '${settings.listView}',
    keyAirDateNotifications: '${settings.airDateNotifications}',
  });

  Future<void> clearLearning() async {
    final all = await _readAll();
    all.remove(keyWeights);
    await db.delete(db.settings).go();
    await _writeAll(all);
  }
}
