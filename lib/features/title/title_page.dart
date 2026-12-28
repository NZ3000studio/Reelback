import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/when_sheet.dart';
import '../../data/entry_builder.dart';
import '../../data/tmdb/tmdb_client.dart';
import '../../data/tmdb/tmdb_models.dart';
import '../../domain/episode_tracking.dart';
import '../../domain/models.dart';
import '../../domain/up_next.dart';
import '../../state/library_actions.dart';
import '../../state/providers.dart';
import '../lists/list_sheets.dart';

/// Full title page: backdrop parallax, hero poster, cast, trailer, streaming
/// providers (JustWatch), personal rating/notes/dates/rewatches, TV season
/// checklist and "complete the collection".
class TitlePage extends ConsumerStatefulWidget {
  const TitlePage({
    super.key,
    required this.mediaType,
    required this.tmdbId,
    this.heroPosterPath,
  });

  final MediaType mediaType;
  final int tmdbId;
  final String? heroPosterPath;

  @override
  ConsumerState<TitlePage> createState() => _TitlePageState();
}

class _TitlePageState extends ConsumerState<TitlePage> {
  final ScrollController _scrollController = ScrollController();
  final Set<int> _expandedSeasons = <int>{};
  bool _refreshing = false;

  EntryKey get _key => (tmdbId: widget.tmdbId, mediaType: widget.mediaType);

