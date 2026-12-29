# Reelback

*Every movie and show you've ever watched, in one place.*

Reelback is a private, offline-first Android app built with Flutter, Riverpod, `go_router`, and Drift/SQLite. There is no backend and no Reelback account — all of your ratings, watch history, notes, lists, and taste weights live directly on your phone. The app's own network calls go to the [TMDB API v3](https://developer.themoviedb.org/docs) (plus YouTube links you choose to open); Android may also back up the app's data through the phone's system Google backup.

## Features

- **Time Machine onboarding** — set your birth year, languages, favorite genres, and country, then tap through era-by-era poster grids (skippable and resumable).
- **For You feed** — full-screen vertical discovery feed with swipe/button actions (*Watched*, *Not seen*, *Want to watch*, *Not interested*), double-tap *Watched + loved*, undo, haptics, non-blocking quick rating & "when?" panel, and TV season selection. Wildcards mix in famous, highly rated titles from a random genre outside your usual favourites. When a batch runs dry it automatically searches a few deeper batches before showing the empty state. Powered by a local guessing engine that learns your genre, decade, and language weights.
- **Recommended for you** — a browsable “Because you loved…” page built from TMDB recommendations for your watched titles, starting with loved and highly rated favourites and falling back to any watched title, similar titles, and genre picks when recommendations run thin. Fresh picks are deduped against your library, each row adds to your watchlist in one tap, and you can pull to refresh or reload from TMDB. It stays separate from the For You swipe feed and opens from the For You top bar or Me.
- **Library** — poster grid & list views with pinch-to-resize density, instant search, combinable filters, saved filter presets, multi-select bulk edit, and manual TMDB search.
- **Title page** — parallax backdrop, hero poster, cast, trailer link, streaming providers (powered by JustWatch via TMDB), rating, notes, watch year/age, rewatch count, expandable TV seasons with episode-by-episode checklists, whole-season/show toggles, and collection progress.
- **Up Next hub** — Continue watching with exact next-unwatched-episode progress (first gaps across partially watched seasons), one-tap episode marking, a three-title Watch soon queue (drag to reorder), a personal Coming soon release radar, and Tonight's Pick (which prefers your queue). Your full watchlist is one tap away, and you can add any movie or show by hand straight from search with Watched or Watchlist buttons.
- **Air-date reminders** — optional local notifications (one at 9:00 AM on the date) for a tracked show's next episode and a watchlisted title's release date; toggle from the bell in Up Next or Settings → Notifications, with permission requested only when you turn them on. Tapping a reminder opens that title inside Reelback, even from a cold launch.
- **My Life in Movies** — chronological timeline grouped by year and age.
- **Taste DNA** — total hours watched, top genres/actors/directors/decades/languages with charts and a shareable image card.
- **Unfinished Business** — missing collection sequels and unwatched TV seasons.
- **Custom lists** — make personal lists like “Halloween” or “Top 100”, add titles from any title page or your library, drag to reorder, and see movie/episode-aware progress at a glance.
- **Home screen widget** — add the Reelback widget from your launcher to see your next episode, Tonight’s Pick, a random watchlist title, or what’s coming soon. Resize it freely from a compact 2×1 tile up to larger sizes; Auto layout adapts typography, icon spacing and details to the space, or pick Compact/Standard mode. Each widget has its own mode (plus Smart mode that falls back through the queue), appearance (Dark, True black, Light), and toggles for the app icon and details line; reconfigure it any time by dragging it onto the edit control. Tapping a suggestion deep-links to that title, or to the relevant Reelback tab when there is nothing to show.
- **CSV Import** — import IMDb (`ratings.csv` / `watchlist.csv`), Letterboxd (`watched.csv` / `ratings.csv` / `diary.csv`), and Netflix (`ViewingActivity.csv`) exports with TMDB matching and duplicate protection.
- **Automatic Google backup & JSON Backup** — Reelback participates in Android Auto Backup, so Android saves your library, custom lists, profile, settings, and filter presets to the Google account configured for device backup and restores them automatically on reinstall or a new phone (no Google Cloud project or Reelback account needed). You can also export/import a local JSON file with merge or replace. The TMDB token is kept in secure storage and is never included in backups.
- **Themes** — Cinema dark (default), True black, and Light, with RTL-safe layouts.

## First-launch TMDB token

1. Create a free account at [themoviedb.org](https://www.themoviedb.org/).
2. Open **Settings → API** and copy your **API Read Access Token** (v4 auth bearer token).
3. Paste it into Reelback on first launch. Reelback validates it against `/configuration` and stores it only in Android's encrypted `flutter_secure_storage`.

You can replace the token at any time from **Me → Settings**.

> Never hardcode or commit your TMDB token to git.

## Building from source

### Prerequisites
- Flutter stable (3.44.x+) with Dart 3.12+
- JDK 17
- Android SDK (platform 35/36, build-tools 35/36, minSdk 24)

### Commands

```bash
flutter pub get
dart format .
flutter analyze
flutter test
```

Regenerate Drift code after editing database tables:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

Build APKs:

```bash
flutter build apk --debug
flutter build apk --release
```

The signed release APK is written to:

```text
build/app/outputs/flutter-apk/app-release.apk
```

### Installing on Android

With USB debugging enabled:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Or copy `app-release.apk` to your phone and open it to install (allow "Install unknown apps" for your file manager if prompted).

## Release signing & backups

Release builds read signing credentials from `android/key.properties` (pointing to `android/reelback-release.jks`). Both files are gitignored so secrets never enter version control.

**Important:** back up both `android/reelback-release.jks` and `android/key.properties` somewhere safe (e.g. a password manager or encrypted drive). Android only allows updating an installed app without losing data if the new APK is signed with the **same keystore**.

To back up your watch history itself, open **Me → Backup**. Reelback participates in Android Auto Backup: Android saves the SQLite library, custom lists, profile, settings, and saved filters to the Google account configured for device backup in **Settings → Google → Backup** (usually nightly while the phone is idle and on Wi-Fi). When you reinstall the app or set up a new phone with the same account, Android restores the data automatically before Reelback opens — no Google Cloud project or Reelback account is needed.

Auto Backup keeps only the most recent backup per app (up to 25 MB). The TMDB token stays in Android secure storage, is excluded from backups, and must be pasted again on a new phone. Cached TMDB metadata is stored separately in the app cache and isn’t backed up — it is downloaded again when needed. You can still use **Export backup** to save a local JSON file and restore it with **Merge** (keeps newer local changes) or **Replace**. If you uninstall Reelback, keep the same Google backup account enabled so the reinstall can restore it.

## Credits

This product uses the TMDB API but is not endorsed or certified by TMDB. Streaming provider availability data is provided by JustWatch via TMDB.
