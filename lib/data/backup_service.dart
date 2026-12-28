import 'dart:convert';

import '../domain/models.dart';
import 'library_repository.dart';
import 'settings_repository.dart';

const int backupSchemaVersion = 1;

/// How an imported backup is combined with what is already on the device.
enum BackupImportMode { merge, replace }

/// Everything in a Reelback backup: library, preferences and saved filters.
class BackupData {
  const BackupData({
    required this.exportedAt,
    required this.entries,
    required this.settings,
    required this.presets,
  });

  final DateTime exportedAt;
  final List<LibraryEntry> entries;
  final AppSettings settings;
  final List<FilterPreset> presets;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'app': 'reelback',
    'schema': backupSchemaVersion,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'entries': entries.map((entry) => entry.toJson()).toList(),
    'settings': <String, dynamic>{
      'profile': settings.profile.toJson(),
      'onboarding': settings.onboarding.toJson(),
      'weights': settings.weights.toJson(),
      'themeMode': settings.themeModeKey,
      'gridDensity': settings.gridDensity,
      'listView': settings.listView,
      'airDateNotifications': settings.airDateNotifications,
    },
    'presets': presets
        .map(
          (preset) => <String, dynamic>{
            'name': preset.name,
            'filter': preset.filter.toJson(),
            'createdAt': preset.createdAt.toUtc().toIso8601String(),
          },
        )
        .toList(),
  };
}

class BackupImportResult {
  const BackupImportResult({
    required this.mode,
    this.added = 0,
    this.updated = 0,
    this.skipped = 0,
    this.presetsAdded = 0,
    this.presetsReplaced = 0,
    this.settingsApplied = false,
  });

  final BackupImportMode mode;
  final int added;
  final int updated;
  final int skipped;
  final int presetsAdded;
  final int presetsReplaced;
  final bool settingsApplied;

  int get totalEntries => added + updated;
}

