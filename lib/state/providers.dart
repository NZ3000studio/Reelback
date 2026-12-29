import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../data/air_date_notifications.dart';
import '../data/app_files.dart';
import '../data/backup_service.dart';
import '../data/custom_list_repository.dart';
import '../data/db/app_database.dart';
import '../data/db/metadata_cache_database.dart';
import '../data/enrichment_service.dart';
import '../data/feed_service.dart';
import '../data/home_widget_bridge.dart';
import '../data/import_service.dart';
import '../data/library_repository.dart';
import '../data/recommendations_service.dart';
import '../data/settings_repository.dart';
import '../data/time_machine_service.dart';
import '../data/tmdb/tmdb_models.dart';
import '../data/tmdb/tmdb_repository.dart';
import '../domain/air_notifications.dart';
import '../domain/custom_lists.dart';
import '../domain/life_in_movies.dart';
import '../domain/models.dart';
import '../domain/taste.dart';
import '../domain/unfinished.dart';
import '../domain/up_next.dart';
import 'auth.dart';

/// The single on-device SQLite database.
final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.file();
  ref.onDispose(database.close);
  return database;
});

/// Disposable TMDB response cache, stored outside the backed-up app documents.
final metadataCacheDatabaseProvider = Provider<MetadataCacheDatabase>((ref) {
  final database = MetadataCacheDatabase.file();
  ref.onDispose(database.close);
  return database;
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(databaseProvider));
});

final tmdbRepositoryProvider = Provider<TmdbRepository>((ref) {
  return TmdbRepository(
    client: ref.watch(tmdbClientProvider),
    cacheDb: ref.watch(metadataCacheDatabaseProvider),
  );
});

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepository(db: ref.watch(databaseProvider));
});

final customListRepositoryProvider = Provider<CustomListRepository>((ref) {
  return CustomListRepository(db: ref.watch(databaseProvider));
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

final recommendationsServiceProvider = Provider<RecommendationsService>((ref) {
  return RecommendationsService(tmdb: ref.watch(tmdbRepositoryProvider));
});

final enrichmentServiceProvider = Provider<EnrichmentService>((ref) {
  return EnrichmentService(
    tmdb: ref.watch(tmdbRepositoryProvider),
    library: ref.watch(libraryRepositoryProvider),
  );
});

/// Picks and shares files (imports, backup, Taste DNA image card).
final appFilesProvider = Provider<AppFiles>((ref) => const AppFiles());

/// Local air-date reminders. Overridden in tests that exercise the toggle.
final airDateNotifierProvider = Provider<AirDateNotifier>(
  (ref) => LocalAirDateNotifier(),
);

/// Pushes the home-screen widget snapshot to Android. Overridden in tests.
final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>(
  (ref) => PlatformHomeWidgetBridge(),
);

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    library: ref.watch(libraryRepositoryProvider),
    settingsRepo: ref.watch(settingsRepositoryProvider),
    customLists: ref.watch(customListRepositoryProvider),
  );
});