  String get _heroTag => 'poster-${widget.mediaType.key}-${widget.tmdbId}';

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/library');
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final details = await ref
          .read(tmdbRepositoryProvider)
          .details(widget.mediaType, widget.tmdbId, forceRefresh: true);
      final entry = ref.read(entryProvider(_key)).value;
      if (entry != null) {
        final region =
            ref.read(appSettingsProvider).value?.profile.countryCode ?? 'US';
        await ref
            .read(libraryRepositoryProvider)
            .save(enrichEntryWithDetails(entry, details, region: region));
      }
      ref.invalidate(tmdbDetailsProvider(_key));
      ref.invalidate(genreMapProvider);
      if (!mounted) return;
      showAppSnackBar(context, 'Metadata refreshed from TMDB');
    } on TmdbException catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.message);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _removeEntry(LibraryEntry entry) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove from your library?',
      message:
          '“${entry.title}” and its rating, notes and dates will be removed from this device.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(libraryActionsProvider).deleteEntry(entry);
    if (!mounted) return;
    showAppSnackBar(context, 'Removed “${entry.title}”');
  }

  Future<void> _setStatus(
    TmdbDetails details,
    EntryStatus status, {
    List<int>? watchedSeasons,
  }) async {
    HapticFeedback.lightImpact();
    try {
      await ref
          .read(libraryActionsProvider)
          .setStatusFromDetails(
            details,
            status,
            source: 'title',
            watchedSeasons: watchedSeasons,
          );
      if (!mounted) return;
      final message = switch (status) {
        EntryStatus.watched => 'Marked as watched',
        EntryStatus.want => 'Added to watchlist',
        EntryStatus.notSeen => 'Marked as not seen',
        EntryStatus.notInterested => 'Marked as not interested',
      };
      showAppSnackBar(context, '$message · ${details.summary.title}');
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not save that. Please try again.');
    }
  }

  Future<void> _updateEntry(LibraryEntry entry) async {
    await ref.read(libraryActionsProvider).updateEntry(entry);
  }

  Future<void> _toggleWatchSoon(
    TmdbDetails details,
    LibraryEntry? entry,
  ) async {
    HapticFeedback.selectionClick();
    final actions = ref.read(libraryActionsProvider);
    try {
      var target = entry;
      if (target == null || target.status != EntryStatus.want) {
        target = await actions.setStatusFromDetails(
          details,
          EntryStatus.want,
          source: 'title',
        );
      }
      if (target.isWatchSoon) {
        await actions.unpinWatchSoon(target);
        if (!mounted) return;
        showAppSnackBar(context, 'Removed from Watch soon');
      } else {
        final ok = await actions.pinWatchSoon(target);
        if (!mounted) return;
        showAppSnackBar(
          context,
          ok
              ? 'Pinned to Watch soon'
              : 'Watch soon is full ($watchSoonLimit titles). Remove one first.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not save that. Please try again.');
    }
  }

  Future<void> _pickWhen(LibraryEntry entry) async {
    final profile =
        ref.read(appSettingsProvider).value?.profile ?? const UserProfile();
    final result = await showWhenPicker(
      context,
      entry: entry,
      profile: profile,
    );
    if (result == null || !mounted) return;
    await _updateEntry(applyWhenResult(entry, result));
  }

  Future<void> _editNotes(LibraryEntry entry) async {
    final controller = TextEditingController(text: entry.notes ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Notes'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            decoration: const InputDecoration(
              hintText: 'What did you think? Who did you watch it with?',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (result == null || !mounted) return;
    final updated = result.isEmpty
        ? entry.copyWith(notes: null, clearNotes: true)
        : entry.copyWith(notes: result);
    await _updateEntry(updated);
  }

  Future<void> _toggleSeason(
    TmdbDetails details,
    LibraryEntry? entry,
    SeasonInfo season,
    bool selected,
  ) async {
    HapticFeedback.selectionClick();
    if (entry == null || entry.status != EntryStatus.watched) {
      if (!selected) return;
      await _setStatus(
        details,
        EntryStatus.watched,
        watchedSeasons: <int>[season.number],
      );
      return;
    }
    final seasons = _seasonInfos(details, entry);
    final updated = toggleSeasonWatched(
      entry,
      seasons: seasons,
      seasonNumber: season.number,
      watched: selected,
    );
    if (identical(updated, entry)) return;
    await _updateEntry(updated);
  }

  Future<void> _toggleEpisode(
    TmdbDetails details,
    LibraryEntry? entry,
    SeasonInfo season,
    TmdbEpisode episode,
    bool selected,
  ) async {
    HapticFeedback.selectionClick();
    final actions = ref.read(libraryActionsProvider);
    var current = entry;
    if (current == null || current.status != EntryStatus.watched) {
      if (!selected) return;
      current = await actions.setStatusFromDetails(
        details,
        EntryStatus.watched,
        source: 'title',
        watchedSeasons: const <int>[],
      );
    }
    final seasons = _seasonInfos(details, current);
    final updated = toggleEpisodeWatched(
      current,
      seasons: seasons,
      seasonNumber: season.number,
      episodeNumber: episode.episodeNumber,
      watched: selected,
    );
    if (identical(updated, current)) return;
    await actions.updateEntry(updated);
  }

  Future<void> _markWholeShow(LibraryEntry entry) async {
    HapticFeedback.selectionClick();
    final updated = entry.copyWith(
      clearWatchedSeasons: true,
      clearWatchedEpisodes: true,
      clearProgress: true,
    );
    await _updateEntry(updated);
    if (!mounted) return;
    showAppSnackBar(context, 'Marked “${entry.title}” as whole show watched');
  }

  void _toggleExpandedSeason(int seasonNumber) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_expandedSeasons.remove(seasonNumber)) {
        _expandedSeasons.add(seasonNumber);
      }
    });
  }

  Future<void> _toggleContinueTracking(LibraryEntry entry) async {
    HapticFeedback.selectionClick();
    final tracking = entry.progressSeason != null;
    final updated = tracking
        ? stopContinueWatching(entry)
        : startContinueWatching(entry);
    if (updated == null) return;
    await _updateEntry(updated);
    if (!mounted) return;
    showAppSnackBar(
      context,
      tracking
          ? 'Stopped tracking “${entry.title}”'
          : 'Tracking “${entry.title}” in Continue watching',
    );
  }

  Future<void> _openExternal(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      showAppSnackBar(context, 'Could not open that link.');
    }
  }

  List<SeasonInfo> _seasonInfos(TmdbDetails details, LibraryEntry? entry) {
    final counts = <int, int>{
      for (final season in entry?.seasons ?? const <SeasonInfo>[])
        if (season.episodeCount > 0) season.number: season.episodeCount,
    };
    final fromDetails = details.seasons
        .where((s) => s.seasonNumber > 0)
        .map(
          (s) => SeasonInfo(
            number: s.seasonNumber,
            name: s.name,
            episodeCount: s.episodeCount > 0
                ? s.episodeCount
                : (counts[s.seasonNumber] ?? 0),
            airDate: s.airDate,
          ),
        )
        .toList();
    if (fromDetails.isNotEmpty) return fromDetails;
    return entry?.regularSeasons ?? const <SeasonInfo>[];
  }

  List<SeasonInfo> _regularSeasons(TmdbDetails details) =>
      _seasonInfos(details, null);

  String _seasonSubtitle(SeasonInfo season, LibraryEntry? entry) {
    final parts = <String>[];
    if (season.episodeCount > 0) parts.add('${season.episodeCount} episodes');
    if (entry != null && entry.status == EntryStatus.watched) {
      if (entry.isWholeShowWatched || entry.hasWatchedSeason(season.number)) {
        if (season.episodeCount > 0) parts.add('all watched');
      } else {
        final watched = watchedEpisodesInSeason(
          entry,
          season.number,
          episodeCount: season.episodeCount,
        ).length;
        if (watched > 0) parts.add('$watched watched');
      }
    }
    if (season.airDate != null && season.airDate!.length >= 4) {
      parts.add(season.airDate!.substring(0, 4));
    }
    return parts.join(' · ');
  }

  String _nextUpLabel(LibraryEntry entry) {
    final item = continueWatchingFor(entry);
    if (item != null && item.season != null && item.nextEpisodeNumber != null) {
      return 'Next up: S${item.season!.number} E${item.nextEpisodeNumber}';
    }
    final next = nextUnwatchedEpisode(entry);
    if (next != null) {
      return 'Next up: S${next.seasonNumber} E${next.episodeNumber}';
    }
    if (item != null && item.caughtUp && item.nextEpisode != null) {
      return 'Caught up · Next: ${item.nextEpisode!.codeLabel}';
    }
    return 'Keep its next episode one tap away in Up Next.';
  }

  @override
  Widget build(BuildContext context) {
    final detailsAsync = ref.watch(tmdbDetailsProvider(_key));
    final entryAsync = ref.watch(entryProvider(_key));
    final entry = entryAsync.value;
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final fallbackPoster = widget.heroPosterPath ?? entry?.posterPath;

    final Widget body;
    if (detailsAsync.hasValue) {
      body = _buildContent(
        context,
        detailsAsync.requireValue,
        entry,
        settings,
        fallbackPoster: fallbackPoster,
        fromFallback: false,
      );
    } else if (detailsAsync.hasError) {
      if (entry != null) {
        body = _buildContent(
          context,
          _detailsFromEntry(entry),
          entry,
          settings,
          fallbackPoster: fallbackPoster,
          fromFallback: true,
        );
      } else {
        final error = detailsAsync.error;
        final message = error is TmdbException
            ? error.message
            : 'Could not load this title from TMDB.';
        body = Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: _goBack,
            ),
          ),
          body: ErrorState(
            message: message,
            onRetry: () => ref.invalidate(tmdbDetailsProvider(_key)),
          ),
        );
      }
    } else {
      body = _buildLoading(context, fallbackPoster);
    }

    return Scaffold(body: body);
  }

  TmdbDetails _detailsFromEntry(LibraryEntry entry) {
    final genres = <TmdbGenre>[];
    for (var i = 0; i < entry.genres.length; i++) {
      genres.add(
        TmdbGenre(
          id: i < entry.genreIds.length ? entry.genreIds[i] : 0,
          name: entry.genres[i],
        ),
      );
    }
    return TmdbDetails(
      summary: TmdbTitle(
        id: entry.tmdbId,
        mediaType: entry.mediaType,
        title: entry.title,
        originalTitle: entry.originalTitle,
        overview: entry.overview,
        posterPath: entry.posterPath,
        backdropPath: entry.backdropPath,
        releaseDate: entry.releaseYear?.toString(),
        genreIds: entry.genreIds,
        originalLanguage: entry.originalLanguage,
      ),
      genres: genres,
      runtime: entry.runtime,
      seasons: entry.seasons
          .map(
            (s) => TmdbSeason(
              seasonNumber: s.number,
              name: s.name,
              episodeCount: s.episodeCount,
              airDate: s.airDate,
            ),
          )
          .toList(),
      collectionId: entry.collectionId,
      collectionName: entry.collectionName,
      collectionPosterPath: entry.collectionPosterPath,
      directors: entry.director == null
          ? const <String>[]
          : <String>[entry.director!],
      providersByCountry: entry.providers.isEmpty
          ? const <String, TmdbProviderGroup>{}
          : <String, TmdbProviderGroup>{
              'OFFLINE': TmdbProviderGroup(
                flatrate: entry.providers
                    .map((p) => TmdbWatchProvider(id: p.id, name: p.name))
                    .toList(),
              ),
            },
    );
  }

  Widget _buildLoading(BuildContext context, String? posterPath) {
    final tokens = context.tokens;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 300,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                posterPath == null
                    ? const SkeletonBox(borderRadius: BorderRadius.zero)
                    : BackdropImage(backdropPath: null),
                Positioned(
                  top: AppSpacing.sm,
                  left: AppSpacing.sm,
                  right: AppSpacing.sm,
                  child: Row(
                    children: <Widget>[
                      _ScrimIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onPressed: _goBack,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: AppSpacing.page,
                  right: AppSpacing.page,
                  bottom: AppSpacing.md,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      const SkeletonBox(
                        width: 104,
                        height: 156,
                        borderRadius: AppRadius.rMd,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: const <Widget>[
                            SkeletonBox(width: 200, height: 26),
                            SizedBox(height: AppSpacing.sm),
                            SkeletonBox(width: 140, height: 14),
                            SizedBox(height: AppSpacing.sm),
                            SkeletonBox(width: 100, height: 14),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const <Widget>[
                SkeletonBox(width: 160, height: 20),
                SizedBox(height: AppSpacing.md),
                SkeletonBox(height: 52, borderRadius: AppRadius.rMd),
                SizedBox(height: AppSpacing.sm),
                SkeletonBox(height: 52, borderRadius: AppRadius.rMd),
                SizedBox(height: AppSpacing.lg),
                SkeletonBox(height: 14),
                SizedBox(height: AppSpacing.sm),
                SkeletonBox(width: 260, height: 14),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Text(
              'Loading title…',
              style: context.texts.bodySmall?.copyWith(color: tokens.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    TmdbDetails details,
    LibraryEntry? entry,
    AppSettings settings, {
    required String? fallbackPoster,
    required bool fromFallback,
  }) {
    final summary = details.summary;
    final tokens = context.tokens;
    final texts = context.texts;
    final posterPath =
        summary.posterPath ?? fallbackPoster ?? entry?.posterPath;
    final backdropPath = summary.backdropPath ?? entry?.backdropPath;
    final genres = details.genreNames.isNotEmpty
        ? details.genreNames
        : entry?.genres ?? const <String>[];
    final metaParts = <String>[
      if (summary.releaseYear != null) '${summary.releaseYear}',
      if (summary.mediaType == MediaType.movie &&
          details.runtime != null &&
          details.runtime! > 0)
        formatRuntime(details.runtime),
      if (summary.mediaType == MediaType.tv) _seasonCountLabel(details, entry),
      summary.mediaType.label,
    ];
    final region = settings.profile.countryCode;
    final seasons = _regularSeasons(details);
    final entryWatched = entry != null && entry.status == EntryStatus.watched;
    final customListIds = ref.watch(
      titleCustomListsProvider((
        tmdbId: widget.tmdbId,
        mediaType: widget.mediaType,
      )),
    );

    return CustomScrollView(
      controller: _scrollController,
      slivers: <Widget>[
        SliverAppBar(
          pinned: true,
          expandedHeight: 322,
          backgroundColor: tokens.background,
          foregroundColor: context.scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leadingWidth: 64,
          leading: Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.sm),
            child: Center(
              child: _ScrimIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onPressed: _goBack,
              ),
            ),
          ),
          title: AnimatedBuilder(
            animation: _scrollController,
            builder: (context, child) {
              final offset = _scrollController.hasClients
                  ? _scrollController.offset
                  : 0.0;
              final opacity = ((offset - 190) / 70).clamp(0.0, 1.0);
              return Opacity(
                opacity: opacity,
                child: Text(
                  summary.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: texts.titleMedium,
                ),
              );
            },
          ),
          actions: <Widget>[
            IconButton(
              tooltip: 'Refresh metadata',
              onPressed: _refreshing ? null : _refresh,
              icon: _refreshing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
            if (entry != null)
              PopupMenuButton<String>(
                tooltip: 'More',
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (value) {
                  if (value == 'remove') _removeEntry(entry);
                },
                itemBuilder: (context) => const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'remove',
                    child: Text('Remove from my library'),
                  ),
                ],
              )
            else
              const SizedBox(width: AppSpacing.sm),
          ],
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.none,
            background: _Header(
              scrollController: _scrollController,
              backdropPath: backdropPath,
              posterPath: posterPath,
              heroTag: _heroTag,
              title: summary.title,
              metaLine: metaParts.join(' · '),
              genres: genres.take(3).toList(),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (fromFallback) ...<Widget>[
                  const CacheNotice(
                    message:
                        'Showing your saved details — TMDB could not be reached.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                _StatusButtons(
                  selected: entry?.status,
                  onSelected: (status) => _setStatus(details, status),
                ),
                if (entry == null ||
                    entry.status == EntryStatus.want) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  if (entry?.isWatchSoon == true)
                    AppCard(
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpacing.md,
                        end: AppSpacing.xs,
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.push_pin_rounded,
                            size: 18,
                            color: tokens.accent,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'In Watch soon · #${(entry!.watchSoonRank ?? 0) + 1}',
                              style: texts.bodyMedium,
                            ),
                          ),
                          TextButton(
                            key: const Key('title-watch-soon-remove'),
                            onPressed: () => _toggleWatchSoon(details, entry),
                            child: const Text('Remove'),
                          ),
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('title-watch-soon'),
                        onPressed: () => _toggleWatchSoon(details, entry),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, AppSpacing.touch),
                        ),
                        icon: const Icon(Icons.push_pin_outlined, size: 18),
                        label: const Text('Add to Watch soon'),
                      ),
                    ),
                ],
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('title-add-to-list'),
                    onPressed: () => showListsPickerForTitle(
                      context,
                      ListTitleDraft(
                        tmdbId: widget.tmdbId,
                        mediaType: widget.mediaType,
                        title: summary.title,
                        posterPath: posterPath,
                        releaseYear: summary.releaseYear,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppSpacing.touch),
                    ),
                    icon: const Icon(Icons.playlist_add_rounded, size: 18),
                    label: Text(
                      customListIds.isEmpty
                          ? 'Add to list'
                          : 'In ${customListIds.length} ${customListIds.length == 1 ? 'list' : 'lists'} · Edit',
                    ),
                  ),
                ),
                _TitleUpNextInfo(
                  details: details,
                  entry: entry,
                  region: region,
                ),
                if (details.tagline != null &&
                    details.tagline!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '“${details.tagline}”',
                    style: texts.bodyLarge?.copyWith(
                      color: tokens.muted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                if (entryWatched) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(title: 'Your memory'),
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        TenPointRating(
                          label: 'My rating',
                          rating: entry.rating,
                          onChanged: (value) => _updateEntry(
                            entry.copyWith(
                              rating: value,
                              clearRating: value == null,
                            ),
                          ),
                        ),
                        if (entry.rating == null)
                          Padding(
                            padding: const EdgeInsets.only(
                              top: AppSpacing.xxs,
                              bottom: AppSpacing.xs,
                            ),
                            child: Text(
                              'Drag or tap along the scale to rate from 1 to 10',
                              style: texts.bodySmall?.copyWith(
                                color: tokens.muted,
                              ),
                            ),
                          ),
                        const Divider(height: AppSpacing.lg),
                        _MemoryRow(
                          icon: entry.loved
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          iconColor: entry.loved ? tokens.accent : null,
                          label: 'Loved it',
                          trailing: Switch(
                            value: entry.loved,
                            onChanged: (value) {
                              HapticFeedback.selectionClick();
                              _updateEntry(entry.copyWith(loved: value));
                            },
                          ),
                        ),
                        const Divider(height: AppSpacing.xs),
                        _MemoryRow(
                          icon: Icons.event_rounded,
                          label: 'When you watched it',
                          subtitle: watchWhenLabel(entry, settings.profile),
                          trailing: TextButton(
                            onPressed: () => _pickWhen(entry),
                            child: Text(
                              entry.watchYear != null || entry.watchAge != null
                                  ? 'Edit'
                                  : 'Add',
                            ),
                          ),
                        ),
                        const Divider(height: AppSpacing.xs),
                        _MemoryRow(
                          icon: Icons.replay_rounded,
                          label: 'Rewatches',
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                tooltip: 'Fewer rewatches',
                                onPressed: entry.rewatchCount > 0
                                    ? () => _updateEntry(
                                        entry.copyWith(
                                          rewatchCount: entry.rewatchCount - 1,
                                        ),
                                      )
                                    : null,
                                icon: const Icon(
                                  Icons.remove_circle_outline_rounded,
                                ),
                              ),
                              SizedBox(
                                width: 28,
                                child: Text(
                                  '${entry.rewatchCount}',
                                  textAlign: TextAlign.center,
                                  style: texts.titleMedium,
                                ),
                              ),
                              IconButton(
                                tooltip: 'One more rewatch',
                                onPressed: entry.rewatchCount >= 99
                                    ? null
                                    : () => _updateEntry(
                                        entry.copyWith(
                                          rewatchCount: entry.rewatchCount + 1,
                                        ),
                                      ),
                                icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: AppSpacing.xs),
                        _MemoryRow(
                          icon: Icons.sticky_note_2_outlined,
                          label: 'Notes',
                          subtitle: entry.notes,
                          trailing: TextButton(
                            onPressed: () => _editNotes(entry),
                            child: Text(entry.notes == null ? 'Add' : 'Edit'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (summary.mediaType == MediaType.tv &&
                    seasons.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(
                    title: 'Seasons',
                    subtitle: entryWatched
                        ? 'Tick episodes or whole seasons. Everything ticked = whole show.'
                        : 'Open a season to tick episodes, or mark the show watched.',
                    actionLabel:
                        entryWatched && entry.isWholeShowWatched == false
                        ? 'Mark all'
                        : null,
                    onAction: entryWatched && entry.isWholeShowWatched == false
                        ? () => _markWholeShow(entry)
                        : null,
                  ),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      children: seasons.map((season) {
                        final checked =
                            entry?.hasWatchedSeason(season.number) ?? false;
                        final expanded = _expandedSeasons.contains(
                          season.number,
                        );
                        return Column(
                          key: Key('season-block-${season.number}'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Material(
                              type: MaterialType.transparency,
                              child: CheckboxListTile(
                                key: Key('season-check-${season.number}'),
                                value: checked,
                                onChanged: (value) => _toggleSeason(
                                  details,
                                  entry,
                                  season,
                                  value ?? false,
                                ),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                                title: Text(season.displayName),
                                subtitle: season.episodeCount > 0
                                    ? Text(_seasonSubtitle(season, entry))
                                    : null,
                                secondary: IconButton(
                                  key: Key('season-expand-${season.number}'),
                                  tooltip: expanded
                                      ? 'Hide episodes'
                                      : 'Show episodes',
                                  onPressed: () =>
                                      _toggleExpandedSeason(season.number),
                                  icon: AnimatedRotation(
                                    turns: expanded ? 0.5 : 0,
                                    duration: const Duration(milliseconds: 180),
                                    child: const Icon(
                                      Icons.expand_more_rounded,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (expanded)
                              _SeasonEpisodesList(
                                key: Key('season-episodes-${season.number}'),
                                tvId: summary.id,
                                season: season,
                                entry: entry,
                                onToggle: (episode, value) => _toggleEpisode(
                                  details,
                                  entry,
                                  season,
                                  episode,
                                  value,
                                ),
                              ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                  if (entryWatched && entry.isWholeShowWatched)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: tokens.success,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            'Whole show watched',
                            style: texts.bodySmall?.copyWith(
                              color: tokens.success,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (entry != null &&
                      entry.status == EntryStatus.watched &&
                      entry.hasExplicitSeasons &&
                      entry.regularSeasons.any(
                        (season) => !entry.hasWatchedSeason(season.number),
                      ))
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: AppCard(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.md,
                          end: AppSpacing.xs,
                          top: AppSpacing.xs,
                          bottom: AppSpacing.xs,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              entry.progressSeason != null
                                  ? Icons.play_circle_rounded
                                  : Icons.play_circle_outline_rounded,
                              size: 22,
                              color: tokens.accent,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    entry.progressSeason != null
                                        ? 'In Continue watching'
                                        : 'Follow this show',
                                    style: texts.bodyMedium,
                                  ),
                                  Text(
                                    entry.progressSeason != null
                                        ? _nextUpLabel(entry)
                                        : 'Keep its next episode one tap away in Up Next.',
                                    style: texts.bodySmall?.copyWith(
                                      color: tokens.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              key: Key(
                                entry.progressSeason != null
                                    ? 'title-stop-continue'
                                    : 'title-track-continue',
                              ),
                              onPressed: () => _toggleContinueTracking(entry),
                              child: Text(
                                entry.progressSeason != null
                                    ? 'Stop tracking'
                                    : 'Track',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
                if (summary.overview != null &&
                    summary.overview!.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(title: 'Story'),
                  Text(
                    summary.overview!,
                    style: texts.bodyLarge?.copyWith(
                      color: context.scheme.onSurface.withValues(alpha: 0.9),
                    ),
                  ),
                ],
                if (details.trailer != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    onTap: () =>
                        _openExternal(details.trailer!.youtubeUri.toString()),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.play_circle_fill_rounded,
                          size: 36,
                          color: tokens.accent,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('Watch trailer', style: texts.titleMedium),
                              Text(
                                details.trailer!.name.isEmpty
                                    ? 'YouTube'
                                    : details.trailer!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: texts.bodySmall?.copyWith(
                                  color: tokens.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                          color: tokens.muted,
                        ),
                      ],
                    ),
                  ),
                ],
                if (details.cast.isNotEmpty ||
                    (entry?.cast.isNotEmpty ?? false)) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(title: 'Cast'),
                  if (details.cast.isNotEmpty)
                    SizedBox(
                      height: 156,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: details.cast.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final member = details.cast[index];
                          return SizedBox(
                            width: 88,
                            child: Column(
                              children: <Widget>[
                                ProfileImage(
                                  name: member.name,
                                  profilePath: member.profilePath,
                                  radius: 34,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  member.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: texts.bodySmall?.copyWith(
                                    color: context.scheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (member.character != null)
                                  Text(
                                    member.character!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: texts.labelSmall?.copyWith(
                                      color: tokens.muted,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    )
                  else
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: (entry?.cast ?? const <String>[])
                          .map((name) => Chip(label: Text(name)))
                          .toList(),
                    ),
                ],
                const SizedBox(height: AppSpacing.lg),
                _WhereToWatch(
                  details: details,
                  region: fromFallback ? 'OFFLINE' : region,
                  fallbackEntry: entry,
                  fromFallback: fromFallback,
                  onOpenLink: _openExternal,
                ),
                if (!fromFallback && details.collectionId != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  _CollectionSection(
                    collectionId: details.collectionId!,
                    fallbackName: details.collectionName,
                    title: summary.title,
                  ),
                ],
                if (!fromFallback &&
                    details.recommendations.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  const SectionHeader(title: 'More like this'),
                  SizedBox(
                    height: 214,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: details.recommendations.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final rec = details.recommendations[index];
                        return SizedBox(
                          width: 104,
                          child: PosterTile(
                            posterPath: rec.posterPath,
                            title: rec.title,
                            subtitle: rec.releaseYear?.toString(),
                            onTap: () => openTitle(
                              context,
                              mediaType: rec.mediaType,
                              tmdbId: rec.id,
                              posterPath: rec.posterPath,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Center(
                  child: Text(
                    'Metadata from TMDB · Streaming data by JustWatch',
                    textAlign: TextAlign.center,
                    style: texts.labelSmall?.copyWith(color: tokens.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _seasonCountLabel(TmdbDetails details, LibraryEntry? entry) {
    final count =
        details.numberOfSeasons ??
        (entry != null && entry.regularSeasons.isNotEmpty
            ? entry.regularSeasons.length
            : _regularSeasons(details).length);
    if (count <= 0) return '';
    return count == 1 ? '1 season' : '$count seasons';
  }
}

class _SeasonEpisodesList extends ConsumerWidget {
  const _SeasonEpisodesList({
    super.key,
    required this.tvId,
    required this.season,
    required this.entry,
    required this.onToggle,
  });

  final int tvId;
  final SeasonInfo season;
  final LibraryEntry? entry;
  final void Function(TmdbEpisode episode, bool watched) onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final texts = context.texts;
    final episodesAsync = ref.watch(
      tmdbSeasonEpisodesProvider((tvId: tvId, seasonNumber: season.number)),
    );

    Widget list(List<TmdbEpisode> episodes, {required bool offline}) {
      if (episodes.isEmpty) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Text(
            'No episode list available for this season.',
            style: texts.bodySmall?.copyWith(color: tokens.muted),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (offline)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              child: Text(
                'Offline — showing episode numbers from your saved metadata.',
                style: texts.labelSmall?.copyWith(color: tokens.muted),
              ),
            ),
          for (final episode in episodes)
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: Key(
                  'episode-check-${season.number}-${episode.episodeNumber}',
                ),
                value:
                    entry != null &&
                    isEpisodeWatched(
                      entry!,
                      season.number,
                      episode.episodeNumber,
                    ),
                onChanged: (value) => onToggle(episode, value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                contentPadding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.md,
                  end: AppSpacing.sm,
                ),
                title: Text(
                  episode.name.trim().isEmpty
                      ? 'Episode ${episode.episodeNumber}'
                      : 'E${episode.episodeNumber} · ${episode.name}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: _episodeSubtitle(episode) == null
                    ? null
                    : Text(_episodeSubtitle(episode)!),
              ),
            ),
        ],
      );
    }

    List<TmdbEpisode> synthetic() => <TmdbEpisode>[
      for (var number = 1; number <= season.episodeCount; number++)
        TmdbEpisode(seasonNumber: season.number, episodeNumber: number),
    ];

    final Widget content;
    if (episodesAsync.hasValue) {
      content = list(episodesAsync.requireValue, offline: false);
    } else if (episodesAsync.hasError) {
      content = list(synthetic(), offline: true);
    } else {
      content = Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Loading episodes…',
              style: texts.bodySmall?.copyWith(color: tokens.muted),
            ),
          ],
        ),
      );
    }

    return Material(
      color: tokens.background.withValues(alpha: 0.35),
      child: content,
    );
  }

  String? _episodeSubtitle(TmdbEpisode episode) {
    final parts = <String>[];
    if (episode.airDate != null && episode.airDate!.isNotEmpty) {
      parts.add(episode.airDate!);
    }
    if (episode.runtime != null && episode.runtime! > 0) {
      parts.add('${episode.runtime} min');
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

class _TitleUpNextInfo extends StatelessWidget {
  const _TitleUpNextInfo({
    required this.details,
    required this.entry,
    required this.region,
  });

  final TmdbDetails details;
  final LibraryEntry? entry;
  final String region;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final summary = details.summary;
    final current = entry;
    final nextEpisode =
        details.nextEpisodeToAir?.toDomain() ?? current?.nextEpisode;
    final releaseDate = details.releaseDateFor(region) ?? current?.releaseDate;
    final showMovieDate =
        summary.mediaType == MediaType.movie &&
        (current == null || current.status == EntryStatus.want);
    final showEpisode =
        summary.mediaType == MediaType.tv && nextEpisode != null;
    if (!showEpisode && !(showMovieDate && releaseDate != null)) {
      return const SizedBox.shrink();
    }
    final dateRaw = showEpisode ? nextEpisode.airDate : releaseDate;
    final dateLabel = upNextDateLabel(dateRaw, tba: 'Date TBA');

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            Icon(
              showEpisode ? Icons.schedule_rounded : Icons.event_rounded,
              size: 20,
              color: tokens.accent,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    showEpisode ? 'Next episode' : 'Release date',
                    style: texts.labelSmall?.copyWith(
                      color: tokens.accent,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    showEpisode
                        ? '${nextEpisode.displayName} · $dateLabel'
                        : dateLabel,
                    style: texts.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScrimIconButton extends StatelessWidget {
  const _ScrimIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.scrollController,
    required this.backdropPath,
    required this.posterPath,
    required this.heroTag,
    required this.title,
    required this.metaLine,
    required this.genres,
  });

  final ScrollController scrollController;
  final String? backdropPath;
  final String? posterPath;
  final String heroTag;
  final String title;
  final String metaLine;
  final List<String> genres;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return AnimatedBuilder(
      animation: scrollController,
      builder: (context, child) {
        final offset = scrollController.hasClients
            ? scrollController.offset
            : 0.0;
        final clamped = offset.clamp(0.0, 322.0);
        final stretch = 1 + (clamped / 322) * 0.08;
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Transform.translate(
              offset: Offset(0, clamped * 0.35),
              child: Transform.scale(
                scale: stretch,
                alignment: Alignment.topCenter,
                child: BackdropImage(backdropPath: backdropPath),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.black.withValues(alpha: 0.35),
                    Colors.transparent,
                    tokens.background.withValues(alpha: 0.82),
                    tokens.background,
                  ],
                  stops: const <double>[0, 0.32, 0.82, 1],
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.page,
              right: AppSpacing.page,
              bottom: AppSpacing.md,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Container(
                    width: 106,
                    height: 160,
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.rMd,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Hero(
                      tag: heroTag,
                      child: PosterImage(
                        posterPath: posterPath,
                        borderRadius: AppRadius.rMd,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: texts.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          metaLine,
                          style: texts.bodyMedium?.copyWith(
                            color: tokens.muted,
                          ),
                        ),
                        if (genres.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: genres
                                .map(
                                  (genre) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.35,
                                      ),
                                      borderRadius: AppRadius.rPill,
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.18,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      genre,
                                      style: texts.labelSmall?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatusButtons extends StatelessWidget {
  const _StatusButtons({required this.selected, required this.onSelected});

  final EntryStatus? selected;
  final ValueChanged<EntryStatus> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget button(EntryStatus status, IconData icon) {
      final tokens = context.tokens;
      final scheme = context.scheme;
      final isSelected = selected == status;
      final background = isSelected
          ? scheme.primaryContainer
          : tokens.surfaceRaised;
      final foreground = isSelected
          ? scheme.onPrimaryContainer
          : context.scheme.onSurface;
      return Expanded(
        child: Material(
          color: background,
          borderRadius: AppRadius.rMd,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelected(status),
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              decoration: BoxDecoration(
                borderRadius: AppRadius.rMd,
                border: Border.all(
                  color: isSelected ? scheme.primary : tokens.outline,
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(icon, size: 18, color: foreground),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      status.shortLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelLarge?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            button(EntryStatus.watched, Icons.check_circle_outline_rounded),
            const SizedBox(width: AppSpacing.sm),
            button(EntryStatus.want, Icons.bookmark_add_outlined),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            button(EntryStatus.notSeen, Icons.visibility_off_outlined),
            const SizedBox(width: AppSpacing.sm),
            button(EntryStatus.notInterested, Icons.block_rounded),
          ],
        ),
      ],
    );
  }
}

class _MemoryRow extends StatelessWidget {
  const _MemoryRow({
    required this.icon,
    required this.label,
    this.subtitle,
    this.trailing,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: iconColor ?? tokens.muted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(label, style: context.texts.titleSmall),
                if (subtitle != null && subtitle!.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: context.texts.bodySmall?.copyWith(
                        color: tokens.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _ProviderLine extends StatelessWidget {
  const _ProviderLine({required this.label, required this.providers});

  final String label;
  final List<TmdbWatchProvider> providers;

  @override
  Widget build(BuildContext context) {
    if (providers.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final texts = context.texts;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: texts.labelMedium?.copyWith(color: tokens.muted)),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: providers
                .map(
                  (provider) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceRaised,
                      borderRadius: AppRadius.rPill,
                      border: Border.all(color: tokens.outline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        ProviderLogo(logoPath: provider.logoPath, size: 24),
                        const SizedBox(width: AppSpacing.sm),
                        Text(provider.name, style: texts.bodyMedium),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _WhereToWatch extends StatelessWidget {
  const _WhereToWatch({
    required this.details,
    required this.region,
    required this.fallbackEntry,
    required this.fromFallback,
    required this.onOpenLink,
  });

  final TmdbDetails details;
  final String region;
  final LibraryEntry? fallbackEntry;
  final bool fromFallback;
  final ValueChanged<String?> onOpenLink;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final group = fromFallback ? null : details.providersFor(region);
    final fallbackProviders = fromFallback && fallbackEntry != null
        ? fallbackEntry!.providers
              .map((p) => TmdbWatchProvider(id: p.id, name: p.name))
              .toList()
        : const <TmdbWatchProvider>[];
    final hasAny =
        (group != null && !group.isEmpty) || fallbackProviders.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(
          title: 'Where to watch',
          subtitle: region == 'OFFLINE' ? null : 'In $region',
        ),
        if (!hasAny)
          AppCard(
            child: Row(
              children: <Widget>[
                Icon(Icons.tv_off_rounded, color: tokens.muted),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    fromFallback
                        ? 'Streaming availability isn’t saved for offline use.'
                        : 'Not available to stream in $region right now.',
                    style: texts.bodyMedium?.copyWith(color: tokens.muted),
                  ),
                ),
              ],
            ),
          )
        else
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (group != null) ...<Widget>[
                  _ProviderLine(label: 'Stream', providers: group.flatrate),
                  _ProviderLine(label: 'Free', providers: group.free),
                  _ProviderLine(label: 'Free with ads', providers: group.ads),
                  _ProviderLine(label: 'Rent', providers: group.rent),
                  _ProviderLine(label: 'Buy', providers: group.buy),
                  if (group.link != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: () => onOpenLink(group.link),
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: const Text('See all options'),
                      ),
                    ),
                ] else
                  _ProviderLine(
                    label: 'Available on',
                    providers: fallbackProviders,
                  ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: tokens.muted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        'Streaming availability data provided by JustWatch.',
                        style: texts.labelSmall?.copyWith(color: tokens.muted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CollectionSection extends ConsumerWidget {
  const _CollectionSection({
    required this.collectionId,
    required this.fallbackName,
    required this.title,
  });

  final int collectionId;
  final String? fallbackName;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collectionAsync = ref.watch(tmdbCollectionProvider(collectionId));
    final entries =
        ref.watch(allEntriesProvider).value ?? const <LibraryEntry>[];
    final tokens = context.tokens;
    final texts = context.texts;

    return collectionAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: 'Complete the collection',
            subtitle: fallbackName,
          ),
          const SkeletonPosterRow(height: 190, itemWidth: 104),
        ],
      ),
      error: (error, stack) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: 'Complete the collection',
            subtitle: fallbackName,
          ),
          AppCard(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Could not load the collection right now.',
                    style: texts.bodyMedium?.copyWith(color: tokens.muted),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(tmdbCollectionProvider(collectionId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ],
      ),
      data: (collection) {
        final byKey = <String, LibraryEntry>{
          for (final entry in entries) entry.key: entry,
        };
        final parts = collection.parts.toList()
          ..sort(
            (a, b) => (a.releaseYear ?? 9999).compareTo(b.releaseYear ?? 9999),
          );
        final watchedCount = parts.where((part) {
          final entry = byKey['movie:${part.id}'];
          return entry != null && entry.status == EntryStatus.watched;
        }).length;
        final complete = parts.isNotEmpty && watchedCount == parts.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SectionHeader(
              title: 'Complete the collection',
              subtitle:
                  '${collection.name} · $watchedCount of ${parts.length} watched',
            ),
            if (complete)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.verified_rounded,
                      size: 18,
                      color: tokens.success,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Collection complete — nicely done.',
                      style: texts.bodyMedium?.copyWith(color: tokens.success),
                    ),
                  ],
                ),
              ),
            SizedBox(
              height: 210,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: parts.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final part = parts[index];
                  final entry = byKey['movie:${part.id}'];
                  final watched =
                      entry != null && entry.status == EntryStatus.watched;
                  final want =
                      entry != null && entry.status == EntryStatus.want;
                  Widget? badge;
                  if (watched) {
                    badge = _CollectionBadge(
                      icon: Icons.check_rounded,
                      color: tokens.success,
                    );
                  } else if (want) {
                    badge = _CollectionBadge(
                      icon: Icons.bookmark_rounded,
                      color: tokens.accent,
                    );
                  }
                  final isCurrent = part.title == title;
                  return SizedBox(
                    width: 104,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: PosterTile(
                            posterPath: part.posterPath,
                            title: part.title,
                            subtitle: [
                              if (part.releaseYear != null)
                                '${part.releaseYear}',
                              if (watched)
                                'Watched'
                              else if (want)
                                'Watchlist'
                              else if (isCurrent)
                                'You’re here'
                              else
                                'Missing',
                            ].join(' · '),
                            badge: badge,
                            onTap: isCurrent
                                ? null
                                : () => openTitle(
                                    context,
                                    mediaType: MediaType.movie,
                                    tmdbId: part.id,
                                    posterPath: part.posterPath,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CollectionBadge extends StatelessWidget {
  const _CollectionBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 6),
        ],
      ),
      child: Icon(icon, size: 15, color: Colors.black87),
    );
  }
}
