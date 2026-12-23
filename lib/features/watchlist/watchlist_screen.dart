import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/tonight_pick.dart';
import '../../state/providers.dart';

/// Watchlist tab: everything the user wants to watch, plus Tonight's Pick
/// (choose a mood and how much time you have, get one suggestion).
class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  TonightMood _mood = TonightMood.any;
  int _availableMinutes = 90;
  TonightSuggestion? _suggestion;
  final Set<String> _excluded = <String>{};

  void _pick(List<LibraryEntry> entries) {
    final suggestion = pickTonight(
      entries,
      mood: _mood,
      availableMinutes: _availableMinutes,
      excludeKeys: _excluded,
    );
    if (suggestion == null) {
      showAppSnackBar(
        context,
        'Add a title to your watchlist first — For You is a good place to start.',
      );
      return;
    }
    setState(() {
      _suggestion = suggestion;
      // Avoid repeating the same suggestion until the rest are exhausted.
      if (_excluded.length + 1 >= entries.length) {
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

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(watchlistEntriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Watchlist')),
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
              onAction: () => context.go('/for-you'),
            );
          }
          return CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: _TonightPicker(
                    mood: _mood,
                    minutes: _availableMinutes,
                    suggestion: _suggestion,
                    onMood: _setMood,
                    onMinutes: _setMinutes,
                    onPick: () => _pick(items),
                    onOpen: (entry) => openTitle(
                      context,
                      mediaType: entry.mediaType,
                      tmdbId: entry.tmdbId,
                      posterPath: entry.posterPath,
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
          return PosterTile(
            key: Key('watchlist-item-${entry.key}'),
            posterPath: entry.posterPath,
            title: entry.title,
            subtitle: subtitle.isEmpty ? null : subtitle,
            badge: entry.loved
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
          );
        }, childCount: entries.length),
      ),
    );
  }
}

class _TonightPicker extends StatelessWidget {
  const _TonightPicker({
    required this.mood,
    required this.minutes,
    required this.suggestion,
    required this.onMood,
    required this.onMinutes,
    required this.onPick,
    required this.onOpen,
  });

  final TonightMood mood;
  final int minutes;
  final TonightSuggestion? suggestion;
  final ValueChanged<TonightMood> onMood;
  final ValueChanged<int> onMinutes;
  final VoidCallback onPick;
  final ValueChanged<LibraryEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final hint = suggestion == null;

    return AppCard(
      key: const Key('tonight-picker'),
      padding: const EdgeInsets.all(AppSpacing.lg),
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
                  Icons.nightlight_round_rounded,
                  color: tokens.accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Tonight’s Pick', style: texts.titleLarge),
                    Text(
                      'Pick a mood and how long you have. We’ll choose one from your watchlist.',
                      style: texts.bodySmall?.copyWith(color: tokens.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'MOOD',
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
              for (final option in TonightMood.values)
                ChoiceChip(
                  key: Key('tonight-mood-${option.key}'),
                  label: Text(option.label),
                  selected: mood == option,
                  onSelected: (_) => onMood(option),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'TIME AVAILABLE',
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
              for (final option in tonightTimeOptions)
                ChoiceChip(
                  key: Key('tonight-time-$option'),
                  label: Text(tonightTimeLabel(option)),
                  selected: minutes == option,
                  onSelected: (_) => onMinutes(option),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('tonight-pick-button'),
              onPressed: onPick,
              icon: Icon(
                hint ? Icons.auto_awesome_rounded : Icons.casino_rounded,
                size: 20,
              ),
              label: Text(hint ? 'Pick for tonight' : 'Give me another idea'),
            ),
          ),
          if (suggestion != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            _SuggestionCard(
              suggestion: suggestion!,
              onOpen: () => onOpen(suggestion!.entry),
            ),
          ],
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.suggestion, required this.onOpen});

  final TonightSuggestion suggestion;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final entry = suggestion.entry;
    final meta = <String>[
      if (entry.releaseYear != null) '${entry.releaseYear}',
      if (entry.mediaType == MediaType.tv) 'TV',
      if (entry.genres.isNotEmpty) entry.genres.take(2).join(' · '),
    ].join(' · ');

    return Container(
      key: const Key('tonight-suggestion'),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.background.withValues(alpha: 0.5),
        borderRadius: AppRadius.rMd,
        border: Border.all(color: tokens.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 78,
                child: AspectRatio(
                  aspectRatio: 2 / 3,
                  child: PosterImage(posterPath: entry.posterPath),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      suggestion.mood == TonightMood.any
                          ? 'Tonight’s wildcard'
                          : 'Your ${suggestion.mood.shortLabel.toLowerCase()} pick',
                      style: texts.labelSmall?.copyWith(
                        color: tokens.accent,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      entry.title,
                      style: texts.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (meta.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        meta,
                        style: texts.bodySmall?.copyWith(color: tokens.muted),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      suggestion.reason,
                      key: const Key('tonight-suggestion-reason'),
                      style: texts.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.tonalIcon(
              key: const Key('tonight-suggestion-open'),
              onPressed: onOpen,
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text('Open title'),
            ),
          ),
        ],
      ),
    );
  }
}
