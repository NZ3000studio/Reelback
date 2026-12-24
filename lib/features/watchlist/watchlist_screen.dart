import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/up_next.dart';
import '../../state/library_actions.dart';
import '../../state/providers.dart';

/// Full watchlist grid, one tap away from the Up Next hub.
class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(watchlistEntriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlist'),
        actions: <Widget>[
          IconButton(
            key: const Key('watchlist-add'),
            tooltip: 'Add a title',
            onPressed: () => context.push('/search'),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: entriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(
          message: 'Could not read your watchlist from this device.',
          onRetry: () => ref.invalidate(watchlistEntriesProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.bookmark_border_rounded,
              title: 'Nothing saved for later',
              message:
                  'When something catches your eye in For You or search, tap Want to keep it here for tonight.',
              actionLabel: 'Find something to watch',
              onAction: () => context.push('/search'),
            );
          }
          return CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                sliver: SliverToBoxAdapter(
                  child: SectionHeader(
                    title: 'Saved for later',
                    subtitle:
                        '${items.length} ${items.length == 1 ? 'title' : 'titles'} on your watchlist',
                  ),
                ),
              ),
              _WatchlistGrid(entries: items),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
            ],
          );
        },
      ),
    );
  }
}

class _WatchlistGrid extends ConsumerWidget {
  const _WatchlistGrid({required this.entries});

  final List<LibraryEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final density = ref.watch(
      appSettingsProvider.select((value) => value.value?.gridDensity ?? 3),
    );
    final crossAxisCount = density.clamp(2, 6);
    final tokens = context.tokens;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: AppSpacing.sm,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: 0.56,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final entry = entries[index];
          final subtitle = <String>[
            if (entry.releaseYear != null) '${entry.releaseYear}',
            if (entry.mediaType == MediaType.tv) 'TV',
          ].join(' · ');
          return Stack(
            children: <Widget>[
              PosterTile(
                key: Key('watchlist-item-${entry.key}'),
                posterPath: entry.posterPath,
                title: entry.title,
                subtitle: subtitle.isEmpty ? null : subtitle,
                badge: entry.isWatchSoon
                    ? Container(
                        padding: const EdgeInsets.all(AppSpacing.xxs),
                        decoration: BoxDecoration(
                          color: tokens.background.withValues(alpha: 0.8),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.upcoming_rounded,
                          size: 14,
                          color: tokens.accent,
                        ),
                      )
                    : entry.loved
                    ? Container(
                        padding: const EdgeInsets.all(AppSpacing.xxs),
                        decoration: BoxDecoration(
                          color: tokens.background.withValues(alpha: 0.8),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.favorite_rounded,
                          size: 14,
                          color: tokens.accent,
                        ),
                      )
                    : null,
                onTap: () => openTitle(
                  context,
                  mediaType: entry.mediaType,
                  tmdbId: entry.tmdbId,
                  posterPath: entry.posterPath,
                ),
              ),
              Positioned(top: 0, left: 0, child: _PinButton(entry: entry)),
            ],
          );
        }, childCount: entries.length),
      ),
    );
  }
}

class _PinButton extends ConsumerWidget {
  const _PinButton({required this.entry});

  final LibraryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final pinned = entry.isWatchSoon;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Material(
        color: tokens.background.withValues(alpha: 0.72),
        shape: const CircleBorder(),
        child: IconButton(
          key: Key('watchlist-pin-${entry.key}'),
          tooltip: pinned ? 'Remove from Watch soon' : 'Pin to Watch soon',
          constraints: const BoxConstraints(
            minWidth: AppSpacing.touch,
            minHeight: AppSpacing.touch,
          ),
          onPressed: () async {
            final actions = ref.read(libraryActionsProvider);
            if (pinned) {
              await actions.unpinWatchSoon(entry);
              if (!context.mounted) return;
              showAppSnackBar(context, 'Removed from Watch soon');
              return;
            }
            final ok = await actions.pinWatchSoon(entry);
            if (!context.mounted) return;
            showAppSnackBar(
              context,
              ok
                  ? 'Pinned to Watch soon'
                  : 'Watch soon is full ($watchSoonLimit titles). Remove one first.',
            );
          },
          icon: Icon(
            pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
            size: 20,
            color: tokens.accent,
          ),
        ),
      ),
    );
  }
}
