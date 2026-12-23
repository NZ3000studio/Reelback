# Reelback — Build Plan

Reelback is a private, offline-first Flutter app for Android: "every movie and show you've ever watched, in one place".
No backend, no accounts. All user data lives in a local SQLite database on the phone; the only network calls go to the
TMDB API v3 (and the YouTube link the user chooses to open).

## 1. Architecture

```
lib/
  main.dart                 bootstrap: DB, secure storage, ProviderScope, ReelbackApp
  app.dart                  MaterialApp.router + themes + router
  core/
    theme/                  single theme file (colors, type scale, spacing, radii, component themes)
    widgets/                shared UI: poster image, skeletons, empty/error states, rating bar, chips
    utils/                  formatting, date helpers, CSV parsing helpers
  domain/
    models.dart             plain Dart models: media types, statuses, entries, filters, profile, presets
    guessing_engine.dart    pure Dart scoring + learning + queue ordering with wildcards
    taste.dart              pure Dart Taste DNA aggregations (hours, top genres/actors/directors/decades)
    tonight_pick.dart       pure Dart mood/time matching for Tonight's Pick
    unfinished.dart         pure Dart missing-sequel / unwatched-season logic
    import_parsers.dart     pure Dart CSV parsers (IMDb, Letterboxd, Netflix)
  data/
    db/app_database.dart    drift database: tables, queries, migrations
    tmdb/tmdb_client.dart   dio wrapper: auth, 429 exponential backoff, timeouts
    tmdb/tmdb_models.dart   TMDB v3 response models
    tmdb/tmdb_repository.dart  cached repository (drift metadata_cache, 6-month TTL, stale fallback)
    library_repository.dart entry CRUD, filters -> drift queries, presets, bulk edits
    settings_repository.dart key/value settings + taste weights + onboarding progress
    backup_service.dart     JSON export/import
    import_service.dart     CSV -> TMDB matching (find / search) -> confirm -> import
    enrichment_service.dart background metadata enrichment for entries
    feed_service.dart       builds candidate pool, applies guessing engine, prefetches next 5
  state/
    providers.dart          Riverpod providers (DB, repos, settings, library, feed, theme, etc.)
  features/
    onboarding/             token screen, Time Machine onboarding
    shell/                  bottom-nav shell (For You, Library, Watchlist, Me)
    feed/                   For You vertical feed + quick after-watched panel
    library/                library grid/list, filters, presets, bulk edit, add via TMDB search
    title/                  title page (parallax, cast, trailer, providers, rating, notes, seasons, collection)
    watchlist/              watchlist + Tonight's Pick
    me/                     hub, My Life in Movies, Taste DNA, Unfinished Business, Import, Backup, Settings, About
  router/app_router.dart    go_router configuration
```

State management: **Riverpod 3** (`Notifier` / `AsyncNotifier` / `Provider`), no codegen.
Navigation: **go_router 18**, `StatefulShellRoute.indexedStack` for the 4 bottom-nav tabs.
Database: **drift 2.36** over SQLite (bundled via `sqlite3` v3 native assets); `drift_flutter` opens the file.
Network: **dio 5** with a retry loop for HTTP 429 (honours `Retry-After`, exponential backoff) and a cache layer in drift.
Secure storage: **flutter_secure_storage 11** for the TMDB Read Access Token only. The token is never in the repo,
never in logs, never in backups.

### Offline and caching
- `metadata_cache(key, payload, fetched_at)`: every TMDB response is stored as JSON under a stable key.
  Details/credits/recommendations/collections/providers/genres/configuration refresh when older than **180 days**.
  Discover/search/trending lists are cached for 24 hours. If a refresh fails (offline), stale cached data is served.
- Entries store a denormalised snapshot (title, poster, year, genres, director, cast, collection, providers, seasons)
  so Library, Watchlist, Timeline, Taste DNA and the title page header all work fully offline. A background
  `EnrichmentService` fills snapshots for entries added from lists (onboarding, import) with bounded concurrency.
- Images use `cached_network_image` (disk cache) with graceful placeholder/error fallbacks.

### Guessing engine (pure Dart, `domain/guessing_engine.dart`)
- Signals: popularity (log), vote count (log), release year vs. user's age at release, user languages, country,
  franchise/collection overlap with watched titles (strongest), shared director, shared cast, genre affinity,
  "recommended because of watched title", and learned adjustments.
- Learned weights: genre, decade and original-language weights updated on every answer
  (watched/loved/want = positive, not seen/not interested = negative; watched+loved strongest). Stored as JSON in settings.
- Queue building: exclude every title that already has an entry (any answer), dedupe, score, then mix ~10% wildcards
  drawn from low-scored unseen candidates. Random seed injectable for tests.
- Feed prefetches details for the next 5 cards.

## 2. Screens

