import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/when_sheet.dart';
import '../../data/feed_service.dart';
import '../../data/tmdb/tmdb_client.dart';
import '../../data/tmdb/tmdb_models.dart';
import '../../domain/models.dart';
import '../../state/feed_controller.dart';
import '../../state/providers.dart';

/// A short confirmation banner shown at the top of the feed after an answer.
class _FeedNotice {
  const _FeedNotice({
    required this.id,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.icon = Icons.check_circle_rounded,
    this.color,
  });

  final int id;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData icon;
  final Color? color;
}

/// For You: "Did you watch this?" — a full-screen vertical feed of guesses.
///
/// - Swipe up/down to move through cards, right = Watched, left = Not seen,
///   double-tap = Watched + loved.
/// - Big buttons for every answer, undo for the last one.
/// - After Watched, a compact quick panel (rating, when, TV seasons) slides
///   down from the top without covering the answer buttons. Tapping anywhere
///   outside it — or taking any other action — dismisses it immediately.
/// - Other answers show a slim top banner with Undo that also clears on the
///   next touch anywhere on the screen.
class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  Offset _drag = Offset.zero;
  bool _busy = false;
  int _direction = 1;
  bool _showHints = true;
  Timer? _quickTimer;
  Timer? _noticeTimer;
  String? _quickKey;
  _FeedNotice? _notice;
  int _noticeId = 0;

  bool get _dragging => _drag != Offset.zero;

  @override
  void dispose() {
    _quickTimer?.cancel();
    _noticeTimer?.cancel();
    super.dispose();
  }

  void _scheduleQuickDismiss() {
    _quickTimer?.cancel();
    _quickTimer = Timer(const Duration(seconds: 10), () {
      if (!mounted) return;
      ref.read(feedControllerProvider.notifier).dismissQuickPanel();
    });
  }

  void _hideNotice() {
    _noticeTimer?.cancel();
    _noticeTimer = null;
    if (_notice == null || !mounted) return;
    setState(() => _notice = null);
  }

  void _showNotice(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    IconData icon = Icons.check_circle_rounded,
    Color? color,
  }) {
    if (!mounted) return;
    _noticeTimer?.cancel();
    setState(() {
      _notice = _FeedNotice(
        id: ++_noticeId,
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
        icon: icon,
        color: color,
      );
    });
    _noticeTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      _hideNotice();
    });
  }

  void _handleNoticeAction() {
    final action = _notice?.onAction;
    _hideNotice();
    action?.call();
  }

  Future<void> _answer(EntryStatus status, {bool loved = false}) async {
    if (_busy) return;
    final session = ref.read(feedControllerProvider).value;
    final item = session?.current;
    if (item == null) return;
    _hideNotice();
    ref.read(feedControllerProvider.notifier).dismissQuickPanel();
    if (loved) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _busy = true;
      _drag = Offset.zero;
      _showHints = false;
    });
    try {
      final saved = await ref
          .read(feedControllerProvider.notifier)
          .answerCurrent(status: status, loved: loved);
      if (!mounted || saved == null) return;
      if (status == EntryStatus.watched) {
        _hideNotice();
        _scheduleQuickDismiss();
      } else {
        final label = switch (status) {
          EntryStatus.want => 'Added to watchlist',
          EntryStatus.notSeen => 'Noted: haven’t seen it',
          EntryStatus.notInterested => 'Noted: not interested',
          EntryStatus.watched => 'Marked as watched',
        };
        final icon = switch (status) {
          EntryStatus.want => Icons.bookmark_added_rounded,
          EntryStatus.notSeen => Icons.visibility_off_outlined,
          EntryStatus.notInterested => Icons.block_rounded,
          EntryStatus.watched => Icons.check_circle_rounded,
        };
        final color = switch (status) {
          EntryStatus.want => context.tokens.accent,
          EntryStatus.notSeen => context.tokens.muted,
          EntryStatus.notInterested => context.tokens.muted,
          EntryStatus.watched => context.tokens.success,
        };
        _showNotice(
          '$label · ${item.candidate.title}',
          actionLabel: 'Undo',
          onAction: _undo,
          icon: icon,
          color: color,
        );
      }
    } catch (_) {
      if (!mounted) return;
      _showNotice(
        'Could not save that. Please try again.',
        icon: Icons.error_outline_rounded,
        color: context.tokens.danger,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _undo() async {
    final session = ref.read(feedControllerProvider).value;
    final undo = session?.lastUndo;
    if (session == null || undo == null || _busy) return;
    HapticFeedback.mediumImpact();
    _hideNotice();
    _quickTimer?.cancel();
    await ref.read(feedControllerProvider.notifier).undo();
    if (!mounted) return;
    _showNotice(
      'Restored “${undo.item.candidate.title}”',
      icon: Icons.undo_rounded,
      color: context.tokens.accent,
    );
  }

  Future<void> _goNext() async {
    if (_busy) return;
    final before = ref.read(feedControllerProvider).value;
    if (before == null) return;
    _hideNotice();
    HapticFeedback.selectionClick();
    setState(() {
      _direction = 1;
      _drag = Offset.zero;
    });
    await ref.read(feedControllerProvider.notifier).next();
  }

  void _goPrevious() {
    if (_busy) return;
    final before = ref.read(feedControllerProvider).value;
    if (before == null || !before.canGoPrevious) return;
    _hideNotice();
    HapticFeedback.selectionClick();
    setState(() {
      _direction = -1;
      _drag = Offset.zero;
    });
    ref.read(feedControllerProvider.notifier).previous();
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final dx = _drag.dx;
    final velocity = details.primaryVelocity ?? 0;
    if (dx > 90 || velocity > 700) {
      _answer(EntryStatus.watched);
    } else if (dx < -90 || velocity < -700) {
      _answer(EntryStatus.notSeen);
    } else {
      setState(() => _drag = Offset.zero);
    }
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    final dy = _drag.dy;
    final velocity = details.primaryVelocity ?? 0;
    if (dy < -80 || velocity < -560) {
      _goNext();
    } else if (dy > 80 || velocity > 560) {
      _goPrevious();
    } else {
      setState(() => _drag = Offset.zero);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<FeedSession>>(feedControllerProvider, (
      previous,
      next,
    ) {
      final quick = next.value?.quickEntry;
      if (quick?.key == _quickKey) return;
      _quickKey = quick?.key;
      _quickTimer?.cancel();
      if (quick != null) _scheduleQuickDismiss();
    });

    final async = ref.watch(feedControllerProvider);
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: Colors.black,
      body: async.when(
        loading: () => const _FeedLoading(),
        error: (error, stack) => _FeedError(
          error: error,
          onRetry: () => ref
              .read(feedControllerProvider.notifier)
              .refresh(forceRefresh: false),
        ),
        data: (session) {
          if (session.items.isEmpty) {
            if (session.loadingMore) {
              return const _FeedLoading(message: 'Finding more for you…');
            }
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                _FeedEmpty(
                  onRetry: () => ref
                      .read(feedControllerProvider.notifier)
                      .refresh(forceRefresh: true),
                ),
                _buildTopOverlay(context, session),
              ],
            );
          }
          final genreMap =
              ref.watch(genreMapProvider).value ?? const <int, String>{};
          return _buildSession(context, session, genreMap, tokens);
        },
      ),
    );
  }

  Widget _buildSession(
    BuildContext context,
    FeedSession session,
    Map<int, String> genreMap,
    ReelbackTokens tokens,
  ) {
    final item = session.current!;
    final candidate = item.candidate;
    final artwork = candidate.backdropPath ?? candidate.posterPath;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          child: KeyedSubtree(
            key: ValueKey<String>('bg-${item.key}'),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                BackdropImage(backdropPath: artwork),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Colors.black.withValues(alpha: 0.62),
                        Colors.black.withValues(alpha: 0.12),
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.94),
                      ],
                      stops: const <double>[0, 0.28, 0.58, 1],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: <Widget>[
              _TopBar(
                canUndo: session.lastUndo != null && !_busy,
                onUndo: _undo,
                onRefresh: () {
                  HapticFeedback.selectionClick();
                  _hideNotice();
                  ref.read(feedControllerProvider.notifier).dismissQuickPanel();
                  ref
                      .read(feedControllerProvider.notifier)
                      .refresh(forceRefresh: false);
                },
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _buildCard(context, item, genreMap),
                ),
              ),
            ],
          ),
        ),
        _buildTopOverlay(context, session),
      ],
    );
  }

  /// Top-anchored overlay for the quick panel and confirmation notices.
  /// Both slide in from above and dismiss on the next tap outside.
  Widget _buildTopOverlay(BuildContext context, FeedSession session) {
    final quickEntry = session.quickEntry;
    final quickItem = session.quickItem;
    final notice = _notice;
    final String childKey;
    final Widget child;

    if (quickEntry != null && quickItem != null) {
      childKey = 'quick-${quickEntry.key}';
      child = _QuickPanel(
        key: ValueKey<String>(childKey),
        entry: quickEntry,
        item: quickItem,
      );
    } else if (notice != null) {
      childKey = 'notice-${notice.id}';
      child = TapRegion(
        key: ValueKey<String>(childKey),
        onTapOutside: (_) => _hideNotice(),
        child: _FeedNoticeBanner(notice: notice, onAction: _handleNoticeAction),
      );
    } else {
      childKey = 'overlay-none';
      child = const SizedBox.shrink();
    }

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            52,
            AppSpacing.md,
            0,
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final slide =
                  Tween<Offset>(
                    begin: const Offset(0, -0.45),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  );
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: KeyedSubtree(
              key: ValueKey<String>(childKey),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[child],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    FeedItem item,
    Map<int, String> genreMap,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    final dx = _busy ? 0.0 : _drag.dx;
    final dy = _busy ? 0.0 : _drag.dy;
    final rightProgress = (dx / 90).clamp(0.0, 1.0);
    final leftProgress = (-dx / 90).clamp(0.0, 1.0);

    final body = FutureBuilder<TmdbDetails>(
      key: ValueKey<String>(item.key),
      future: ref.read(feedServiceProvider).detailsFor(item.candidate),
      builder: (context, snapshot) {
        return _FeedCardBody(
          item: item,
          details: snapshot.data,
          genreMap: genreMap,
          busy: _busy,
          showHints: _showHints,
          onWatched: () => _answer(EntryStatus.watched),
          onLoved: () => _answer(EntryStatus.watched, loved: true),
          onNotSeen: () => _answer(EntryStatus.notSeen),
          onWant: () => _answer(EntryStatus.want),
          onNotInterested: () => _answer(EntryStatus.notInterested),
        );
      },
    );

    final sliding = AnimatedSlide(
      offset: Offset(
        (dx / width).clamp(-0.4, 0.4),
        (dy / 640).clamp(-0.28, 0.28),
      ),
      duration: _dragging ? Duration.zero : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: _busy
            ? null
            : () => _answer(EntryStatus.watched, loved: true),
        onHorizontalDragUpdate: (details) {
          if (_busy) return;
          setState(() {
            _drag = Offset(_drag.dx + details.delta.dx, 0);
          });
        },
        onHorizontalDragEnd: _onHorizontalDragEnd,
        onVerticalDragUpdate: (details) {
          if (_busy) return;
          setState(() {
            _drag = Offset(0, _drag.dy + details.delta.dy);
          });
        },
        onVerticalDragEnd: _onVerticalDragEnd,
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: body),
            if (rightProgress > 0.02)
              Positioned(
                top: 28,
                left: 28,
                child: _SwipeStamp(
                  icon: Icons.check_rounded,
                  label: 'Watched',
                  color: AppColors.success,
                  opacity: rightProgress,
                ),
              ),
            if (leftProgress > 0.02)
              Positioned(
                top: 28,
                right: 28,
                child: _SwipeStamp(
                  icon: Icons.close_rounded,
                  label: 'Not seen',
                  color: AppColors.danger,
                  opacity: leftProgress,
                ),
              ),
          ],
        ),
      ),
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final begin = Offset(0, 0.1 * _direction);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: animation.drive(
              Tween<Offset>(begin: begin, end: Offset.zero),
            ),
            child: child,
          ),
        );
      },
      child: sliding,
    );
  }
}

