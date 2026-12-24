import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/taste.dart';
import '../../state/providers.dart';

/// Taste DNA: hours, top genres/actors/directors/decades, charts and a
/// shareable image card.
class TasteScreen extends ConsumerStatefulWidget {
  const TasteScreen({super.key});

  @override
  ConsumerState<TasteScreen> createState() => _TasteScreenState();
}

class _TasteScreenState extends ConsumerState<TasteScreen> {
  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share(TasteDna dna) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Share card is not ready');
      }
      final image = await boundary.toImage(pixelRatio: 2.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final bytes = data?.buffer.asUint8List();
      if (bytes == null || bytes.isEmpty) {
        throw StateError('Could not render share card');
      }
      await ref
          .read(appFilesProvider)
          .shareBytes(
            fileName: 'reelback-taste-dna.png',
            bytes: bytes,
            mimeType: 'image/png',
            text:
                'My Taste DNA on Reelback: ${dna.watchedCount} titles and ${formatHours(dna.totalHours)} watched.',
          );
      if (!mounted) return;
      showAppSnackBar(context, 'Taste DNA card ready to share.');
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not build the share card. Try again.');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final watchedAsync = ref.watch(watchedEntriesProvider);
    final dna = ref.watch(tasteDnaProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Taste DNA')),
      body: watchedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(
          message: 'Could not read your library from this device.',
          onRetry: () => ref.invalidate(watchedEntriesProvider),
        ),
        data: (_) {
          if (dna.isEmpty) {
            return EmptyState(
              icon: Icons.biotech_rounded,
              title: 'No taste data yet',
              message:
                  'Mark a few movies or shows as watched and your Taste DNA will start to take shape — hours, genres, actors, directors and decades.',
              actionLabel: 'Open For You',
              onAction: () => context.go('/for-you'),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xl,
            ),
            children: <Widget>[
              _StatsGrid(dna: dna),
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(
                title: 'Your card',
                subtitle: 'A snapshot made to share.',
              ),
              RepaintBoundary(
                key: _cardKey,
                child: _TasteShareCard(dna: dna),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('taste-share'),
                  onPressed: _sharing ? null : () => _share(dna),
                  icon: _sharing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.ios_share_rounded, size: 20),
                  label: Text(_sharing ? 'Building card…' : 'Share image card'),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionHeader(
                title: 'Top genres',
                subtitle: 'What you reach for most.',
              ),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (dna.topGenres.isNotEmpty)
                      SizedBox(
                        height: 168,
                        child: _GenreChart(slices: dna.topGenres),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: <Widget>[
                        for (final slice in dna.topGenres)
                          Chip(
                            label: Text('${slice.label} · ${slice.percent}%'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _BreakdownSection(
                title: 'Top actors',
                subtitle: 'Faces you keep coming back to.',
                slices: dna.topActors,
                emptyMessage: 'No cast details yet.',
              ),
              const SizedBox(height: AppSpacing.lg),
              _BreakdownSection(
                title: 'Top directors',
                subtitle: 'Whose vision shaped your watching.',
                slices: dna.topDirectors,
                emptyMessage: 'No director details yet.',
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(
                title: 'By decade',
                subtitle: 'When the things you watch were made.',
              ),
              AppCard(
                child: SizedBox(
                  height: 190,
                  child: _DecadeChart(slices: dna.decades),
                ),
              ),
              if (dna.topLanguages.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                _BreakdownSection(
                  title: 'Languages',
                  subtitle: 'Original languages across your library.',
                  slices: dna.topLanguages,
                  emptyMessage: 'No language details yet.',
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.dna});

  final TasteDna dna;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final rating = dna.averageRating;
    return AppCard(
      key: const Key('taste-stats'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'TIME WELL SPENT',
            style: texts.labelSmall?.copyWith(
              color: tokens.muted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                formatHours(dna.totalHours),
                key: const Key('taste-total-hours'),
                style: texts.displaySmall?.copyWith(
                  color: tokens.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'watched',
                  style: texts.bodyMedium?.copyWith(color: tokens.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            '${formatHours(dna.movieHours)} in movies · ${formatHours(dna.tvHours)} in TV',
            style: texts.bodySmall?.copyWith(color: tokens.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              _StatChip(
                icon: Icons.movie_outlined,
                label: '${dna.movieCount} movies',
              ),
              _StatChip(icon: Icons.tv_rounded, label: '${dna.tvCount} shows'),
              if (dna.episodeCount > 0)
                _StatChip(
                  icon: Icons.playlist_play_rounded,
                  label: '${dna.episodeCount} episodes',
                ),
              if (rating != null)
                _StatChip(
                  icon: Icons.star_rounded,
                  label: '${(rating * 2).toStringAsFixed(1)}/10 avg rating',
                ),
              if (dna.lovedCount > 0)
                _StatChip(
                  icon: Icons.favorite_rounded,
                  label: '${dna.lovedCount} loved',
                ),
              if (dna.rewatchCount > 0)
                _StatChip(
                  icon: Icons.replay_rounded,
                  label:
                      '${dna.rewatchCount} ${dna.rewatchCount == 1 ? 'rewatch' : 'rewatches'}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.background.withValues(alpha: 0.45),
        borderRadius: AppRadius.rPill,
        border: Border.all(color: tokens.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: tokens.accent),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: context.texts.labelMedium),
        ],
      ),
    );
  }
}

/// The image that gets captured and shared.
class _TasteShareCard extends StatelessWidget {
  const _TasteShareCard({required this.dna});

  final TasteDna dna;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final topGenres = dna.topGenres.take(4).toList();
    final topDecade = dna.topDecade;
    final topActor = dna.topActor;
    final topDirector = dna.topDirector;
    final language = dna.topLanguages.isEmpty
        ? null
        : dna.topLanguages.first.label;

    return Container(
      key: const Key('taste-card'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.rLg,
        border: Border.all(color: tokens.accent.withValues(alpha: 0.45)),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[
            tokens.accent.withValues(alpha: 0.24),
            tokens.surfaceRaised,
            tokens.background,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.local_fire_department_rounded, color: tokens.accent),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'REELBACK · TASTE DNA',
                  style: texts.labelSmall?.copyWith(
                    color: tokens.accent,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            formatHours(dna.totalHours),
            style: texts.displayLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            'of movies & shows remembered across ${dna.watchedCount} '
            '${dna.watchedCount == 1 ? 'title' : 'titles'}',
            style: texts.bodyMedium?.copyWith(color: tokens.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              for (final slice in topGenres)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.accent.withValues(alpha: 0.16),
                    borderRadius: AppRadius.rPill,
                  ),
                  child: Text(
                    slice.label,
                    style: texts.labelMedium?.copyWith(color: tokens.accent),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _CardLine(label: 'Top decade', value: topDecade ?? '—'),
          if (topActor != null)
            _CardLine(label: 'Most-watched actor', value: topActor),
          if (topDirector != null)
            _CardLine(label: 'Favourite director', value: topDirector),
          if (language != null)
            _CardLine(label: 'Top language', value: language),
          const SizedBox(height: AppSpacing.sm),
          Divider(color: tokens.outline),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Every movie and show I’ve ever watched, in one place.',
            style: texts.bodySmall?.copyWith(color: tokens.muted),
          ),
        ],
      ),
    );
  }
}

class _CardLine extends StatelessWidget {
  const _CardLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: texts.bodySmall?.copyWith(color: tokens.muted),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: texts.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _GenreChart extends StatelessWidget {
  const _GenreChart({required this.slices});

  final List<TasteSlice> slices;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final colors = <Color>[
      tokens.accent,
      tokens.star,
      tokens.success,
      context.scheme.secondary,
      tokens.muted,
      tokens.accent.withValues(alpha: 0.55),
    ];
    final top = slices.take(5).toList();
    final restCount = slices.skip(5).fold<int>(0, (sum, s) => sum + s.count);
    final allCount = slices.fold<int>(0, (sum, s) => sum + s.count);
    final sections = <PieChartSectionData>[
      for (var i = 0; i < top.length; i++)
        PieChartSectionData(
          value: top[i].count.toDouble(),
          title: '${top[i].percent}%',
          color: colors[i % colors.length],
          radius: 46,
          titleStyle: texts.labelSmall?.copyWith(
            color: i == 0 ? tokens.onAccent : Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      if (restCount > 0)
        PieChartSectionData(
          value: restCount.toDouble(),
          title: '',
          color: tokens.outline,
          radius: 36,
        ),
    ];
    final total = allCount == 0 ? 1 : allCount;

    return Row(
      children: <Widget>[
        SizedBox(
          width: 150,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              PieChart(
                PieChartData(
                  sections: sections,
                  sectionsSpace: 2,
                  centerSpaceRadius: 30,
                  startDegreeOffset: -90,
                  pieTouchData: PieTouchData(enabled: false),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('${slices.length}', style: texts.titleMedium),
                  Text(
                    slices.length == 1 ? 'genre' : 'genres',
                    style: texts.labelSmall?.copyWith(color: tokens.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (var i = 0; i < top.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: colors[i % colors.length],
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          top[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: texts.bodySmall?.copyWith(
                            color: context.scheme.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        '${(top[i].count / total * 100).round()}%',
                        style: texts.labelSmall?.copyWith(color: tokens.muted),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BreakdownSection extends StatelessWidget {
  const _BreakdownSection({
    required this.title,
    required this.subtitle,
    required this.slices,
    required this.emptyMessage,
  });

  final String title;
  final String subtitle;
  final List<TasteSlice> slices;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final maxCount = slices.isEmpty
        ? 1
        : slices.map((s) => s.count).reduce((a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(title: title, subtitle: subtitle),
        AppCard(
          child: slices.isEmpty
              ? Text(
                  emptyMessage,
                  style: texts.bodySmall?.copyWith(color: tokens.muted),
                )
              : Column(
                  children: <Widget>[
                    for (var i = 0; i < slices.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: i == slices.length - 1 ? 0 : AppSpacing.sm,
                        ),
                        child: Row(
                          children: <Widget>[
                            SizedBox(
                              width: 24,
                              child: Text(
                                '${i + 1}',
                                style: texts.labelMedium?.copyWith(
                                  color: tokens.accent,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Text(
                                          slices[i].label,
                                          style: texts.titleSmall,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Text(
                                        '${slices[i].count}',
                                        style: texts.labelMedium?.copyWith(
                                          color: tokens.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  ClipRRect(
                                    borderRadius: AppRadius.rPill,
                                    child: LinearProgressIndicator(
                                      value: slices[i].count / maxCount,
                                      minHeight: 6,
                                      backgroundColor: tokens.outline,
                                      color: i == 0
                                          ? tokens.accent
                                          : tokens.accent.withValues(
                                              alpha: 0.55,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _DecadeChart extends StatelessWidget {
  const _DecadeChart({required this.slices});

  final List<TasteSlice> slices;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    if (slices.isEmpty) {
      return Center(
        child: Text(
          'Add release years to see your decade mix.',
          style: texts.bodySmall?.copyWith(color: tokens.muted),
        ),
      );
    }
    final maxCount = slices.map((s) => s.count).reduce((a, b) => a > b ? a : b);
    return BarChart(
      BarChartData(
        maxY: maxCount.toDouble() * 1.15,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final index = value.round();
                if (index < 0 || index >= slices.length) {
                  return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    slices[index].label,
                    style: texts.labelSmall?.copyWith(color: tokens.muted),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: <BarChartGroupData>[
          for (var i = 0; i < slices.length; i++)
            BarChartGroupData(
              x: i,
              barRods: <BarChartRodData>[
                BarChartRodData(
                  toY: slices[i].count.toDouble(),
                  color: tokens.accent,
                  width: slices.length > 8 ? 10 : 16,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxCount.toDouble() * 1.15,
                    color: tokens.outline.withValues(alpha: 0.35),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
