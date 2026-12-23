import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../data/db/app_database.dart';
import '../data/enrichment_service.dart';
import '../data/feed_service.dart';
import '../data/library_repository.dart';
import '../data/settings_repository.dart';
import '../data/time_machine_service.dart';
import '../data/tmdb/tmdb_models.dart';
import '../data/tmdb/tmdb_repository.dart';
import '../domain/models.dart';
import 'auth.dart';

/// The single on-device SQLite database.
final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.file();
  ref.onDispose(database.close);
  return database;
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(databaseProvider));
});

final tmdbRepositoryProvider = Provider<TmdbRepository>((ref) {
  return TmdbRepository(
    client: ref.watch(tmdbClientProvider),
    db: ref.watch(databaseProvider),
  );
});

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepository(db: ref.watch(databaseProvider));
});

final feedServiceProvider = Provider<FeedService>((ref) {
  return FeedService(
    tmdb: ref.watch(tmdbRepositoryProvider),
    library: ref.watch(libraryRepositoryProvider),
  );
});

final timeMachineServiceProvider = Provider<TimeMachineService>((ref) {
  return TimeMachineService(tmdb: ref.watch(tmdbRepositoryProvider));
});

final enrichmentServiceProvider = Provider<EnrichmentService>((ref) {
  return EnrichmentService(
    tmdb: ref.watch(tmdbRepositoryProvider),
    library: ref.watch(libraryRepositoryProvider),
  );
});

/// All settings (profile, onboarding progress, learned taste weights, theme,
/// grid density) loaded once and updated optimistically.
final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

class AppSettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() {
    return ref.watch(settingsRepositoryProvider).load();
  }

  Future<void> _update(
    AppSettings Function(AppSettings current) transform,
    Future<void> Function(SettingsRepository repo, AppSettings next) persist,
  ) async {
    final current = state.value;
    if (current == null) return;
    final next = transform(current);
    state = AsyncData(next);
    await persist(ref.read(settingsRepositoryProvider), next);
  }

  Future<void> setProfile(UserProfile profile) {
    return _update(
      (s) => s.copyWith(profile: profile),
      (repo, next) => repo.saveProfile(next.profile),
    );
  }

  Future<void> setOnboarding(OnboardingState onboarding) {
    return _update(
      (s) => s.copyWith(onboarding: onboarding),
      (repo, next) => repo.saveOnboarding(next.onboarding),
    );
  }

  Future<void> setWeights(TasteWeights weights) {
    return _update(
      (s) => s.copyWith(weights: weights),
      (repo, next) => repo.saveWeights(next.weights),
    );
  }

  Future<void> setThemeMode(AppThemeMode mode) {
    return _update(
      (s) => s.copyWith(themeModeKey: mode.storageKey),
      (repo, next) => repo.saveThemeMode(next.themeModeKey),
    );
  }

  Future<void> setGridDensity(int density) {
    final clamped = density.clamp(2, 6);
    return _update(
      (s) => s.copyWith(gridDensity: clamped),
      (repo, next) => repo.saveGridDensity(next.gridDensity),
    );
  }

  Future<void> setListView(bool listView) {
    return _update(
      (s) => s.copyWith(listView: listView),
      (repo, next) => repo.saveListView(next.listView),
    );
  }

  /// Re-reads everything from SQLite (used after backup import / reset).
  Future<void> reload() async {
    final repo = ref.read(settingsRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(repo.load);
  }
}

/// The resolved theme mode (defaults to cinematic dark while settings load).
final themeModeProvider = Provider<AppThemeMode>((ref) {
  final settings = ref.watch(appSettingsProvider).value;
  return AppThemeMode.fromKey(settings?.themeModeKey);
});

/// All library entries, reactive. Used for counts, watchlist, timeline, taste.
final allEntriesProvider = StreamProvider<List<LibraryEntry>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchAll();
});

/// Only entries the user has watched, newest first.
final watchedEntriesProvider = StreamProvider<List<LibraryEntry>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchAll(onlyWatched: true);
});

typedef EntryKey = ({int tmdbId, MediaType mediaType});

/// Live entry for one title (null when not answered yet).
final entryProvider = StreamProvider.family<LibraryEntry?, EntryKey>(
  (ref, key) => ref
      .watch(libraryRepositoryProvider)
      .watchByKey(key.tmdbId, key.mediaType),
);

/// Movie + TV genre id -> name. Cached; falls back to an empty map offline
/// before the first successful fetch.
final genreMapProvider = FutureProvider<Map<int, String>>((ref) async {
  try {
    return await ref.watch(tmdbRepositoryProvider).genreMap();
  } catch (_) {
    return const <int, String>{};
  }
});

/// Full TMDB details for one title (cached in SQLite for up to 180 days).
final tmdbDetailsProvider = FutureProvider.family<TmdbDetails, EntryKey>(
  (ref, key) =>
      ref.watch(tmdbRepositoryProvider).details(key.mediaType, key.tmdbId),
);

/// Collection details (cached).
final tmdbCollectionProvider = FutureProvider.family<TmdbCollection, int>(
  (ref, id) => ref.watch(tmdbRepositoryProvider).collection(id),
);

/// Saved filter presets, reactive.
final filterPresetsProvider = StreamProvider<List<FilterPreset>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchPresets();
});

/// Facets (distinct genres, actors, directors, providers, years) for filters.
final libraryFacetsProvider = FutureProvider<LibraryFacets>((ref) async {
  // Recompute whenever the library changes.
  ref.watch(allEntriesProvider);
  return ref.watch(libraryRepositoryProvider).facets();
});

/// Kicks off background enrichment of entries missing metadata. Call after
/// marking watched in bulk (onboarding, feed, import).
Future<void> triggerEnrichment(WidgetRef ref) async {
  final region =
      ref.read(appSettingsProvider).value?.profile.countryCode ?? 'US';
  // Deliberately not awaited by callers that just want it to run.
  unawaited(
    ref
        .read(enrichmentServiceProvider)
        .enrichPending(region: region)
        .catchError((Object _) {}),
  );
}