final importServiceProvider = Provider<ImportService>((ref) {
  return ImportService(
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

  Future<void> setAirDateNotifications(bool enabled) {
    return _update(
      (s) => s.copyWith(airDateNotifications: enabled),
      (repo, next) => repo.saveAirDateNotifications(next.airDateNotifications),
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

/// Watchlist entries (status = want), newest first.
final watchlistEntriesProvider = StreamProvider<List<LibraryEntry>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchByStatus(EntryStatus.want);
});

/// Pinned "Watch soon" queue (max 3, in user order).
final watchSoonEntriesProvider = Provider<List<LibraryEntry>>((ref) {
  final entries = ref.watch(allEntriesProvider).value ?? const <LibraryEntry>[];
  return watchSoonEntries(entries);
});

/// TV shows in progress or caught up waiting for a new episode.
final continueWatchingProvider = Provider<List<ContinueWatchingItem>>((ref) {
  final entries = ref.watch(allEntriesProvider).value ?? const <LibraryEntry>[];
  return buildContinueWatching(entries);
});

/// Personal release radar grouped by proximity.
final comingSoonProvider = Provider<List<ComingSoonItem>>((ref) {
  final entries = ref.watch(allEntriesProvider).value ?? const <LibraryEntry>[];
  return buildComingSoon(entries);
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

typedef SeasonKey = ({int tvId, int seasonNumber});

/// Episode list for one TV season (cached in the disposable TMDB cache).
final tmdbSeasonEpisodesProvider =
    FutureProvider.family<List<TmdbEpisode>, SeasonKey>(
      (ref, key) => ref
          .watch(tmdbRepositoryProvider)
          .seasonEpisodes(key.tvId, key.seasonNumber),
    );

/// Collection details (cached).
final tmdbCollectionProvider = FutureProvider.family<TmdbCollection, int>(
  (ref, id) => ref.watch(tmdbRepositoryProvider).collection(id),
);

/// Saved filter presets, reactive.
final filterPresetsProvider = StreamProvider<List<FilterPreset>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchPresets();
});

/// Custom list metadata, reactive (newest list first).
final customListsProvider = StreamProvider<List<CustomList>>((ref) {
  return ref.watch(customListRepositoryProvider).watchLists();
});

/// Every custom list item across all lists, reactive.
final customListItemsProvider = StreamProvider<List<CustomListItem>>((ref) {
  return ref.watch(customListRepositoryProvider).watchItems();
});

/// Custom lists joined with live library entries and progress, reactive.
final customListSummariesProvider = Provider<List<CustomListSummary>>((ref) {
  final lists = ref.watch(customListsProvider).value ?? const <CustomList>[];
  final items =
      ref.watch(customListItemsProvider).value ?? const <CustomListItem>[];
  final entries = ref.watch(allEntriesProvider).value ?? const <LibraryEntry>[];
  return buildCustomListSummaries(lists: lists, items: items, entries: entries);
});

/// One custom list with items and progress (null if it no longer exists).
final customListDetailProvider = Provider.family<CustomListSummary?, int>((
  ref,
  id,
) {
  final summaries = ref.watch(customListSummariesProvider);
  for (final summary in summaries) {
    if (summary.list.id == id) return summary;
  }
  return null;
});

/// Ids of the custom lists that contain one title.
final titleCustomListsProvider = Provider.family<List<int>, EntryKey>((
  ref,
  key,
) {
  final items =
      ref.watch(customListItemsProvider).value ?? const <CustomListItem>[];
  return items
      .where(
        (item) => item.tmdbId == key.tmdbId && item.mediaType == key.mediaType,
      )
      .map((item) => item.listId)
      .toList(growable: false);
});

/// Facets (distinct genres, actors, directors, providers, years) for filters.
final libraryFacetsProvider = FutureProvider<LibraryFacets>((ref) async {
  // Recompute whenever the library changes.
  ref.watch(allEntriesProvider);
  return ref.watch(libraryRepositoryProvider).facets();
});

/// Taste DNA computed from the watched library.
final tasteDnaProvider = Provider<TasteDna>((ref) {
  final entries =
      ref.watch(watchedEntriesProvider).value ?? const <LibraryEntry>[];
  return TasteDna.fromEntries(entries);
});

/// "My Life in Movies" timeline derived from watch dates and birth year.
final lifeInMoviesProvider = Provider<LifeInMovies>((ref) {
  final entries =
      ref.watch(watchedEntriesProvider).value ?? const <LibraryEntry>[];
  final birthYear = ref.watch(appSettingsProvider).value?.profile.birthYear;
  return LifeInMovies.fromEntries(entries, birthYear: birthYear);
});

/// Watched TV shows with seasons left to watch.
final unfinishedShowsProvider = Provider<List<UnfinishedShow>>((ref) {
  final entries = ref.watch(allEntriesProvider).value ?? const <LibraryEntry>[];
  return buildUnwatchedSeasons(entries);
});

/// Watched collection movies whose collections have unseen sequels.
/// Loads collections with a short cache from TMDB; throws only when every
/// needed collection failed (e.g. offline on first run).
final missingCollectionsProvider = FutureProvider<List<MissingCollection>>((
  ref,
) async {
  final entries = ref.watch(allEntriesProvider).value ?? const <LibraryEntry>[];
  final ids = <int>{};
  for (final entry in entries) {
    if (entry.status != EntryStatus.watched) continue;
    if (entry.mediaType != MediaType.movie) continue;
    final id = entry.collectionId;
    if (id != null && id > 0) ids.add(id);
  }
  if (ids.isEmpty) return const <MissingCollection>[];

  final tmdb = ref.watch(tmdbRepositoryProvider);
  final collections =
      <int, ({String name, String? posterPath, List<CollectionTitle> parts})>{};
  Object? firstError;
  await Future.wait(
    ids.map((id) async {
      try {
        final collection = await tmdb.collection(id);
        collections[id] = (
          name: collection.name,
          posterPath: collection.posterPath,
          parts: collection.parts
              .map(
                (part) => CollectionTitle(
                  tmdbId: part.id,
                  title: part.title,
                  year: part.releaseYear,
                  posterPath: part.posterPath,
                ),
              )
              .toList(),
        );
      } catch (error) {
        firstError ??= error;
      }
    }),
  );
  if (collections.isEmpty && firstError != null) {
    throw firstError!;
  }
  return buildMissingCollections(entries: entries, collections: collections);
});

/// Refreshes release dates and next-episode info in the background. Cached
/// entries stay on screen while this runs; network failures are silent.
Future<int> refreshUpNextMetadata(WidgetRef ref, {bool force = false}) {
  final region =
      ref.read(appSettingsProvider).value?.profile.countryCode ?? 'US';
  return ref
      .read(enrichmentServiceProvider)
      .refreshUpNext(region: region, force: force)
      .catchError((Object _) => 0);
}

/// Turns local air-date reminders on (after requesting permission) or off.
/// Returns false only when notification permission was denied.
Future<bool> setAirDateNotificationsEnabled(WidgetRef ref, bool enabled) async {
  final notifier = ref.read(airDateNotifierProvider);
  if (enabled) {
    final granted = await notifier.requestPermission();
    if (!granted) return false;
  }
  if (ref.read(appSettingsProvider).value == null) {
    await ref.read(appSettingsProvider.future);
  }
  await ref.read(appSettingsProvider.notifier).setAirDateNotifications(enabled);
  try {
    if (enabled) {
      final entries = await ref.read(libraryRepositoryProvider).all();
      await notifier.sync(buildAirNotificationPlans(entries));
    } else {
      await notifier.cancelAll();
    }
  } catch (_) {
    // Scheduling is best-effort; the setting still reflects the user's choice.
  }
  return true;
}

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
