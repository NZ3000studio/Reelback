# ROLE
You are a senior Flutter engineer and a product designer with excellent taste. Build a complete, installable Android app (APK) called **Reelback**: "every movie and show you've ever watched, in one place". It is a personal app for one user, not for sale.

The bar is an app that feels like a premium store release, not a demo.

# HOW YOU WORK
1. Check the environment first (`flutter doctor`, Android SDK, Java). If something is missing, give me exact install steps for my OS and wait.
2. Write `PLAN.md` (architecture, screens, data model, milestones) and `AGENTS.md` (commands, conventions, decisions, current progress). Keep `AGENTS.md` updated so a new session can continue.
3. Build one milestone at a time. After each: `dart format .`, `flutter analyze` (zero issues), `flutter test`, then a git commit.
4. Add packages with `flutter pub add` so versions are real. If unsure about an API, read the package source or official docs. Never invent methods or endpoints.
5. No TODOs, placeholder screens, fake data or dead buttons in the finished app.
6. Never say something works unless you ran it. Tell me what you could not test.
7. Make sensible decisions yourself and record them. Ask me only if you are truly blocked.

# STACK
- Flutter (stable), Dart, Material 3, Android first
- Riverpod (state), go_router (navigation), drift/SQLite (local database)
- dio (network), cached_network_image, flutter_secure_storage
- No backend, no accounts, no paid services. My data lives on my phone.

# DATA SOURCE: TMDB API v3 (free for non-commercial use)
- On first launch, ask me to paste my TMDB Read Access Token. Validate it, store it securely. Never hardcode or commit it.
- Use discover, trending, search, details, credits, recommendations, collections, find and watch providers.
- Handle HTTP 429 with backoff, paginate, debounce search, cache responses, and refresh cached metadata before it is 6 months old.
- About screen: TMDB logo and the text "This product uses the TMDB API but is not endorsed or certified by TMDB." Credit JustWatch wherever streaming providers appear.

# FEATURES

## 1. Onboarding: "Time Machine"
Ask birth year, languages, favorite genres and country. Then show poster grids era by era (childhood, teens, twenties, and so on) with the best-known titles of those years. I tap everything I've seen. A live counter grows. Skippable and resumable.

## 2. For You: "Did you watch this?" (the heart of the app)
Full-screen vertical feed like TikTok/Reels, movies and TV mixed. Each card: full-bleed poster or backdrop, title, year, genres, cast, a one-line reason ("Because you watched Shrek").
- Swipe up/down: move through the feed
- Big buttons: **Watched**, **Not seen**, **Want to watch**, **Not interested**
- Swipe right = Watched, swipe left = Not seen
- Double tap = Watched + loved
- After Watched: optional quick rating and "when?" (year, my age, or "no idea"). It must never block the feed.
- Undo for the last action. Haptics on every action.
- For TV: whole show, or choose seasons.

**Guessing engine** (local, no AI service). Score each candidate by the chance that I have already seen it:
- popularity and vote count
- release year compared with my age at the time
- my languages and country
- same collection or franchise as something I watched (strongest signal)
- shared director, cast, genre, and TMDB recommendations of my watched titles
- learn from my answers: raise or lower genre, decade and language weights

Never show a title I already answered. Mix in about 10% wildcards. Preload the next 5 cards so there is no spinner. Put the scoring in a pure Dart class with unit tests.

## 3. Library: everything I've watched
- Poster grid and list views, with pinch to change grid density
- Instant search
- Combinable filters in a bottom sheet: movie/TV, genre, decade, release year, when watched, my rating, loved, language, runtime, actor, director, streaming service
- Sort by date added, date watched, release date, my rating, title, runtime
- Active filters as removable chips, live result count, saved filter presets
- Long press for multi-select and bulk edit
- Manual "add" through TMDB search

## 4. Title page
Backdrop parallax, hero animation from the poster, cast, trailer link, where to watch, my rating, notes, watch dates, rewatch count, season checklist for TV, and "complete the collection".

## 5. Extras
- **My Life in Movies**: a timeline by age and year
- **Taste DNA**: total hours, top genres, actors, directors, decades, with charts and a shareable image card
- **Watchlist** with **Tonight's Pick**: choose a mood and available time, get one suggestion
- **Unfinished business**: missing sequels and unwatched seasons
- **Import**: IMDb and Letterboxd CSV, Netflix viewing history CSV. Match through TMDB, show uncertain matches for me to confirm, never duplicate.
- **Backup**: export and import everything as JSON. This is required.

# DESIGN (take this very seriously)
- Dark cinematic theme by default, true-black option, light theme too
- Artwork is the hero; UI stays quiet. One warm accent color plus subtle colors taken from each poster.
- One type scale, an 8dp spacing grid, consistent corner radius, defined in a single theme file
- Smooth 60fps: spring animations, hero transitions, skeleton loaders
- Designed empty, error and offline states
- Touch targets at least 48dp, readable contrast, safe areas, large font support, RTL-safe layouts
- Bottom navigation: For You, Library, Watchlist, Me

# MILESTONES
1. Setup, theme, navigation, token screen. **Build a debug APK now** to prove the toolchain works.
2. Database, TMDB client, search, title page, mark as watched
3. For You feed and guessing engine
4. Library with all filters
5. Onboarding
6. Extras, import, backup
7. Polish pass on every screen, app icon, splash, release APK

# DONE MEANS
- `flutter build apk --release` succeeds; give me the APK path and how to install it
- Release build is signed with a keystore you help me create. Keep it out of git and remind me to back it up, so updates install over the old app without losing data.
- Internet permission is in the main Android manifest
- Library stays smooth with 3,000 titles
- Data survives app restarts and updates (tested database migrations)
- README explains setup, the TMDB token, building and backup

Start now with the environment check and `PLAN.md`, then continue through the milestones.
