import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/tmdb/tmdb_client.dart';
import '../../domain/models.dart';
import '../../domain/recommendations.dart';
import '../../state/library_actions.dart';
import '../../state/providers.dart';
import '../../state/recommendations_controller.dart';

/// A browsable page of "Because you loved…" rows built from TMDB
/// recommendations of the user's watched favourites. Separate from the For
/// You swipe feed and refreshed manually whenever the user wants.
class RecommendationsScreen extends ConsumerWidget {
  const RecommendationsScreen({super.key});

  String _errorMessage(Object error) {
    if (error is TmdbException) return error.message;
    return 'Could not load recommendations right now.';
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    var refreshed = true;
    Object? error;
    try {
      await ref
          .read(recommendationsProvider.notifier)
          .refresh(forceRefresh: true);
    } catch (caught) {
      refreshed = false;
      error = caught;
    }
    if (!context.mounted) return;
    if (refreshed) {
      showAppSnackBar(context, 'Recommendations refreshed');
    } else {
      showAppSnackBar(context, _errorMessage(error!));
    }
  }

  Future<void> _addToWatchlist(
    BuildContext context,
    WidgetRef ref,
    FeedCandidate item,
  ) async {
    HapticFeedback.selectionClick();
    try {
      await ref
          .read(libraryActionsProvider)
          .answerFromCandidate(
            item,
            EntryStatus.want,
            source: 'recommendations',
          );
      if (!context.mounted) return;
      showAppSnackBar(context, 'Added “${item.title}” to your watchlist');
    } catch (_) {
      if (!context.mounted) return;
      showAppSnackBar(context, 'Could not add that. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final texts = context.texts;
    final rowsAsync = ref.watch(recommendationsProvider);
    final entries =
        ref.watch(allEntriesProvider).value ?? const <LibraryEntry>[];
    final hasWatchedSeeds = recommendationSeeds(entries, limit: 1).isNotEmpty;

    return Scaffold(
      key: const Key('recommendations-screen'),
      appBar: AppBar(
        title: const Text('Recommended'),
        actions: <Widget>[
          IconButton(
            key: const Key('recommendations-refresh'),
            tooltip: 'Refresh recommendations',
            onPressed: () => _refresh(context, ref),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: rowsAsync.when(
        skipLoadingOnReload: true,
        skipLoadingOnRefresh: true,
        skipError: true,
        loading: () => const _RecommendationsLoading(),
        error: (error, stackTrace) => ErrorState(
          icon: Icons.wifi_off_rounded,
          title: 'Couldn’t fetch recommendations',
          message: _errorMessage(error),
          onRetry: () => _refresh(context, ref),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            if (!hasWatchedSeeds) {
              return const _NoWatchedTitles();
            }
            return _NoFreshRows(onRefresh: () => _refresh(context, ref));
          }
          return RefreshIndicator(
            onRefresh: () => _refresh(context, ref),
            child: ListView(
              key: const Key('recommendations-list'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: tokens.accent.withValues(alpha: 0.14),
                              borderRadius: AppRadius.rSm,
                            ),
                            child: Icon(
                              Icons.favorite_rounded,
                              color: tokens.accent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Because you loved…',
                              style: texts.headlineSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Rows built by TMDB from the titles you loved, rated, or watched — strongest favourites first. Browse slowly — this page is separate from your For You feed.',
                        style: texts.bodyMedium?.copyWith(color: tokens.muted),
                      ),
                    ],
                  ),
                ),
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: _RecommendationRowSection(
                      key: Key('rec-row-${row.seedKey}'),
                      row: row,
                      onOpen: (item) => openTitle(
                        context,
                        mediaType: item.mediaType,
                        tmdbId: item.tmdbId,
                        posterPath: item.posterPath,
                      ),
                      onWant: (item) => _addToWatchlist(context, ref, item),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RecommendationRowSection extends StatelessWidget {
  const _RecommendationRowSection({
    super.key,
    required this.row,
    required this.onOpen,
    required this.onWant,
  });

  final RecommendationRow row;
  final ValueChanged<FeedCandidate> onOpen;
  final ValueChanged<FeedCandidate> onWant;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.14),
                  borderRadius: AppRadius.rSm,
                ),
                child: Icon(
                  row.seed.loved ? Icons.favorite_rounded : Icons.star_rounded,
                  color: tokens.accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      row.title,
                      key: Key('rec-row-title-${row.seedKey}'),
                      style: texts.titleLarge,
                    ),
                    if (row.subtitle.isNotEmpty)
                      Text(
                        row.subtitle,
                        style: texts.bodySmall?.copyWith(color: tokens.muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 236,
          child: ListView.separated(
            key: Key('rec-list-${row.seedKey}'),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            scrollDirection: Axis.horizontal,
            itemCount: row.items.length,
            separatorBuilder: (context, index) =>
                const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final item = row.items[index];
              final meta = <String>[
                if (item.releaseYear != null) '${item.releaseYear}',
                item.mediaType == MediaType.tv ? 'TV' : 'Movie',
              ].join(' · ');
              return SizedBox(
                width: 112,
                child: PosterTile(
                  key: Key('rec-card-${item.key}'),
                  posterPath: item.posterPath,
                  title: item.title,
                  subtitle: meta,
                  onTap: () => onOpen(item),
                  badge: _WantBadge(
                    key: Key('rec-want-${item.key}'),
                    title: item.title,
                    onTap: () => onWant(item),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _WantBadge extends StatelessWidget {
  const _WantBadge({super.key, required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.58),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: 'Add “$title” to watchlist',
        onPressed: onTap,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        icon: const Icon(
          Icons.bookmark_add_outlined,
          color: Colors.white,
          size: 22,
        ),
      ),
    );
  }
}

class _RecommendationsLoading extends StatelessWidget {
  const _RecommendationsLoading();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xl),
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SkeletonBox(width: 220, height: 26),
              SizedBox(height: AppSpacing.sm),
              SkeletonBox(height: 14),
              SizedBox(height: AppSpacing.xs),
              SkeletonBox(width: 250, height: 14),
            ],
          ),
        ),
        for (var section = 0; section < 2; section++) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Row(
              children: <Widget>[
                SkeletonBox(width: 36, height: 36, borderRadius: AppRadius.rSm),
                SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SkeletonBox(width: 190, height: 18),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonBox(width: 90, height: 11),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const SkeletonPosterRow(height: 210, itemWidth: 112),
        ],
      ],
    );
  }
}

class _NoWatchedTitles extends StatelessWidget {
  const _NoWatchedTitles();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      key: const Key('recommendations-no-favourites'),
      icon: Icons.favorite_border_rounded,
      title: 'Watch a few titles first',
      message:
          'Mark a title watched in For You or your library, then come back. We’ll build rows like “Because you loved…” from your watch history — rating or loving titles helps them rise to the top.',
      actionLabel: 'Find titles in For You',
      onAction: () => context.go('/for-you'),
    );
  }
}

class _NoFreshRows extends StatelessWidget {
  const _NoFreshRows({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      key: const Key('recommendations-empty'),
      icon: Icons.auto_awesome_outlined,
      title: 'No new picks yet',
      message:
          'TMDB didn’t return anything new for your watched titles that isn’t already in your library. Watch or rate a few more titles, then refresh.',
      actionLabel: 'Refresh',
      onAction: onRefresh,
    );
  }
}
