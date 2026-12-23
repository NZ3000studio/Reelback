import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';

/// Library tab. Milestone 2 baseline: watched titles with a way to add more
/// through TMDB search. Milestone 4 replaces this with the full grid/list,
/// filters, presets and bulk editing experience.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchedAsync = ref.watch(watchedEntriesProvider);
    final tokens = context.tokens;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
        actions: <Widget>[
          IconButton(
            key: const Key('library-add'),
            tooltip: 'Add a title',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => context.push('/search'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: watchedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => ErrorState(
          message: 'Could not read your library from this device.',
          onRetry: () => ref.invalidate(watchedEntriesProvider),
        ),
        data: (entries) {
          if (entries.isEmpty) {
            return EmptyState(
              icon: Icons.video_library_outlined,
              title: 'Your library is empty',
              message:
                  'Search TMDB for something you have watched and mark it. Your ratings, notes and dates stay on this phone.',
              actionLabel: 'Add a title',
              onAction: () => context.push('/search'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xl,
            ),
            itemCount: entries.length + 1,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    '${entries.length} ${entries.length == 1 ? 'title' : 'titles'} watched',
                    style: context.texts.bodySmall?.copyWith(
                      color: tokens.muted,
                    ),
                  ),
                );
              }
              final entry = entries[index - 1];
              return _LibraryRow(entry: entry);
            },
          );
        },
      ),
    );
  }
}

class _LibraryRow extends StatelessWidget {
  const _LibraryRow({required this.entry});

  final LibraryEntry entry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final meta = <String>[
      if (entry.releaseYear != null) '${entry.releaseYear}',
      entry.mediaType.label,
      if (entry.mediaType == MediaType.tv)
        entry.isWholeShowWatched
            ? 'Whole show'
            : '${entry.watchedSeasons?.length ?? 0} seasons',
    ].join(' · ');
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: () => openTitle(
        context,
        mediaType: entry.mediaType,
        tmdbId: entry.tmdbId,
        posterPath: entry.posterPath,
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 54,
            height: 81,
            child: Hero(
              tag: 'poster-${entry.mediaType.key}-${entry.tmdbId}',
              child: PosterImage(posterPath: entry.posterPath),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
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
                  meta,
                  style: texts.bodySmall?.copyWith(color: tokens.muted),
                ),
                if (entry.rating != null || entry.loved) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: <Widget>[
                      if (entry.rating != null) ...<Widget>[
                        Icon(Icons.star_rounded, size: 16, color: tokens.star),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          entry.rating!.toStringAsFixed(1),
                          style: texts.labelMedium?.copyWith(
                            color: tokens.star,
                          ),
                        ),
                      ],
                      if (entry.loved) ...<Widget>[
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          Icons.favorite_rounded,
                          size: 16,
                          color: tokens.accent,
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: tokens.muted),
        ],
      ),
    );
  }
}
