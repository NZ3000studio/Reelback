import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/tonight_pick.dart';
import '../../domain/up_next.dart';
import '../../state/library_actions.dart';
import '../../state/providers.dart';
import 'tonight_picker.dart';

/// Up Next hub: Tonight's Pick, Continue watching, the tiny Watch soon queue
/// and a personal Coming soon release radar.
class UpNextScreen extends ConsumerStatefulWidget {
  const UpNextScreen({super.key});

  @override
  ConsumerState<UpNextScreen> createState() => _UpNextScreenState();
}

class _UpNextScreenState extends ConsumerState<UpNextScreen> {
  TonightMood _mood = TonightMood.any;
  int _availableMinutes = 90;
  TonightSuggestion? _suggestion;
  final Set<String> _excluded = <String>{};

  @override
  void initState() {
    super.initState();
    // Offline-first: cached metadata paints immediately, then refresh quietly.
    unawaited(refreshUpNextMetadata(ref));
  }

  void _pick(List<LibraryEntry> watchlist) {
    final suggestion = pickTonight(
      watchlist,
      mood: _mood,
      availableMinutes: _availableMinutes,
      excludeKeys: _excluded,
    );
    if (suggestion == null) {
      showAppSnackBar(
        context,
        'Add a title to your watchlist first — search or For You is a good place to start.',
      );
      return;
    }
    setState(() {
      _suggestion = suggestion;
      if (_excluded.length + 1 >= watchlist.length) {
        _excluded
          ..clear()
          ..add(suggestion.entry.key);
      } else {
        _excluded.add(suggestion.entry.key);
      }
    });
  }

  void _setMood(TonightMood mood) {
    if (_mood == mood) return;
    setState(() {
      _mood = mood;
      _suggestion = null;
      _excluded.clear();
    });
  }

  void _setMinutes(int minutes) {
    if (_availableMinutes == minutes) return;
    setState(() {
      _availableMinutes = minutes;
      _suggestion = null;
      _excluded.clear();
    });
  }

  Future<void> _refresh() async {
    final count = await refreshUpNextMetadata(ref, force: true);
    if (!mounted) return;
    showAppSnackBar(
      context,
      count > 0 ? 'Up Next refreshed from TMDB' : 'Up Next is up to date',
    );
  }

  Future<void> _advance(ContinueWatchingItem item) async {
    final updated = advanceContinueWatching(item.entry, now: DateTime.now());
    if (updated == null) return;
    HapticFeedback.lightImpact();
    await ref.read(libraryActionsProvider).updateEntry(updated);
    if (!mounted) return;
    final season = item.season?.number;
    final next = item.nextEpisodeNumber ?? item.watchedInSeason + 1;
    final message = season == null
        ? 'Marked watched'
        : item.watchedInSeason + 1 >= item.seasonEpisodeCount
        ? 'Season $season complete'
        : 'Marked S$season E$next watched';
    showAppSnackBar(context, message);
  }

  Future<void> _stopTracking(ContinueWatchingItem item) async {
    HapticFeedback.selectionClick();
    final updated = stopContinueWatching(item.entry, now: DateTime.now());
    await ref.read(libraryActionsProvider).updateEntry(updated);
    if (!mounted) return;
    showAppSnackBar(context, 'Stopped tracking “${item.entry.title}”');
  }

  Future<void> _markWatched(
    LibraryEntry entry, {
    List<int>? watchedSeasons,
    String? message,
  }) async {
    HapticFeedback.lightImpact();
    await ref
        .read(libraryActionsProvider)
        .markWatchedEntry(entry, watchedSeasons: watchedSeasons);
    if (!mounted) return;
    showAppSnackBar(context, message ?? 'Marked “${entry.title}” watched');
  }

  Future<void> _pin(LibraryEntry entry) async {
    final ok = await ref.read(libraryActionsProvider).pinWatchSoon(entry);
    if (!mounted) return;
    if (!ok) {
      showAppSnackBar(
        context,
        'Watch soon is full ($watchSoonLimit titles). Remove one first.',
      );
      return;
    }
    showAppSnackBar(context, 'Added to Watch soon');
  }

  Future<void> _unpin(LibraryEntry entry) async {
    await ref.read(libraryActionsProvider).unpinWatchSoon(entry);
    if (!mounted) return;
    showAppSnackBar(context, 'Removed from Watch soon');
  }