class _FeedCardBody extends StatelessWidget {
  const _FeedCardBody({
    required this.item,
    required this.details,
    required this.genreMap,
    required this.busy,
    required this.showHints,
    required this.onWatched,
    required this.onLoved,
    required this.onNotSeen,
    required this.onWant,
    required this.onNotInterested,
  });

  final FeedItem item;
  final TmdbDetails? details;
  final Map<int, String> genreMap;
  final bool busy;
  final bool showHints;
  final VoidCallback onWatched;
  final VoidCallback onLoved;
  final VoidCallback onNotSeen;
  final VoidCallback onWant;
  final VoidCallback onNotInterested;

  @override
  Widget build(BuildContext context) {
    final candidate = item.candidate;
    final tokens = context.tokens;
    final texts = context.texts;

    final genreNames = details != null && details!.genres.isNotEmpty
        ? details!.genres.map((g) => g.name).toList()
        : candidate.genreIds
              .map((id) => genreMap[id])
              .whereType<String>()
              .toList();
    final metaParts = <String>[
      if (candidate.releaseYear != null) '${candidate.releaseYear}',
      if (genreNames.isNotEmpty) genreNames.take(2).join(' · '),
      if (candidate.mediaType == MediaType.movie &&
          details?.runtime != null &&
          details!.runtime! > 0)
        formatRuntime(details!.runtime)
      else if (candidate.mediaType == MediaType.tv &&
          details?.numberOfSeasons != null)
        details!.numberOfSeasons == 1
            ? '1 season'
            : '${details!.numberOfSeasons} seasons',
      if (candidate.mediaType == MediaType.tv) 'TV',
    ];
    final castNames =
        details?.cast.take(3).map((c) => c.name).toList() ?? const <String>[];
    final overview = (details?.summary.overview ?? candidate.overview ?? '')
        .trim();
    final rating = candidate.voteAverage;
    final hasVotes = candidate.voteCount >= 10;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _ReasonPill(item: item),
              const SizedBox(height: AppSpacing.md),
              Text(
                candidate.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: texts.headlineLarge?.copyWith(
                  fontSize: 34,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: Colors.white,
                  shadows: const <Shadow>[
                    Shadow(
                      color: Colors.black54,
                      blurRadius: 18,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      metaParts.join('  ·  '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: texts.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (hasVotes) ...<Widget>[
                    const SizedBox(width: AppSpacing.sm),
                    Icon(Icons.star_rounded, size: 16, color: AppColors.star),
                    const SizedBox(width: 2),
                    Text(
                      rating.toStringAsFixed(1),
                      style: texts.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (castNames.isNotEmpty)
                Text(
                  'With ${castNames.join(', ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: texts.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                )
              else if (details == null)
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 2),
                  child: SkeletonBox(
                    width: 180,
                    height: 11,
                    borderRadius: AppRadius.rPill,
                  ),
                ),
              if (overview.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  overview,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: texts.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.82),
                    height: 1.38,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: _FeedActionButton(
                  buttonKey: const Key('feed-not-seen'),
                  icon: Icons.visibility_off_outlined,
                  label: 'Not seen',
                  onTap: busy ? null : onNotSeen,
                ),
              ),
              Expanded(
                child: _FeedActionButton(
                  buttonKey: const Key('feed-want'),
                  icon: Icons.bookmark_add_outlined,
                  label: 'Want',
                  onTap: busy ? null : onWant,
                ),
              ),
              Expanded(
                child: _FeedActionButton(
                  buttonKey: const Key('feed-watched'),
                  icon: Icons.check_rounded,
                  label: 'Watched',
                  primary: true,
                  onTap: busy ? null : onWatched,
                ),
              ),
              Expanded(
                child: _FeedActionButton(
                  buttonKey: const Key('feed-not-interested'),
                  icon: Icons.block_rounded,
                  label: 'Not for me',
                  onTap: busy ? null : onNotInterested,
                ),
              ),
            ],
          ),
        ),
        if (showHints)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  Icons.swipe_rounded,
                  size: 14,
                  color: Colors.white.withValues(alpha: 0.55),
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    'Swipe right = Watched · left = Not seen · double-tap to love',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: texts.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          const SizedBox(height: AppSpacing.xs),
        if (busy)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: tokens.accent,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ReasonPill extends StatelessWidget {
  const _ReasonPill({required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = item.isWildcard
        ? 'Wildcard · ${item.primaryReason}'
        : item.primaryReason;
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: AppRadius.rPill,
        border: Border.all(
          color: item.isWildcard
              ? Colors.white.withValues(alpha: 0.3)
              : tokens.accent.withValues(alpha: 0.65),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            item.isWildcard
                ? Icons.casino_outlined
                : Icons.auto_awesome_rounded,
            size: 14,
            color: item.isWildcard ? Colors.white70 : tokens.accent,
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.texts.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeStamp extends StatelessWidget {
  const _SwipeStamp({
    required this.icon,
    required this.label,
    required this.color,
    required this.opacity,
  });

  final IconData icon;
  final String label;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: 0.8 + opacity * 0.2,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: AppRadius.rMd,
            border: Border.all(color: color, width: 2.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, color: color, size: 26),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: context.texts.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedActionButton extends StatelessWidget {
  const _FeedActionButton({
    this.buttonKey,
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final Key? buttonKey;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final size = primary ? 60.0 : 52.0;
    final background = primary
        ? tokens.accent
        : Colors.black.withValues(alpha: 0.5);
    final foreground = primary ? AppColors.emberInk : Colors.white;
    return Semantics(
      button: true,
      label: label,
      enabled: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: buttonKey,
          borderRadius: AppRadius.rLg,
          onTap: onTap,
          child: SizedBox(
            height: 86,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: background,
                    shape: BoxShape.circle,
                    border: primary
                        ? null
                        : Border.all(
                            color: Colors.white.withValues(alpha: 0.32),
                          ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: primary ? 32 : 25, color: foreground),
                ),
                const SizedBox(height: AppSpacing.xs + 1),
                SizedBox(
                  width: 84,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: context.texts.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontWeight: FontWeight.w700,
                      ),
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
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.canUndo,
    required this.onUndo,
    required this.onRefresh,
  });

  final bool canUndo;
  final VoidCallback onUndo;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
        0,
      ),
      child: Row(
        children: <Widget>[
          const ReelbackMark(size: 30, glow: false),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'For You',
              style: context.texts.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (canUndo)
            TextButton.icon(
              key: const Key('feed-undo'),
              onPressed: onUndo,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.black.withValues(alpha: 0.45),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                ),
                minimumSize: const Size(48, AppSpacing.touch),
              ),
              icon: const Icon(Icons.undo_rounded, size: 18),
              label: const Text('Undo'),
            ),
          const SizedBox(width: AppSpacing.xs),
          Material(
            color: Colors.black.withValues(alpha: 0.45),
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              key: const Key('feed-refresh'),
              tooltip: 'Refresh feed',
              onPressed: onRefresh,
              icon: Icon(
                Icons.refresh_rounded,
                color: Colors.white.withValues(alpha: 0.9),
                size: 20,
              ),
            ),
          ),
          if (canUndo) const SizedBox(width: AppSpacing.xs),
        ],
      ),
    );
  }
}

class _QuickPanel extends ConsumerWidget {
  const _QuickPanel({super.key, required this.entry, required this.item});

  final LibraryEntry entry;
  final FeedItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final texts = context.texts;
    final profile =
        ref.watch(appSettingsProvider).value?.profile ?? const UserProfile();
    final notifier = ref.read(feedControllerProvider.notifier);

    Future<void> save(LibraryEntry updated) async {
      HapticFeedback.selectionClick();
      await notifier.updateQuickEntry(updated);
    }

    Future<void> pickWhen() async {
      final result = await showWhenPicker(
        context,
        entry: entry,
        profile: profile,
      );
      if (result == null) return;
      await save(applyWhenResult(entry, result));
    }

    final seasonNumbers = entry.mediaType == MediaType.tv
        ? entry.regularSeasons.map((s) => s.number).toList()
        : const <int>[];
    final watchYear = DateTime.now().year;
    final age = profile.birthYear == null
        ? null
        : watchYear - profile.birthYear!;

    return TapRegion(
      onTapOutside: (_) => notifier.dismissQuickPanel(),
      child: Material(
        color: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surfaceRaised.withValues(alpha: 0.98),
            borderRadius: AppRadius.rLg,
            border: Border.all(color: tokens.outline),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: tokens.success,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Watched · ${entry.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: texts.titleSmall,
                    ),
                  ),
                  IconButton(
                    key: const Key('feed-quick-close'),
                    tooltip: 'Dismiss',
                    visualDensity: VisualDensity.compact,
                    onPressed: notifier.dismissQuickPanel,
                    icon: Icon(Icons.close_rounded, color: tokens.muted),
                  ),
                ],
              ),
              TenPointRating(
                label: 'Rate it',
                rating: entry.rating,
                compact: true,
                onChanged: (value) {
                  save(
                    entry.copyWith(rating: value, clearRating: value == null),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: <Widget>[
                    ActionChip(
                      key: const Key('feed-quick-when'),
                      avatar: Icon(
                        Icons.event_rounded,
                        size: 16,
                        color: tokens.accent,
                      ),
                      label: Text(watchWhenLabel(entry, profile)),
                      onPressed: pickWhen,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ActionChip(
                      key: const Key('feed-quick-this-year'),
                      label: const Text('This year'),
                      onPressed: () => save(
                        entry.copyWith(
                          watchYear: watchYear,
                          watchAge: age,
                          clearWatchDate: false,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ActionChip(
                      key: const Key('feed-quick-no-idea'),
                      label: const Text('No idea'),
                      onPressed: () =>
                          save(entry.copyWith(clearWatchDate: true)),
                    ),
                  ],
                ),
              ),
              if (entry.mediaType == MediaType.tv)
                FutureBuilder<TmdbDetails>(
                  future: ref
                      .read(feedServiceProvider)
                      .detailsFor(item.candidate),
                  builder: (context, snapshot) {
                    final fromDetails = snapshot.data?.seasons
                        .where((s) => s.seasonNumber > 0)
                        .map((s) => s.seasonNumber)
                        .toList();
                    final numbers =
                        (fromDetails != null && fromDetails.isNotEmpty)
                        ? fromDetails
                        : seasonNumbers;
                    if (numbers.isEmpty) return const SizedBox.shrink();
                    final whole = entry.watchedSeasons == null;
                    final watched = entry.watchedSeasons ?? const <int>[];
                    return Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: <Widget>[
                            ChoiceChip(
                              key: const Key('feed-whole-show'),
                              label: const Text('Whole show'),
                              selected: whole,
                              onSelected: (_) => save(
                                entry.copyWith(clearWatchedSeasons: true),
                              ),
                            ),
                            for (final number in numbers) ...<Widget>[
                              const SizedBox(width: AppSpacing.sm),
                              ChoiceChip(
                                key: Key('feed-season-$number'),
                                label: Text('S$number'),
                                selected: whole || watched.contains(number),
                                onSelected: (selectedNow) {
                                  List<int> next;
                                  if (whole) {
                                    next = numbers
                                        .where((n) => n != number)
                                        .toList();
                                  } else {
                                    final set = <int>{...watched};
                                    if (selectedNow) {
                                      set.add(number);
                                    } else {
                                      set.remove(number);
                                    }
                                    next = set.toList()..sort();
                                  }
                                  final allWatched = numbers.every(
                                    next.contains,
                                  );
                                  save(
                                    allWatched
                                        ? entry.copyWith(
                                            clearWatchedSeasons: true,
                                          )
                                        : entry.copyWith(watchedSeasons: next),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedNoticeBanner extends StatelessWidget {
  const _FeedNoticeBanner({required this.notice, required this.onAction});

  final _FeedNotice notice;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final hasAction = notice.actionLabel != null && notice.onAction != null;
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: tokens.surfaceRaised.withValues(alpha: 0.98),
          borderRadius: AppRadius.rLg,
          border: Border.all(color: tokens.outline),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md,
          AppSpacing.xs,
          hasAction ? AppSpacing.xs : AppSpacing.md,
          AppSpacing.xs,
        ),
        child: Row(
          children: <Widget>[
            Icon(notice.icon, size: 20, color: notice.color ?? tokens.success),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                notice.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: texts.bodyMedium,
              ),
            ),
            if (hasAction)
              TextButton(
                key: const Key('feed-notice-action'),
                onPressed: onAction,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, AppSpacing.touch),
                ),
                child: Text(notice.actionLabel!),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeedLoading extends StatelessWidget {
  const _FeedLoading({this.message = 'Finding something you’ve seen…'});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const SkeletonBox(borderRadius: BorderRadius.zero),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                Colors.black.withValues(alpha: 0.55),
                Colors.black.withValues(alpha: 0.25),
                Colors.black.withValues(alpha: 0.9),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const ReelbackMark(size: 30, glow: false),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'For You',
                      style: context.texts.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                const SkeletonBox(
                  width: 180,
                  height: 26,
                  borderRadius: AppRadius.rPill,
                ),
                const SizedBox(height: AppSpacing.md),
                const SkeletonBox(width: 260, height: 34),
                const SizedBox(height: AppSpacing.sm),
                const SkeletonBox(width: 200, height: 14),
                const SizedBox(height: AppSpacing.md),
                const SkeletonBox(height: 12),
                const SizedBox(height: AppSpacing.sm),
                const SkeletonBox(width: 240, height: 12),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: <Widget>[
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tokens.accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      message,
                      style: context.texts.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedError extends StatelessWidget {
  const _FeedError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is TmdbException
        ? (error as TmdbException).message
        : 'Could not build your feed right now.';
    return SafeArea(
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              0,
            ),
            child: Row(
              children: <Widget>[
                const ReelbackMark(size: 30, glow: false),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'For You',
                  style: context.texts.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ErrorState(
              icon: Icons.wifi_off_rounded,
              title: 'The projector jammed',
              message: message,
              onRetry: onRetry,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedEmpty extends StatelessWidget {
  const _FeedEmpty({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return SafeArea(
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              0,
            ),
            child: Row(
              children: <Widget>[
                const ReelbackMark(size: 30, glow: false),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'For You',
                  style: texts.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Icon(
                          Icons.local_movies_rounded,
                          size: 38,
                          color: tokens.accent,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'That’s everything for now',
                        textAlign: TextAlign.center,
                        style: texts.titleLarge?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'You’ve answered every guess in this batch. Add more watched titles in your Library or mark a few on the Time Machine — the more I know, the better the next guesses.',
                        textAlign: TextAlign.center,
                        style: texts.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.72),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton.icon(
                        key: const Key('feed-empty-refresh'),
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Look for more'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton.icon(
                        onPressed: () => context.go('/library'),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add titles in Library'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
