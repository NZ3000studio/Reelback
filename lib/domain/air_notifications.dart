import 'models.dart';
import 'up_next.dart';

/// The local notification time of day (local time) for air-date reminders.
const int airNotificationHour = 9;

enum AirNotificationKind { episode, release }

/// One upcoming air-date reminder derived from the library.
class AirNotificationPlan {
  const AirNotificationPlan({
    required this.id,
    required this.entryKey,
    required this.kind,
    required this.mediaType,
    required this.tmdbId,
    required this.title,
    required this.body,
    required this.date,
  });

  final int id;
  final String entryKey;
  final AirNotificationKind kind;
  final MediaType mediaType;
  final int tmdbId;
  final String title;
  final String body;

  /// Local calendar day of the episode air date / release date.
  final DateTime date;

  String get payload => entryKey;
}

/// Stable, collision-resistant notification id for one entry and kind.
int airNotificationId(LibraryEntry entry, AirNotificationKind kind) {
  final media = entry.mediaType == MediaType.tv ? 1 : 0;
  final kindCode = kind == AirNotificationKind.episode ? 1 : 2;
  // Keep ids within Android's 32-bit notification id range.
  return (entry.tmdbId.abs() % 10000000) * 10 + media * 2 + kindCode;
}

/// When a planned reminder should fire, or null when its date is already past
/// (or its morning reminder time has already passed today).
DateTime? airNotificationTrigger(AirNotificationPlan plan, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final scheduled = DateTime(
    plan.date.year,
    plan.date.month,
    plan.date.day,
    airNotificationHour,
  );
  if (!scheduled.isAfter(current)) return null;
  return scheduled;
}

/// Builds reminder plans for:
/// - tracked TV shows waiting for their next episode/season, and
/// - watchlisted titles whose release date (or TV next episode) is known.
///
/// Past dates are omitted, so syncing always replaces stale reminders with the
/// current upcoming ones.
List<AirNotificationPlan> buildAirNotificationPlans(
  Iterable<LibraryEntry> entries, {
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final today = upNextDay(current);
  final plans = <AirNotificationPlan>[];

  for (final entry in entries) {
    AirNotificationPlan? plan;

    if (entry.mediaType == MediaType.tv &&
        entry.status == EntryStatus.watched) {
      final item = continueWatchingFor(entry, now: today);
      if (item != null) {
        final date = parseUpNextDate(item.nextAirDate);
        if (date != null && !date.isBefore(today)) {
          final next = item.nextEpisode;
          final code = next?.codeLabel;
          final episodeName = next?.name.trim() ?? '';
          final seasonOnly = item.season != null
              ? 'Season ${item.season!.number}'
              : null;
          final String body;
          if (episodeName.isNotEmpty && code != null) {
            body = '$code · $episodeName';
          } else if (code != null) {
            body = '$code is ready in Up Next';
          } else if (seasonOnly != null) {
            body = '$seasonOnly premieres today';
          } else {
            body = 'A new episode is on your Continue watching shelf';
          }
          plan = AirNotificationPlan(
            id: airNotificationId(entry, AirNotificationKind.episode),
            entryKey: entry.key,
            kind: AirNotificationKind.episode,
            mediaType: entry.mediaType,
            tmdbId: entry.tmdbId,
            title: 'New episode today: ${entry.title}',
            body: body,
            date: date,
          );
        }
      }
    } else if (entry.status == EntryStatus.want) {
      if (entry.mediaType == MediaType.tv && entry.nextEpisode != null) {
        final next = entry.nextEpisode!;
        final date = parseUpNextDate(next.airDate);
        if (date != null && !date.isBefore(today)) {
          final isPremiere = next.seasonNumber == 1 && next.episodeNumber == 1;
          final episodeName = next.name.trim();
          plan = AirNotificationPlan(
            id: airNotificationId(entry, AirNotificationKind.episode),
            entryKey: entry.key,
            kind: AirNotificationKind.episode,
            mediaType: entry.mediaType,
            tmdbId: entry.tmdbId,
            title: isPremiere
                ? 'Series premiere today: ${entry.title}'
                : 'New episode today: ${entry.title}',
            body: episodeName.isEmpty
                ? next.codeLabel
                : '${next.codeLabel} · $episodeName',
            date: date,
          );
        }
      }
      if (plan == null) {
        final date = parseUpNextDate(entry.releaseDate);
        if (date != null && !date.isBefore(today)) {
          final isTv = entry.mediaType == MediaType.tv;
          plan = AirNotificationPlan(
            id: airNotificationId(entry, AirNotificationKind.release),
            entryKey: entry.key,
            kind: AirNotificationKind.release,
            mediaType: entry.mediaType,
            tmdbId: entry.tmdbId,
            title: isTv
                ? 'Series premiere today: ${entry.title}'
                : 'Released today: ${entry.title}',
            body: 'On your watchlist',
            date: date,
          );
        }
      }
    }

    if (plan != null) plans.add(plan);
  }

  plans.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    final byId = a.id.compareTo(b.id);
    if (byId != 0) return byId;
    return a.title.compareTo(b.title);
  });
  return plans;
}
