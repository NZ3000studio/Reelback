# AGENTS.md — working notes for Reelback

Read `PROMPT.md` (requirements) and `PLAN.md` (architecture) first. This file is the live state of the build.

## Environment (this machine)
- Flutter 3.44.9 stable / Dart 3.12.2 (snap SDK is also runnable directly at `~/snap/flutter/common/flutter/bin/flutter`).
- User-space Android SDK: `~/Android/Sdk` (platform 35/36, build-tools 35/36, platform-tools, cmdline-tools).
- JDK 17 (Temurin): `~/.local/opt/jdk-17.0.21.1+2`.
- Neither is on the default PATH. Prefix every shell command with:
  ```bash
  source /tmp/opencode/env.sh
  ```
  (`env.sh` exports `JAVA_HOME`, `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `PATH`, `FLUTTER`; if missing on a new machine,
  recreate with those four exports.)
- `flutter config --android-sdk ...` and `--jdk-dir ...` are persisted, but `flutter` from `/snap/bin` still needs
  `JAVA_HOME`/`ANDROID_HOME`; use `$FLUTTER` from env.sh.
- Linux desktop toolchain is NOT installed (no clang/cmake/gtk); only Android builds and `flutter test` are available.

## Commands
```bash
source /tmp/opencode/env.sh
dart format .
$FLUTTER analyze
$FLUTTER test
$FLUTTER build apk --debug
$FLUTTER build apk --release
# regenerate drift + build_runner files after changing tables:
$FLUTTER pub run build_runner build --delete-conflicting-outputs
```
Use `flutter pub add <pkg>` for new packages (never hand-invent versions).

## TMDB token
- Never hardcode/commit the TMDB Read Access Token or API key. Stored only in `flutter_secure_storage` at runtime.
- For live smoke tests use an env var or a file under `/tmp/opencode/` (outside the repo, e.g. `/tmp/opencode/tmdb_token`).
- `.gitignore` blocks `*.jks`, `*.keystore`, `key.properties`, `.env*`.

## Conventions
- Riverpod 3 (`Notifier`/`AsyncNotifier`/`Provider`), no riverpod codegen. `go_router` 18.
- Drift: all DB access via `AppDatabase`; typed table getters; filter queries composed with drift expressions.
- Pure domain logic lives in `lib/domain/` (no Flutter imports except models) and has unit tests in `test/`.
- Theme tokens only from `lib/core/theme/app_theme.dart`; no ad-hoc colors except poster-tint alpha overlays.
- Use `start`/`end` (never left/right) for layout. Minimum touch target 48dp.
- Commit format: `M<n>: <summary>`.

## Current progress
- [x] Environment ready (user-space JDK 17 + Android SDK 36, licenses accepted)
- [x] Project scaffold, dependencies added
- [x] M1: theme, router, token screen, debug APK (`build/app/outputs/flutter-apk/app-debug.apk` built)
- [x] M2: database, TMDB client/repository, search, title page, mark watched (51 tests passing; live TMDB smoke test runs when `/tmp/opencode/tmdb_token` exists)
- [x] M3: For You feed + guessing engine (`FeedService`, `FeedController`, full-screen `FeedScreen`; 62 tests passing)
- [x] M4: Library + filters (`LibraryController`, grid/list + pinch density, filter sheet, chips, presets, bulk edit; 70 tests passing)
- [x] M5: Time Machine onboarding (`/onboarding/time-machine`, profile step, era poster grids, live counter, tap-to-save with era midpoint watchYear/watchAge, skippable/resumable; 86 tests passing)
- [x] M6: Extras, import, backup (My Life in Movies, Taste DNA + share card, Watchlist + Tonight's Pick, Unfinished Business, IMDb/Letterboxd/Netflix CSV import, JSON backup export/import, Settings, About; 123 tests passing)
- [x] M7: polish, icon/splash, DB persistence + 3,000-title scale test, release signing, release APK, README, README
- [x] M8: top-anchored feed quick panel + notice banners that dismiss on tap-away, 1–10 rating control (130 non-live tests passing; version 1.0.1+2)
- [x] M9: endless For You pagination — deeper TMDB discover pages per batch + controller batch cursor so empty feeds keep finding fresh titles (133 non-live tests passing; version 1.0.2+3)
- [x] M10: collapsed circular feed actions that expand on press, animated 1–10 score badge, double-tap heart burst (133 non-live tests passing; version 1.0.3+4)
- [x] M11: Up Next hub replacing the Watchlist tab (Continue watching with one-tap episode progress, 3-title drag-reorderable Watch soon queue, personal Coming soon release radar, Tonight's Pick preferring the queue), full watchlist at `/watchlist/all`, direct Watched/Watchlist add from search results, schema v2 migration (release/episode metadata, queue rank, TV progress), background Up Next refresh (156 non-live tests passing; version 1.1.0+5; release APK built)
- [x] M11.1: Continue watching is opt-in instead of auto-including every unfinished series — explicit Track next episode / Stop tracking control on the title page, compact horizontal shelf in Up Next, stop button on each card (157 non-live tests passing; version 1.1.1+6)
- [x] M12: Google Drive backup via direct OAuth/Sign-In (later replaced by Android Auto Backup in M13)
- [x] M13: Android Auto Backup to the phone's configured Google backup account (`allowBackup` + cloud/device-transfer rules include only `app_flutter` SQLite data, exclude secure-storage shared preferences), TMDB response cache moved to a disposable cache database outside the backup so the main Drift DB stays far under the 25 MB Auto Backup quota, Backup screen explains automatic backup and keeps local JSON export/import, direct Google Drive OAuth UI/dependency removed (160 non-live tests passing; version 1.3.0+8; release APK built and verified on phone with GMS backup)

## Decisions log
- UI English, TMDB metadata `en-US`; layouts RTL-safe.
- Android id `com.reelback.app`, app label `Reelback`, minSdk 24 (required by secure storage), INTERNET permission in main manifest.
- `sqlite3_flutter_libs` is an EOL tombstone; keep it (drift_flutter depends on it) and do NOT add old build hacks. SQLite ships via `sqlite3` v3 native assets.
- Dev-only tools (`flutter_launcher_icons`, `flutter_native_splash`) belong in `dev_dependencies`.
- Drift stores DateTime columns as ISO text (`build.yaml`: `store_date_time_values_as_text: true`) so ordering keeps sub-second precision. If tables change, rerun build_runner.
- Settings live in the `settings` KV table and are exposed through `appSettingsProvider` (`lib/state/providers.dart`); theme mode is read from there (no separate theme controller).
- `LibraryActions` (`lib/state/library_actions.dart`) is the only place that mutates entries from the UI; it applies guessing-engine learning on status answers.
- Entries store `watchedSeasons == null` for "whole show watched" on TV; a list (even empty) means explicit seasons.
- Search is `lib/features/search/search_screen.dart` (route `/search`), title page is `/title/:type/:id` with `extra` carrying the poster path for the hero. Library is the full M4 experience (see below).
- M3 feed: `FeedService` (`lib/data/feed_service.dart`) builds the candidate pool from trending, discover, favourite-genre discover, watched franchises, recommendations and filmography (`TmdbRepository.personCredits`); `GuessingEngine.buildQueue` scores it. It also shares in-flight/prefetched details futures (`detailsFor`, `prefetch`). `FeedController` (`lib/state/feed_controller.dart`) owns the session (items, cursor, undo snapshot of entry + weights, quick panel) and refetches on `refresh`; the provider is read, not watched, for settings so learned weights don't rebuild mid-feed.
- M9 pagination: `FeedService.buildQueue(pageBatch:)` walks two discover pages deeper per media type per batch (batch 0 = pages 1–2, batch 1 = 3–4, …), and also advances trending/favourite-genre pages. `FeedController` keeps `_nextBatch`, retries up to 4 empty batches in `build`/`loadMore`/`refresh`, and excludes all session/answered keys so clearing a feed keeps yielding fresh titles instead of rebuilding the same exhausted pool.
- Feed gestures in `lib/features/feed/feed_screen.dart`: vertical swipe = navigate (up next / down previous), horizontal swipe right = Watched, left = Not seen, double-tap = Watched + loved; big buttons for Watched / Not seen / Want / Not for me; undo button restores the entry/weights. After any answer a small `_FeedActionCircle` floats near the top (`feed-quick-circle` for Watched, `feed-notice-circle` for other answers); pressing it expands the compact `_QuickPanel` (10-point rating, when picker in `lib/core/widgets/when_sheet.dart`, This year / No idea, TV season chips) or the slim `_FeedNoticeBanner` with Undo. Tapping anywhere outside the circle/expanded surface or taking any action dismisses it (`TapRegion`); quick panel auto-hides after 10s, notice circle after 8s. Double-tap spawns a keyed `_HeartBurst` at the tap position that pops, glows and fades (~950ms).
- Ratings stay stored on the 0.5–5.0 half-star scale for database/backup/import compatibility, and are presented everywhere as whole 1–10 scores through `lib/domain/rating.dart` (`ratingToScore`, `scoreToRating`, `formatRatingScore`). `TenPointRating` in `lib/core/widgets/common.dart` is the shared slider control (previews while dragging, saves on release, clear button / drag-to-0); its score badge uses an `AnimatedSwitcher` + `AnimatedContainer` so every number from 1–10 pops in as it changes.
- `WhenSheet`/`watchWhenLabel`/`applyWhenResult` in `lib/core/widgets/when_sheet.dart` are shared by the title page and feed quick panel. Switching on a TV season chip from "Whole show" unticks that season; re-ticking all restores `watchedSeasons == null`.
- Test helper note: widget tests hosting `ProviderScope` + drift need `await tester.pumpWidget(const SizedBox.shrink()); await tester.pump(const Duration(milliseconds: 1));` at the end so drift's stream-close timer is flushed before test teardown.
- M4 library: `lib/state/library_controller.dart` holds persistent browse state (`LibraryBrowseState`: filter, sort, ascending, selectedIds) and exposes `libraryQueryProvider` (`StreamProvider.family` keyed by `LibraryQueryKey` so SQL re-subscribes only on real changes). Screens: `lib/features/library/library_screen.dart` (grid/list, pinch density via raw `Listener` pointer tracking, search, active chips in a wrapping row, preset chips, selection bar), `filter_sheet.dart` (all combinable filter fields + saved preset apply/delete), `bulk_edit_sheet.dart` (status/loved/rating/watch year). Grid density and list/grid preference persist in `AppSettings` (`gridDensity` 2–6, `listView`). `libraryFacetsProvider` only reads SQLite entries, no network. Saved presets strip the search query before saving. Bulk status changes call `updateEntryAndLearn`; other bulk edits call `updateEntry`.
- Widget-test note: `LibraryScreen` tests need a GoRouter (tile taps call `openTitle`) and tests that host drift should always reach `_disposeLibrary` / explicit teardown; if a test fails before teardown, `flutter test` can hang waiting on drift's pending stream-close timer, so iterate with `--plain-name` and keep cleanup at the end.
- M11.1 Continue watching opt-in: `continueWatchingFor` ignores unfinished shows unless `progressSeason` is set (untracked shows still surface in Coming soon or title page). `startContinueWatching` sets progress to the next missing season at episode 0; `stopContinueWatching` clears progress without touching watched seasons. Title page Seasons section has Track/Stop tracking; Up Next renders Continue watching as a compact horizontal card shelf with an X stop button per tracked show.
- M11 Up Next: schema v2 adds `releaseDate`, `nextEpisode`, `lastEpisode`, `showStatus`, `watchSoonRank`, `progressSeason`, `progressEpisode`, `metadataRefreshedAt` to `Entries` (migration `from < 2` in `app_database.dart`, covered by a raw v1→v2 file test). Pure logic lives in `lib/domain/up_next.dart` (`continueWatchingFor`, `advanceContinueWatching`, `buildContinueWatching`, `watchSoonEntries`, `buildComingSoon`, `upNextDateLabel`, `comingSoonBucket`); episode snapshots live in `EpisodeInfo` and release dates resolve regional `release_dates` (type 3/4 preferred) with TMDB primary fallback. `LibraryActions` owns queue mutations (`pinWatchSoon` max 3, `unpinWatchSoon`, `reorderWatchSoon`, `_compactWatchSoon`, `markWatchedEntry`) and clears `watchSoonRank` whenever status leaves `want`. `EnrichmentService.refreshUpNext` refreshes stale watchlisted/watched-TV metadata silently (12h default, `force` for pull-to-refresh); `UpNextScreen` is the `/watchlist` tab body, `/watchlist/all` is the full watchlist grid (with per-tile pin buttons), and `TonightPicker` is shared there. `tonight_pick.dart` gives watch-soon entries a large score bonus and reason prefix `From your Watch soon queue`. Search result tiles add Watched/Watchlist directly without watching DB streams (keeps existing no-DB search tests green); title page has Add to Watch soon and next-episode/release date card.
- M5 time machine: `lib/domain/time_machine.dart` (`buildTimeEras`, pure, unit-tested) builds childhood/teens/twenties/later decades from birth year; `lib/domain/profile_options.dart` holds language/country options. `TimeMachineService` (`lib/data/time_machine_service.dart`) fetches per-era best-known movies + TV via discover date ranges sorted by vote count plus favourite-genre picks, merges/dedupes, caches through `TmdbRepository`. `TimeMachineScreen` (`lib/features/onboarding/time_machine_screen.dart`) saves the profile on continue, then toggles titles immediately through `LibraryActions.markWatchedFromSummary` (watchYear/watchAge from era midpoint, `source: 'onboarding'`), persists `OnboardingState.selectedByEra`/`eraIndex` after each tap and on navigation, locks titles already watched before onboarding, restores/removes entries on untap, marks completed/skipped and triggers enrichment before `context.go('/for-you')`. Router redirects signed-in users with `onboarding.needsAttention` to `/onboarding/time-machine` (settings are listened lazily once signed in so the token screen stays DB-free). `MeScreen` has a Time Machine card (`me-time-machine`) to start/continue/reopen onboarding. `triggerEnrichment` now takes `WidgetRef`.
- M12 (replaced in M13) used a GCP OAuth client ID and direct Drive REST backup; removed because the user chose Android Auto Backup (no Google Cloud project).
- M13 Android Auto Backup: `android/app/src/main/AndroidManifest.xml` sets `android:allowBackup="true"`, `android:fullBackupContent="@xml/backup_rules"`, and `android:dataExtractionRules="@xml/data_extraction_rules"`. `res/xml/backup_rules.xml` (Android 11 and lower) and `res/xml/data_extraction_rules.xml` (Android 12+ cloud + device transfer) include only `domain="root" path="app_flutter"` (Drift `reelback.sqlite` lives there via path_provider); include-only backup rules keep `sharedpref`/`flutter_secure_storage` (TMDB token) and everything else out of the backup. Android keeps only the latest backup per app (25 MB quota) and restores it across uninstall/reinstall and device setup; `test/android_backup_config_test.dart` locks the manifest/rules and `test/backup_screen_test.dart` checks the Backup UI explains Android backup + local JSON. `BackupScreen` no longer has direct Drive UI; `google_sign_in` and `lib/data/drive/` + `lib/state/drive_backup.dart` were removed, while `BackupService.encodeData` stays.
- M13 cache split: TMDB payloads moved from main `AppDatabase` to `MetadataCacheDatabase` (`lib/data/db/metadata_cache_database.dart`, `tmdb_cache.sqlite` in `getApplicationCacheDirectory()`), exposed as `metadataCacheDatabaseProvider`; `TmdbRepository` now takes `cacheDb`. Main `AppDatabase` schema v3 removes `metadata_cache`; its `from < 3` migration drops the table and runs `VACUUM` once to shrink the old 369 MB library DB to ~3 MB. The cache lives under `cache/`, outside the backed-up `app_flutter` path. `test/database_migration_and_scale_test.dart` covers v1→v3 and verifies the v2→v3 compaction; on-device local and GMS transport backups both include only `app_flutter/reelback.sqlite`. GMS caches a per-package `Dolly.QuotaBlacklist` for 7 days after a quota failure even across `bmgr wipe`/process restart, so avoid testing oversized backups; Reelback is confirmed in `dumpsys backup` "Ever backed up".