/// Exports and imports the whole local dataset as JSON.
///
/// The TMDB token lives in secure storage and is never part of a backup.
class BackupService {
  BackupService({
    required this.library,
    required this.settingsRepo,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final LibraryRepository library;
  final SettingsRepository settingsRepo;
  final DateTime Function() _now;

  Future<BackupData> exportData() async {
    final entries = await library.all();
    final presets = await library.presets();
    final settings = await settingsRepo.load();
    return BackupData(
      exportedAt: _now(),
      entries: entries,
      settings: settings,
      presets: presets,
    );
  }

  Future<String> exportJson({bool pretty = true}) async {
    return encodeData(await exportData(), pretty: pretty);
  }

  /// Encodes already-exported data (used by Drive backup so the title count
  /// and the JSON come from the same snapshot).
  String encodeData(BackupData data, {bool pretty = true}) {
    final map = data.toJson();
    return pretty
        ? const JsonEncoder.withIndent('  ').convert(map)
        : jsonEncode(map);
  }

  /// Parses and validates a backup file. Throws [FormatException] with a
  /// user-friendly message when the file is not a usable Reelback backup.
  BackupData parseJson(String raw) {
    dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const FormatException('That file isn’t valid JSON.');
    }
    if (decoded is! Map) {
      throw const FormatException('That file isn’t a Reelback backup.');
    }
    final map = Map<String, dynamic>.from(decoded);
    if (map['app'] != 'reelback') {
      throw const FormatException('That file isn’t a Reelback backup.');
    }
    final schemaRaw = map['schema'];
    if (schemaRaw is! num || schemaRaw.toInt() < 1) {
      throw const FormatException('That backup is missing its version.');
    }
    final schema = schemaRaw.toInt();
    if (schema > backupSchemaVersion) {
      throw const FormatException(
        'This backup was made by a newer version of Reelback. Update the app and try again.',
      );
    }

    final rawEntries = map['entries'];
    if (rawEntries is! List) {
      throw const FormatException('That backup is missing its library.');
    }
    final entries = <LibraryEntry>[];
    for (final item in rawEntries) {
      if (item is! Map) continue;
      try {
        final entry = LibraryEntry.fromJson(Map<String, dynamic>.from(item));
        if (entry.tmdbId <= 0 || entry.title.trim().isEmpty) continue;
        entries.add(entry);
      } catch (_) {
        // Skip one malformed title rather than rejecting the whole backup.
      }
    }

    final profile = _parseProfile(map['settings']);
    final onboarding = _parseOnboarding(map['settings']);
    final weights = _parseWeights(map['settings']);
    final settingsMap = map['settings'] is Map
        ? Map<String, dynamic>.from(map['settings'] as Map)
        : const <String, dynamic>{};
    final themeKey = settingsMap['themeMode'];
    final densityRaw = settingsMap['gridDensity'];
    final density = densityRaw is num ? densityRaw.toInt().clamp(2, 6) : 3;
    final settings = AppSettings(
      profile: profile,
      onboarding: onboarding,
      weights: weights,
      themeModeKey: themeKey == 'black' || themeKey == 'light'
          ? themeKey as String
          : 'dark',
      gridDensity: density,
      listView: settingsMap['listView'] == true,
      airDateNotifications: settingsMap['airDateNotifications'] == true,
    );

    final presets = <FilterPreset>[];
    final rawPresets = map['presets'];
    if (rawPresets is List) {
      for (final item in rawPresets) {
        if (item is! Map) continue;
        final presetMap = Map<String, dynamic>.from(item);
        final name = presetMap['name']?.toString().trim() ?? '';
        if (name.isEmpty) continue;
        final filterMap = presetMap['filter'];
        final filter = filterMap is Map
            ? EntryFilter.fromJson(Map<String, dynamic>.from(filterMap))
            : const EntryFilter();
        final createdAt =
            DateTime.tryParse(presetMap['createdAt']?.toString() ?? '') ??
            _now();
        presets.add(
          FilterPreset(name: name, filter: filter, createdAt: createdAt),
        );
      }
    }

    final exportedAt =
        DateTime.tryParse(map['exportedAt']?.toString() ?? '') ?? _now();
    return BackupData(
      exportedAt: exportedAt,
      entries: entries,
      settings: settings,
      presets: presets,
    );
  }

  UserProfile _parseProfile(Object? settings) {
    if (settings is Map && settings['profile'] is Map) {
      try {
        return UserProfile.fromJson(
          Map<String, dynamic>.from(settings['profile'] as Map),
        );
      } catch (_) {
        // Fall through to defaults.
      }
    }
    return const UserProfile();
  }

  OnboardingState _parseOnboarding(Object? settings) {
    if (settings is Map && settings['onboarding'] is Map) {
      try {
        return OnboardingState.fromJson(
          Map<String, dynamic>.from(settings['onboarding'] as Map),
        );
      } catch (_) {
        // Fall through to defaults.
      }
    }
    return const OnboardingState();
  }

  TasteWeights _parseWeights(Object? settings) {
    if (settings is Map && settings['weights'] is Map) {
      try {
        return TasteWeights.fromJson(
          Map<String, dynamic>.from(settings['weights'] as Map),
        );
      } catch (_) {
        // Fall through to defaults.
      }
    }
    return const TasteWeights();
  }

  Future<BackupImportResult> importJson(
    String raw, {
    BackupImportMode mode = BackupImportMode.merge,
  }) {
    return importData(parseJson(raw), mode: mode);
  }

  Future<BackupImportResult> importData(
    BackupData data, {
    BackupImportMode mode = BackupImportMode.merge,
  }) {
    return mode == BackupImportMode.replace ? _replace(data) : _merge(data);
  }

  Future<BackupImportResult> _replace(BackupData data) async {
    await library.clearAll();
    await library.saveAll(data.entries, preserveTimestamps: true);
    await library.replacePresets(data.presets);
    await settingsRepo.saveAll(data.settings);
    return BackupImportResult(
      mode: BackupImportMode.replace,
      added: data.entries.length,
      presetsReplaced: data.presets.length,
      settingsApplied: true,
    );
  }

  Future<BackupImportResult> _merge(BackupData data) async {
    final existing = await library.all();
    final byKey = <String, LibraryEntry>{
      for (final entry in existing) entry.key: entry,
    };
    var added = 0;
    var updated = 0;
    var skipped = 0;

    for (final incoming in data.entries) {
      final current = byKey[incoming.key];
      if (current == null) {
        await library.save(incoming, preserveTimestamps: true);
        byKey[incoming.key] = incoming;
        added++;
      } else if (incoming.updatedAt.isAfter(current.updatedAt)) {
        await library.save(
          incoming.copyWith(id: current.id, addedAt: current.addedAt),
          preserveTimestamps: true,
        );
        updated++;
      } else {
        skipped++;
      }
    }

    // Settings: on a fresh install take the backup's settings wholesale; on a
    // used device only fill in pieces that are still empty locally.
    final current = await settingsRepo.load();
    final incoming = data.settings;
    var settingsApplied = false;
    final fresh =
        current.profile.birthYear == null &&
        !current.onboarding.started &&
        current.weights.answers == 0;
    if (fresh) {
      await settingsRepo.saveAll(incoming);
      settingsApplied = true;
    } else {
      var next = current;
      if (current.profile.birthYear == null &&
          incoming.profile.birthYear != null) {
        next = next.copyWith(profile: incoming.profile);
      }
      if (!current.onboarding.started && incoming.onboarding.started) {
        next = next.copyWith(onboarding: incoming.onboarding);
      }
      if (current.weights.answers == 0 && incoming.weights.answers > 0) {
        next = next.copyWith(weights: incoming.weights);
      }
      if (!identical(next, current)) {
        await settingsRepo.saveAll(next);
        settingsApplied = true;
      }
    }

    final currentPresets = await library.presets();
    final names = <String>{for (final preset in currentPresets) preset.name};
    var presetsAdded = 0;
    for (final preset in data.presets) {
      if (!names.add(preset.name)) continue;
      await library.savePreset(name: preset.name, filter: preset.filter);
      presetsAdded++;
    }

    return BackupImportResult(
      mode: BackupImportMode.merge,
      added: added,
      updated: updated,
      skipped: skipped,
      presetsAdded: presetsAdded,
      settingsApplied: settingsApplied,
    );
  }
}
