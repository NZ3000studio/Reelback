import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/tonight_pick.dart';

/// Tonight's Pick card: choose a mood and time available, get one suggestion
/// from the Watch soon queue first, then the wider watchlist.
class TonightPicker extends StatelessWidget {
  const TonightPicker({
    super.key,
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
                      'Pick a mood and how long you have. We’ll choose from Watch soon first, then your watchlist.',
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
                      entry.isWatchSoon
                          ? 'Watch soon pick'
                          : suggestion.mood == TonightMood.any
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