  Future<void> _reorderWatchSoon(
    List<LibraryEntry> watchSoon,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex == newIndex) return;
    final reordered = watchSoon.toList();
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    setState(() {});
    await ref.read(libraryActionsProvider).reorderWatchSoon(reordered);
  }

  Future<void> _watchTonight(ComingSoonItem item) async {
    final entry = item.entry;
    if (entry.mediaType == MediaType.movie) {
      await _markWatched(entry, message: 'Marked “${entry.title}” watched');
      return;
    }
    if (entry.status == EntryStatus.want) {
      HapticFeedback.lightImpact();
      final actions = ref.read(libraryActionsProvider);
      final marked = await actions.markWatchedEntry(
        entry,
        watchedSeasons: const <int>[],
      );
      final started =
          startContinueWatching(marked, now: DateTime.now()) ??
          marked.copyWith(
            progressSeason: 1,
            progressEpisode: 0,
            updatedAt: DateTime.now(),
          );
      await actions.updateEntry(started);
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Started “${entry.title}” — S1 E1 is on Continue watching',
      );
      return;
    }
    final updated = advanceContinueWatching(entry, now: DateTime.now());
    if (updated != null) {
      await ref.read(libraryActionsProvider).updateEntry(updated);
      if (!mounted) return;
      showAppSnackBar(context, 'Marked the next episode watched');
      return;
    }
    if (!mounted) return;
    openTitle(
      context,
      mediaType: entry.mediaType,
      tmdbId: entry.tmdbId,
      posterPath: entry.posterPath,
    );
  }

  void _openEntry(LibraryEntry entry) {
    openTitle(
      context,
      mediaType: entry.mediaType,
      tmdbId: entry.tmdbId,
      posterPath: entry.posterPath,
    );
  }

  Future<void> _toggleAirDateNotifications() async {
    final current =
        ref.read(appSettingsProvider).value?.airDateNotifications ?? false;
    final enable = !current;
    final ok = await setAirDateNotificationsEnabled(ref, enable);
    if (!mounted) return;
    if (!ok) {
      showAppSnackBar(
        context,
        'Notifications are blocked. Allow them for Reelback in Android Settings → Apps → Reelback → Notifications.',
      );
      return;
    }
    showAppSnackBar(
      context,
      enable
          ? 'Air-date reminders on · we’ll nudge you at 9:00 AM on the day.'
          : 'Air-date reminders off.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final entriesAsync = ref.watch(allEntriesProvider);
    final allEntries = entriesAsync.value ?? const <LibraryEntry>[];
    final notificationsOn =
        ref.watch(appSettingsProvider).value?.airDateNotifications ?? false;
    final watchlist = allEntries
        .where((entry) => entry.status == EntryStatus.want)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Up Next'),
        actions: <Widget>[
          IconButton(
            key: const Key('up-next-notifications'),
            tooltip: notificationsOn
                ? 'Air-date reminders on'
                : 'Air-date reminders off',
            onPressed: _toggleAirDateNotifications,
            icon: Icon(
              notificationsOn
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              color: notificationsOn ? tokens.accent : null,
            ),
          ),
          IconButton(
            key: const Key('up-next-add'),
            tooltip: 'Add a title by hand',
            onPressed: () => context.push('/search'),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(
          message: 'Could not read your library from this device.',
          onRetry: () => ref.invalidate(allEntriesProvider),
        ),
        data: (entries) {
          final continues = buildContinueWatching(entries);
          final watchSoon = watchSoonEntries(entries);
          final comingSoon = buildComingSoon(entries);
          final suggestions = watchSoonSuggestions(entries);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: TonightPicker(
                      mood: _mood,
                      minutes: _availableMinutes,
                      suggestion: _suggestion,
                      onMood: _setMood,
                      onMinutes: _setMinutes,
                      onPick: () => _pick(watchlist),
                      onOpen: _openEntry,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.lg,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'Continue watching',
                      subtitle: continues.isEmpty
                          ? 'Only shows you choose to follow appear here.'
                          : '${continues.length} ${continues.length == 1 ? 'show' : 'shows'} you are following · swipe sideways',
                    ),
                  ),
                ),
                if (continues.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _HubHint(
                        key: const Key('continue-watching-empty'),
                        icon: Icons.play_circle_outline_rounded,
                        message:
                            'No show tracked right now. Open a watched TV show in your library and tap Track next episode — only shows you follow appear here.',
                      ),
                    ),
                  )
                else
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: _continueItemHeight,
                      child: ListView.separated(
                        key: const Key('continue-watching-list'),
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.page,
                        ),
                        itemCount: continues.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final item = continues[index];
                          return SizedBox(
                            width: _continueItemWidth,
                            child: _ContinueCard(
                              key: Key('continue-item-${item.entry.key}'),
                              item: item,
                              onOpen: () => _openEntry(item.entry),
                              onAdvance: () => _advance(item),
                              onStop: () => _stopTracking(item),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.lg,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'Watch soon',
                      subtitle:
                          '${watchSoon.length} of $watchSoonLimit pinned · drag to reorder',
                      actionLabel: 'Watchlist (${watchlist.length})',
                      onAction: () => context.push('/watchlist/all'),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: watchSoon.isEmpty
                        ? _WatchSoonEmpty(
                            suggestions: suggestions,
                            hasWatchlist: watchlist.isNotEmpty,
                            onPin: _pin,
                            onAdd: () => context.push('/search'),
                          )
                        : SizedBox(
                            height: watchSoon.length * _watchSoonItemExtent,
                            child: ReorderableListView.builder(
                              key: const Key('watch-soon-list'),
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              buildDefaultDragHandles: false,
                              itemCount: watchSoon.length,
                              itemExtent: _watchSoonItemExtent,
                              onReorderItem: (oldIndex, newIndex) => unawaited(
                                _reorderWatchSoon(
                                  watchSoon,
                                  oldIndex,
                                  newIndex,
                                ),
                              ),
                              itemBuilder: (context, index) {
                                final entry = watchSoon[index];
                                return _WatchSoonTile(
                                  key: ValueKey('watch-soon-row-${entry.key}'),
                                  entry: entry,
                                  index: index,
                                  onOpen: () => _openEntry(entry),
                                  onWatched: () => _markWatched(entry),
                                  onRemove: () => _unpin(entry),
                                );
                              },
                            ),
                          ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.lg,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'Coming soon',
                      subtitle:
                          'Only titles you saved or watch · dates from TMDB can shift',
                    ),
                  ),
                ),
                if (comingSoon.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _HubHint(
                        key: const Key('coming-soon-empty'),
                        icon: Icons.event_available_rounded,
                        message:
                            'Nothing on your radar yet. Save an upcoming movie or mark a TV show watched to see release dates and next episodes here.',
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate(
                        _comingSoonChildren(comingSoon),
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.xl),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _comingSoonChildren(List<ComingSoonItem> items) {
    final children = <Widget>[];
    for (final bucket in ComingSoonBucket.values) {
      final group = items
          .where((item) => comingSoonBucket(item) == bucket)
          .toList(growable: false);
      if (group.isEmpty) continue;
      children.add(_BucketHeader(bucket: bucket, count: group.length));
      for (final item in group) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _ComingSoonCard(
              key: Key('coming-item-${item.kind.name}-${item.entry.key}'),
              item: item,
              bucket: bucket,
              onOpen: () => _openEntry(item.entry),
              onWatchTonight: () => _watchTonight(item),
              onPin: item.entry.status == EntryStatus.want
                  ? () => _pin(item.entry)
                  : null,
            ),
          ),
        );
      }
    }
    return children;
  }
}

