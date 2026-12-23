import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/life_in_movies.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';

enum _LifeView { year, age }

class LifeScreen extends ConsumerStatefulWidget {
  const LifeScreen({super.key});

  @override
  ConsumerState<LifeScreen> createState() => _LifeScreenState();
}

class _LifeScreenState extends ConsumerState<LifeScreen> {
  _LifeView _view = _LifeView.year;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final watchedAsync = ref.watch(watchedEntriesProvider);
    final life = ref.watch(lifeInMoviesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Life in Movies')),
      body: watchedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(
          message: 'Could not read your library from this device.',
          onRetry: () => ref.invalidate(watchedEntriesProvider),
        ),
        data: (_) {
          if (life.isEmpty) {
            return EmptyState(
              icon: Icons.timeline_rounded,
              title: 'Your timeline starts with one movie',
              message:
                  'Mark titles as watched in For You or your Library, then add a year whenever you remember it. They’ll line up here by age and year.',
              actionLabel: 'Browse your Library',
              onAction: () => context.go('/library'),
            );
          }

          final hasAges = life.moments.any((moment) => moment.age != null);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xl,
            ),
            children: <Widget>[
              _LifeHeader(life: life),
              const SizedBox(height: AppSpacing.md),
              if (hasAges)
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    ChoiceChip(
                      key: const Key('life-mode-year'),
                      label: const Text('By year'),
                      selected: _view == _LifeView.year,
                      onSelected: (_) => setState(() => _view = _LifeView.year),
                    ),
                    ChoiceChip(
                      key: const Key('life-mode-age'),
                      label: const Text('By age'),
                      selected: _view == _LifeView.age,
                      onSelected: (_) => setState(() => _view = _LifeView.age),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.md),
              if (_view == _LifeView.year || !hasAges)
                ..._buildByYear(life)
              else
                ..._buildByAge(life),
              if (life.undated.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SectionHeader(
                        title: 'Still undated',
                        subtitle:
                            'Watched, but we don’t know when yet. Add a year on any title page.',
                      ),
                      _PosterRail(entries: life.undated),
                    ],
                  ),
                ),
              if (_view == _LifeView.year &&
                  life.moments.isNotEmpty &&
                  life.undated.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: Text(
                    'Tip: add or fix a watch year on any title page to keep your timeline sharp.',
                    style: texts.bodySmall?.copyWith(color: tokens.muted),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildByYear(LifeInMovies life) {
    final widgets = <Widget>[];
    for (final moment in life.moments.reversed) {
      widgets.add(
        _TimelineSection(
          key: Key('life-year-${moment.year}'),
          title: '${moment.year}',
          subtitle: moment.age != null && moment.age! >= 0
              ? 'You were ${moment.age}'
              : '${moment.entries.length} ${moment.entries.length == 1 ? 'title' : 'titles'}',
          count: moment.entries.length,
          entries: moment.entries,
        ),
      );
    }
    return widgets;
  }

  List<Widget> _buildByAge(LifeInMovies life) {
    final byAge = <int, List<({int year, LibraryEntry entry})>>{};
    for (final moment in life.moments) {
      final age = moment.age;
      if (age == null || age < 0) continue;
      for (final entry in moment.entries) {
        byAge.putIfAbsent(age, () => <({int year, LibraryEntry entry})>[]).add((
          year: moment.year,
          entry: entry,
        ));
      }
    }
    final ages = byAge.keys.toList()..sort();
    final widgets = <Widget>[];
    for (final age in ages) {
      final rows = byAge[age]!
        ..sort((a, b) {
          final byYear = a.year.compareTo(b.year);
          if (byYear != 0) return byYear;
          return a.entry.title.compareTo(b.entry.title);
        });
      final years = rows.map((row) => row.year).toSet().toList()..sort();
      final yearLabel = years.length == 1
          ? '${years.first}'
          : '${years.first}–${years.last}';
      widgets.add(
        _TimelineSection(
          key: Key('life-age-$age'),
          title: age == 0 ? 'Age 0' : 'Age $age',
          subtitle: years.length == 1
              ? yearLabel
              : '$yearLabel · ${rows.length} titles',
          count: rows.length,
          entries: rows.map((row) => row.entry).toList(),
        ),
      );
    }
    return widgets;
  }
}

class _LifeHeader extends StatelessWidget {
  const _LifeHeader({required this.life});

  final LifeInMovies life;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final first = life.firstYear;
    final last = life.lastYear;
    final datedCount = life.moments.fold<int>(
      0,
      (sum, moment) => sum + moment.entries.length,
    );
    final span = first != null && last != null ? last - first : null;

    return AppCard(
      key: const Key('life-header'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.14),
                  borderRadius: AppRadius.rSm,
                ),
                child: Icon(Icons.movie_filter_rounded, color: tokens.accent),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Your life, in movies', style: texts.titleLarge),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      first != null && last != null
                          ? '$first → $last${span != null && span > 0 ? ' · $span years of watching' : ''}'
                          : 'A timeline of everything you’ve watched',
                      style: texts.bodySmall?.copyWith(color: tokens.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: _LifeStat(
                  value: '${life.totalCount}',
                  label: life.totalCount == 1
                      ? 'title watched'
                      : 'titles watched',
                ),
              ),
              Expanded(
                child: _LifeStat(
                  value: '$datedCount',
                  label: 'with a watch date',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LifeStat extends StatelessWidget {
  const _LifeStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          style: texts.headlineMedium?.copyWith(color: tokens.accent),
        ),
        Text(label, style: texts.bodySmall?.copyWith(color: tokens.muted)),
      ],
    );
  }
}

class _TimelineSection extends StatelessWidget {
  const _TimelineSection({
    super.key,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.entries,
  });

  final String title;
  final String subtitle;
  final int count;
  final List<LibraryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.14),
                  borderRadius: AppRadius.rPill,
                ),
                child: Text(
                  title,
                  style: texts.titleMedium?.copyWith(color: tokens.accent),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(subtitle, style: texts.bodySmall),
                    Text(
                      '$count ${count == 1 ? 'title' : 'titles'}',
                      style: texts.labelSmall?.copyWith(color: tokens.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _PosterRail(entries: entries),
        ],
      ),
    );
  }
}

class _PosterRail extends StatelessWidget {
  const _PosterRail({required this.entries});

  final List<LibraryEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Text(
        'No dated titles yet.',
        style: context.texts.bodySmall?.copyWith(color: context.tokens.muted),
      );
    }
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final entry = entries[index];
          return SizedBox(
            width: 106,
            child: PosterTile(
              key: Key('life-poster-${entry.key}'),
              posterPath: entry.posterPath,
              title: entry.title,
              subtitle: <String>[
                if (entry.releaseYear != null) '${entry.releaseYear}',
                if (entry.mediaType == MediaType.tv) 'TV',
              ].join(' · '),
              onTap: () => openTitle(
                context,
                mediaType: entry.mediaType,
                tmdbId: entry.tmdbId,
                posterPath: entry.posterPath,
              ),
            ),
          );
        },
      ),
    );
  }
}
