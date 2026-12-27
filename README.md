# Reelback

*Every movie and show you've ever watched, in one place.*

Reelback is a private, offline-first Android app built with Flutter, Riverpod, `go_router`, and Drift/SQLite. There is no backend and no Reelback account — all of your ratings, watch history, notes, lists, and taste weights live directly on your phone. Network calls go to the [TMDB API v3](https://developer.themoviedb.org/docs), [Google Drive](https://developers.google.com/drive) only if you choose to connect your own Google account, and YouTube links you choose to open.

## Features

- **Time Machine onboarding** — set your birth year, languages, favorite genres, and country, then tap through era-by-era poster grids (skippable and resumable).
- **For You feed** — full-screen vertical discovery feed with swipe/button actions (*Watched*, *Not seen*, *Want to watch*, *Not interested*), double-tap *Watched + loved*, undo, haptics, non-blocking quick rating & "when?" panel, and TV season selection. Powered by a local guessing engine that learns your genre, decade, and language weights.
- **Library** — poster grid & list views with pinch-to-resize density, instant search, combinable filters, saved filter presets, multi-select bulk edit, and manual TMDB search.
- **Title page** — parallax backdrop, hero poster, cast, trailer link, streaming providers (powered by JustWatch via TMDB), rating, notes, watch year/age, rewatch count, TV season checklist, and collection progress.
- **Up Next hub** — Continue watching with one-tap next-episode progress, a three-title Watch soon queue (drag to reorder), a personal Coming soon release radar, and Tonight's Pick (which prefers your queue). Your full watchlist is one tap away, and you can add any movie or show by hand straight from search with Watched or Watchlist buttons.
- **My Life in Movies** — chronological timeline grouped by year and age.
- **Taste DNA** — total hours watched, top genres/actors/directors/decades/languages with charts and a shareable image card.
- **Unfinished Business** — missing collection sequels and unwatched TV seasons.
- **CSV Import** — import IMDb (`ratings.csv` / `watchlist.csv`), Letterboxd (`watched.csv` / `ratings.csv` / `diary.csv`), and Netflix (`ViewingActivity.csv`) exports with TMDB matching and duplicate protection.
- **Google Drive & JSON Backup** — connect your own Google Drive and save the latest backup automatically (or on demand) to a `Reelback` folder, then restore it on this or a new phone with merge or replace. You can also export/import a local JSON file. The TMDB token and Google OAuth data are never included in backups.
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

To back up your watch history itself, open **Me → Backup** and either connect **Google Drive** or use **Export backup** to save a local JSON file. You can restore either one on the same or a new phone using **Merge** (keeps newer local changes) or **Replace**.

### Google Drive backup setup

Google Drive backup is built in, but Google requires each app to have its own OAuth client ID. Reelback has no shared backend, so the ID belongs to a free Google Cloud project you control:

1. Open [Google Cloud Console](https://console.cloud.google.com/) and create (or pick) a project.
2. Enable the **Google Drive API** for that project.
3. Configure the OAuth consent screen as **External** and add your own Google account as a test user (while the app is in Testing).
4. Under **Credentials**, create an **OAuth client ID → Web application**. Copy its client ID.
5. Also create an **OAuth client ID → Android** with package name `com.reelback.app` and the SHA-1 of the signing key that installed the app. The release keystore used by this build has SHA-1 `BE:CB:AB:10:7A:33:FB:57:E5:42:D1:24:32:FD:91:99:6B:6A:25:29` (the debug keystore is `9D:CB:19:F6:E2:A6:DB:EF:52:7E:A6:6A:74:CF:80:E4:89:73:6A:60`).
6. In Reelback, open **Me → Backup → Google Drive**, paste the **Web application** client ID, and tap **Connect Google Drive**.

To bake the client ID into your own build instead of pasting it on the phone:

```bash
flutter build apk --release --dart-define=GOOGLE_OAUTH_CLIENT_ID=your-id.apps.googleusercontent.com
```

A client ID saved in the app takes precedence over the compile-time value. The app requests only the `drive.file` scope, so Reelback can see and manage only files it creates — never the rest of your Drive. The backup is a visible `Reelback` folder containing `reelback-backup.json`; each overwrite keeps a previous revision in Drive's version history. Auto backup only starts after this device has made its first backup (or restored once) and never silently overwrites a newer Drive backup from another device.

## Credits

This product uses the TMDB API but is not endorsed or certified by TMDB. Streaming provider availability data is provided by JustWatch via TMDB.