const double _watchSoonItemExtent = 112;
const double _continueItemWidth = 320;
const double _continueItemHeight = 180;

class _HubHint extends StatelessWidget {
  const _HubHint({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: tokens.muted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: texts.bodySmall?.copyWith(color: tokens.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({
    super.key,
    required this.item,
    required this.onOpen,
    required this.onAdvance,
    required this.onStop,
  });

  final ContinueWatchingItem item;
  final VoidCallback onOpen;
  final VoidCallback onAdvance;
  final VoidCallback onStop;

  String _progressLine() {
    final entry = item.entry;
    if (item.caughtUp) {
      final next = item.nextEpisode;
      if (next != null) {
        return 'Caught up · Next: ${next.codeLabel}';
      }
      return 'Caught up';
    }
    final season = item.season;
    if (season == null) return entry.title;
    final next = item.nextEpisodeNumber;
    final code = next == null
        ? 'S${season.number}'
        : 'S${season.number} E$next';
    if (item.waiting) {
      if (item.watchedInSeason > 0) {
        return '$code · waiting · ${item.watchedInSeason} of ${season.episodeCount} watched';
      }
      return '$code · waiting for the next episode';
    }
    return '$code · ${item.watchedInSeason} of ${item.seasonEpisodeCount} watched';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final entry = item.entry;
    final dateLabel = item.nextAirDate != null
        ? upNextDateLabel(item.nextAirDate)
        : null;
    final datePrefix = item.caughtUp ? 'Next' : 'Next episode';
    final episodeName = item.episodeTitle;

    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 54,
            height: 81,
            child: PosterImage(
              posterPath: entry.posterPath,
              borderRadius: AppRadius.rSm,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: texts.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  _progressLine(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: texts.bodySmall?.copyWith(color: tokens.muted),
                ),
                if (episodeName != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    episodeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: texts.bodySmall?.copyWith(
                      color: context.scheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                ClipRRect(
                  borderRadius: AppRadius.rPill,
                  child: LinearProgressIndicator(
                    value: item.progressFraction,
                    minHeight: 5,
                    backgroundColor: tokens.outline.withValues(alpha: 0.5),
                    color: tokens.accent,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: item.canAdvance
                            ? FilledButton.tonalIcon(
                                key: Key('continue-advance-${entry.key}'),
                                onPressed: onAdvance,
                                icon: const Icon(Icons.check_rounded, size: 18),
                                label: Text(
                                  item.season != null &&
                                          item.nextEpisodeNumber != null
                                      ? 'Watched S${item.season!.number} E${item.nextEpisodeNumber}'
                                      : 'Mark next episode watched',
                                ),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, AppSpacing.touch),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                  tapTargetSize: MaterialTapTargetSize.padded,
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.background.withValues(
                                    alpha: 0.5,
                                  ),
                                  borderRadius: AppRadius.rPill,
                                  border: Border.all(color: tokens.outline),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Icon(
                                      Icons.schedule_rounded,
                                      size: 15,
                                      color: tokens.accent,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Flexible(
                                      child: Text(
                                        dateLabel != null
                                            ? '$datePrefix · $dateLabel'
                                            : '$datePrefix · ${upNextDateLabel(null, tba: 'date TBA')}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: texts.labelSmall?.copyWith(
                                          color: tokens.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                    ),
                    if (entry.progressSeason != null)
                      IconButton(
                        key: Key('continue-stop-${entry.key}'),
                        tooltip: 'Stop tracking',
                        onPressed: onStop,
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.touch,
                          minHeight: AppSpacing.touch,
                        ),
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: tokens.muted,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WatchSoonEmpty extends StatelessWidget {
  const _WatchSoonEmpty({
    required this.suggestions,
    required this.hasWatchlist,
    required this.onPin,
    required this.onAdd,
  });

  final List<LibraryEntry> suggestions;
  final bool hasWatchlist;
  final ValueChanged<LibraryEntry> onPin;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return AppCard(
      key: const Key('watch-soon-empty'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Pin up to $watchSoonLimit titles to keep them one tap away tonight. We never auto-fill this queue.',
            style: texts.bodySmall?.copyWith(color: tokens.muted),
          ),
          if (suggestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'FROM YOUR WATCHLIST',
              style: texts.labelSmall?.copyWith(
                color: tokens.muted,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                for (final entry in suggestions)
                  OutlinedButton.icon(
                    key: Key('watch-soon-suggest-${entry.key}'),
                    onPressed: () => onPin(entry),
                    icon: const Icon(Icons.push_pin_outlined, size: 18),
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 190),
                      child: Text(
                        entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
              ],
            ),
          ] else ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const Key('watch-soon-empty-add'),
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                hasWatchlist
                    ? 'Add a title to your watchlist'
                    : 'Add a title by hand',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WatchSoonTile extends StatelessWidget {
  const _WatchSoonTile({
    super.key,
    required this.entry,
    required this.index,
    required this.onOpen,
    required this.onWatched,
    required this.onRemove,
  });

  final LibraryEntry entry;
  final int index;
  final VoidCallback onOpen;
  final VoidCallback onWatched;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final meta = <String>[
      if (entry.releaseYear != null) '${entry.releaseYear}',
      if (entry.mediaType == MediaType.tv) 'TV',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: AppCard(
        key: Key('watch-soon-item-${entry.key}'),
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.xs,
          end: AppSpacing.xs,
        ),
        borderRadius: AppRadius.rMd,
        child: Row(
          children: <Widget>[
            ReorderableDragStartListener(
              index: index,
              child: SizedBox(
                width: 36,
                height: AppSpacing.touch,
                child: Icon(Icons.drag_indicator_rounded, color: tokens.muted),
              ),
            ),
            SizedBox(
              width: 47,
              height: 70,
              child: PosterImage(
                posterPath: entry.posterPath,
                borderRadius: AppRadius.rSm,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        '${index + 1}. ${entry.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texts.titleSmall,
                      ),
                      if (meta.isNotEmpty)
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: texts.labelSmall?.copyWith(
                            color: tokens.muted,
                          ),
                        ),
                      const SizedBox(height: 4),
                      FilledButton.tonalIcon(
                        key: Key('watch-soon-watched-${entry.key}'),
                        onPressed: onWatched,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text('Watched'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, AppSpacing.touch),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                          tapTargetSize: MaterialTapTargetSize.padded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              key: Key('watch-soon-remove-${entry.key}'),
              tooltip: 'Remove from Watch soon',
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _BucketHeader extends StatelessWidget {
  const _BucketHeader({required this.bucket, required this.count});

  final ComingSoonBucket bucket;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final (IconData icon, String label) = switch (bucket) {
      ComingSoonBucket.outNow => (Icons.bolt_rounded, 'Out now'),
      ComingSoonBucket.thisWeek => (Icons.today_rounded, 'This week'),
      ComingSoonBucket.later => (Icons.event_rounded, 'Later'),
      ComingSoonBucket.tba => (Icons.help_outline_rounded, 'Date TBA'),
    };
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: tokens.accent),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label.toUpperCase(),
            style: texts.labelSmall?.copyWith(
              color: tokens.accent,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            '$count',
            style: texts.labelSmall?.copyWith(color: tokens.muted),
          ),
        ],
      ),
    );
  }
}

class _ComingSoonCard extends StatelessWidget {
  const _ComingSoonCard({
    super.key,
    required this.item,
    required this.bucket,
    required this.onOpen,
    required this.onWatchTonight,
    required this.onPin,
  });

  final ComingSoonItem item;
  final ComingSoonBucket bucket;
  final VoidCallback onOpen;
  final VoidCallback onWatchTonight;
  final VoidCallback? onPin;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final entry = item.entry;
    final today = upNextDay(DateTime.now());
    final dateLabel = upNextDateLabel(
      item.airDate,
      now: today,
      tba: 'Date TBA',
    );
    final outNow = bucket == ComingSoonBucket.outNow;
    final releasedToday =
        outNow && item.date != null && item.date!.isAtSameMomentAs(today);
    final showPin = outNow && onPin != null && !entry.isWatchSoon;

    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 52,
            height: 78,
            child: PosterImage(
              posterPath: entry.posterPath,
              borderRadius: AppRadius.rSm,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '${item.label}${item.detail != null ? ' · ${item.detail}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texts.labelSmall?.copyWith(
                          color: tokens.accent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      releasedToday ? 'Out today' : dateLabel,
                      style: texts.labelSmall?.copyWith(
                        color: bucket == ComingSoonBucket.tba
                            ? tokens.muted
                            : tokens.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: texts.titleMedium,
                ),
                if (item.episodeName != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    item.episodeName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: texts.bodySmall?.copyWith(color: tokens.muted),
                  ),
                ],
                if (showPin || outNow) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      FilledButton.tonal(
                        key: Key('coming-watch-${entry.key}'),
                        onPressed: onWatchTonight,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, AppSpacing.touch),
                          tapTargetSize: MaterialTapTargetSize.padded,
                        ),
                        child: const Text('Watch tonight'),
                      ),
                      if (showPin)
                        OutlinedButton(
                          key: Key('coming-pin-${entry.key}'),
                          onPressed: onPin,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, AppSpacing.touch),
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          child: const Text('Add to Watch soon'),
                        )
                      else if (outNow && entry.isWatchSoon)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            'In Watch soon',
                            style: texts.labelSmall?.copyWith(
                              color: tokens.muted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
