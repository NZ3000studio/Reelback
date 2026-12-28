import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/tmdb/tmdb_models.dart';
import '../../domain/models.dart';
import '../../domain/unfinished.dart';
import '../../state/library_actions.dart';
import '../../state/providers.dart';

/// Unfinished Business: incomplete collections and half-watched TV shows.
class UnfinishedScreen extends ConsumerWidget {
  const UnfinishedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final texts = context.texts;
    final entriesAsync = ref.watch(allEntriesProvider);
    final shows = ref.watch(unfinishedShowsProvider);
    final collectionsAsync = ref.watch(missingCollectionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Unfinished Business')),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(
          message: 'Could not read your library from this device.',
          onRetry: () => ref.invalidate(allEntriesProvider),
        ),
        data: (all) {
          final hasWatched = all.any(
            (entry) => entry.status == EntryStatus.watched,
          );
          if (!hasWatched) {
            return EmptyState(
              icon: Icons.task_alt_rounded,
              title: 'Nothing to finish yet',
              message:
                  'Mark a movie or show as watched and anything still missing — sequels in the same collection or seasons you haven’t ticked off — will wait for you here.',
              actionLabel: 'Open For You',
              onAction: () => context.go('/for-you'),
            );
          }
          final collections = collectionsAsync.value;
          if (shows.isEmpty &&
              collectionsAsync.hasValue &&
              (collections?.isEmpty ?? true)) {
            return EmptyState(
              icon: Icons.task_alt_rounded,
              title: 'All caught up',
              message:
                  'No half-watched shows and no missing sequels right now. Anything you leave unfinished later will show up here.',
              actionLabel: 'Open Library',
              onAction: () => context.go('/library'),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(missingCollectionsProvider);
              await ref.read(missingCollectionsProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.xl,
              ),
              children: <Widget>[
                if (shows.isNotEmpty) ...<Widget>[
                  SectionHeader(
                    title: 'Shows still in progress',
                    subtitle:
                        '${shows.length} ${shows.length == 1 ? 'show has' : 'shows have'} seasons left.',
                  ),
                  for (final show in shows) _ShowCard(show: show),
                  const SizedBox(height: AppSpacing.xl),
                ],
                SectionHeader(
                  title: 'Missing sequels',
                  subtitle: collectionsAsync.hasValue
                      ? (collections!.isEmpty
                            ? 'Collections you’ve started are complete.'
                            : '${collections.length} ${collections.length == 1 ? 'collection is' : 'collections are'} missing a chapter.')
                      : 'Checking the collections you’ve started…',
                ),
                collectionsAsync.when(
                  loading: () => const Column(
                    children: <Widget>[
                      SkeletonBox(height: 110, borderRadius: AppRadius.rMd),
                      SizedBox(height: AppSpacing.sm),
                      SkeletonBox(height: 110, borderRadius: AppRadius.rMd),
                    ],
                  ),
                  error: (_, _) => AppCard(
                    key: const Key('unfinished-collections-error'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(Icons.cloud_off_rounded, color: tokens.muted),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Couldn’t check collections right now. Connect to the internet and try again.',
                                style: texts.bodyMedium?.copyWith(
                                  color: tokens.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton.icon(
                          key: const Key('unfinished-collections-retry'),
                          onPressed: () =>
                              ref.invalidate(missingCollectionsProvider),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                  data: (missing) {
                    if (missing.isEmpty) {
                      return AppCard(
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.check_circle_rounded,
                              color: tokens.success,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Every collection you’ve started is complete.',
                                style: texts.bodyMedium?.copyWith(
                                  color: tokens.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: <Widget>[
                        for (final collection in missing)
                          _CollectionCard(collection: collection),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ShowCard extends ConsumerWidget {
  const _ShowCard({required this.show});

  final UnfinishedShow show;

  Future<void> _markCaughtUp(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Mark the whole show watched?',
      message:
          'This ticks every season of ${show.entry.title} as watched, including the ${show.missingSeasons.length} still missing.',
      confirmLabel: 'Mark watched',
    );
    if (!confirmed) return;
    final updated = show.entry.copyWith(
      clearWatchedSeasons: true,
      clearWatchedEpisodes: true,
      clearProgress: true,
    );
    await ref.read(libraryActionsProvider).updateEntry(updated);
    if (!context.mounted) return;
    showAppSnackBar(context, '${show.entry.title} is now caught up.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final texts = context.texts;
    final entry = show.entry;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        key: Key('unfinished-show-${entry.key}'),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            GestureDetector(
              onTap: () => openTitle(
                context,
                mediaType: entry.mediaType,
                tmdbId: entry.tmdbId,
                posterPath: entry.posterPath,
              ),
              child: SizedBox(
                width: 70,
                child: AspectRatio(
                  aspectRatio: 2 / 3,
                  child: PosterImage(posterPath: entry.posterPath),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    entry.title,
                    style: texts.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    show.progressLabel,
                    style: texts.bodySmall?.copyWith(color: tokens.muted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      for (final season in show.missingSeasons)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.accent.withValues(alpha: 0.14),
                            borderRadius: AppRadius.rPill,
                          ),
                          child: Text(
                            'S${season.number} · ${season.episodeCount} ep',
                            style: texts.labelSmall?.copyWith(
                              color: tokens.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      OutlinedButton(
                        key: Key('unfinished-show-open-${entry.key}'),
                        onPressed: () => openTitle(
                          context,
                          mediaType: entry.mediaType,
                          tmdbId: entry.tmdbId,
                          posterPath: entry.posterPath,
                        ),
                        child: const Text('Open show'),
                      ),
                      TextButton(
                        key: Key('unfinished-show-caught-up-${entry.key}'),
                        onPressed: () => _markCaughtUp(context, ref),
                        child: const Text('I’m caught up'),
                      ),
                    ],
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

class _CollectionCard extends ConsumerWidget {
  const _CollectionCard({required this.collection});

  final MissingCollection collection;

  Future<void> _addWant(
    BuildContext context,
    WidgetRef ref,
    CollectionTitle part,
  ) async {
    final title = TmdbTitle(
      id: part.tmdbId,
      mediaType: part.mediaType,
      title: part.title,
      posterPath: part.posterPath,
      releaseDate: part.year == null ? null : '${part.year}-01-01',
    );
    await ref.read(libraryActionsProvider).markWantFromSummary(title);
    if (!context.mounted) return;
    showAppSnackBar(context, 'Added ${part.title} to your watchlist.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        key: Key('unfinished-collection-${collection.collectionId}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    collection.name,
                    style: texts.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '${collection.watchedCount} of ${collection.totalParts} watched',
                  style: texts.labelSmall?.copyWith(color: tokens.accent),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final part in collection.missing)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: <Widget>[
                    GestureDetector(
                      onTap: () => openTitle(
                        context,
                        mediaType: part.mediaType,
                        tmdbId: part.tmdbId,
                        posterPath: part.posterPath,
                      ),
                      child: SizedBox(
                        width: 50,
                        child: AspectRatio(
                          aspectRatio: 2 / 3,
                          child: PosterImage(posterPath: part.posterPath),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => openTitle(
                          context,
                          mediaType: part.mediaType,
                          tmdbId: part.tmdbId,
                          posterPath: part.posterPath,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              part.title,
                              style: texts.titleSmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (part.year != null)
                              Text(
                                '${part.year} · not in your library yet',
                                style: texts.labelSmall?.copyWith(
                                  color: tokens.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      key: Key('unfinished-want-${part.key}'),
                      tooltip: 'Add to watchlist',
                      onPressed: () => _addWant(context, ref, part),
                      icon: const Icon(Icons.bookmark_add_outlined),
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