| Route | Screen | Notes |
| --- | --- | --- |
| `/token` | Token onboarding | Paste TMDB Read Access Token, validate against `/configuration`, save in secure storage. First launch only. Also reachable from Settings to replace an invalid token. |
| `/` (shell) | For You | Full-screen vertical feed, swipe up/down, swipe right/left, double-tap loved, 4 big buttons, undo, haptics, non-blocking quick rating / when panel, TV season chips. |
| `/library` | Library | Grid/list, pinch density, instant search, combinable filter sheet, active chips, result count, presets, multi-select bulk edit, add via TMDB search. |
| `/watchlist` | Watchlist | Want-to-watch grid + Tonight's Pick (mood + available time). |
| `/me` | Me | Profile summary, links to extras, settings, about. |
| `/title/:type/:id` | Title page | Parallax backdrop, hero poster, cast, trailer, JustWatch providers, rating, notes, watch year/age, rewatch count, TV season checklist, complete the collection, recommendations. |
| `/onboarding/time-machine` | Time Machine | Birth year, languages, favorite genres, country -> era poster grids, tap what you've seen, live counter, skippable + resumable. |
| `/me/life` | My Life in Movies | Timeline by age/year with poster rows. |
| `/me/taste` | Taste DNA | Hours, top genres/actors/directors/decades, charts, shareable image card. |
| `/me/unfinished` | Unfinished Business | Missing sequels and unwatched seasons. |
| `/me/import` | Import | IMDb / Letterboxd / Netflix CSV, review/confirm uncertain matches, dedupe. |
| `/me/backup` | Backup | Export JSON (share/save) and import JSON (merge/replace). |
| `/me/settings` | Settings | Profile (birth year, languages, genres, country), theme, grid density, refresh metadata, rerun onboarding, clear library, replace token. |
| `/me/about` | About | TMDB logo + required attribution, JustWatch credit, privacy note. |

## 3. Data model (drift)

- `entries`
  - `id` PK autoincrement
  - `tmdbId` int, `mediaType` text (`movie` | `tv`), unique(`tmdbId`, `mediaType`)
  - `status` text: `watched` | `want` | `notSeen` | `notInterested`
  - snapshot: `title`, `originalTitle`, `posterPath`, `backdropPath`, `releaseYear`, `overview`,
    `genres` (JSON list of names), `genreIds` (JSON list of ints), `originalLanguage`, `runtime` (min; per-episode for TV),
    `seasons` (JSON list `{n, name, episodes, airDate}`), `collectionId`, `collectionName`, `collectionPosterPath`,
    `director`, `cast` (JSON list of top 8 names), `providers` (JSON list `{id, name}`), `enriched` bool
  - user data: `rating` (0.5..5.0 nullable), `loved` bool, `notes`, `watchYear` int?, `watchAge` int?,
    `rewatchCount` int default 0, `watchedSeasons` (JSON list of ints, null/empty = whole show), `source` text,
    `addedAt` datetime, `updatedAt` datetime
- `metadata_cache`: `key` PK text, `payload` text (JSON), `fetchedAt` datetime
- `settings`: `key` PK text, `value` text (JSON)
- `filter_presets`: `id` PK autoincrement, `name`, `filterJson`, `createdAt`

User profile / preferences stored in `settings`:
`profile` `{birthYear, languageCodes, favoriteGenreIds, favoriteGenreNames, countryCode}`,
`onboarding` `{timeMachineStarted, completed, eraIndex, selectedByEra}`,
`tasteWeights` `{genres, decades, languages, answers}`,
`themeMode` (`dark` default | `black` | `light`), `gridDensity` (target columns on phone, 2..6 default 3),
`tmdbConfig` (image base URLs), `schema` backup version.

## 4. Design system (`core/theme/app_theme.dart`)

- One warm accent: amber `#F2A65A` (ember). Dark cinematic default (`#0E0F12` surfaces), true-black option (`#000000`),
  light theme. Colors are all defined in one file; poster-derived subtle tint used only as a low-alpha overlay accent.
- 8dp spacing grid (`AppSpacing.xs=4, sm=8, md=16, lg=24, xl=32`), radii (`sm=10, md=16, lg=24, pill=999`),
  one type scale (display / headline / title / body / label), Material 3 `ColorScheme` from seed + overrides.
- 48dp minimum touch targets, safe areas, RTL-safe layouts (start/end, no hard-coded left/right), large text via textScaler.
- Empty, error, offline and skeleton loading states are shared widgets and used everywhere.
- Motion: hero poster transitions, page transitions, spring-like curves, skeleton shimmer; feed uses PageView physics.

## 5. Milestones

1. **Setup** — project, deps, theme, router, token screen, Android config, INTERNET permission, debug APK build, PLAN/AGENTS, git.
2. **Database + TMDB** — drift schema, TMDB client with backoff, cached repository, manual search, title page, mark watched, enrichment.
3. **For You** — candidate pool, guessing engine + unit tests, feed UI with gestures/undo/haptics/quick panel, prefetch 5.
4. **Library** — grid/list, pinch density, instant search, combinable filters, chips, presets, bulk edit, add via search.
5. **Onboarding** — Time Machine setup + era grids + live counter + resume/skip.
6. **Extras** — My Life in Movies, Taste DNA + share image, Watchlist + Tonight's Pick, Unfinished Business, Import, Backup.
7. **Polish/Release** — app icon, splash, empty/error polish, 3000-title stress test, migration test, signing keystore, release APK, README.

Each milestone: `dart format .`, `flutter analyze` (0 issues), `flutter test`, git commit.

## 6. Decisions

- UI language: English; TMDB metadata requested with `language=en-US`. Layouts are RTL-safe regardless.
- Manual TMDB add is inside Library ("Add title" -> TMDB search); marking any status is possible from title page.
- "Answered" = any entry row regardless of status; feed never shows those again.
- Onboarding era taps store an approximate `watchAge` (era midpoint) so the timeline is meaningful; user can edit on title page.
- TV "Watched" defaults to whole show; the non-blocking after-panel lets the user refine to specific seasons.
- Backup excludes the TMDB token (stored only in secure storage). Backup import offers Merge (default) or Replace.
- Runtime for TV is per-episode; watched-hours maths uses episode runtime × watched episode count.
- Import matches: IMDb `Const` via `/find` first, otherwise `/search`; exact title+year auto-matches, everything else waits for user confirmation.
- Android release signing uses `android/key.properties` + keystore outside git (created in Milestone 7).
