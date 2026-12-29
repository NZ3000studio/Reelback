import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/tmdb/tmdb_models.dart';
import '../../domain/rating.dart';
import '../theme/app_theme.dart';

/// Network poster from TMDB with disk cache, skeleton placeholder and a quiet
/// fallback when the image is missing or offline.
class PosterImage extends StatelessWidget {
  const PosterImage({
    super.key,
    this.posterPath,
    this.borderRadius = AppRadius.rMd,
  });

  final String? posterPath;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = TmdbImages.poster(posterPath);
    return ClipRRect(
      borderRadius: borderRadius,
      child: url == null
          ? const _ImageFallback(icon: Icons.movie_outlined)
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              fadeInDuration: const Duration(milliseconds: 180),
              placeholder: (context, url) =>
                  const SkeletonBox(borderRadius: BorderRadius.zero),
              errorWidget: (context, url, error) =>
                  const _ImageFallback(icon: Icons.movie_outlined),
            ),
    );
  }
}

class BackdropImage extends StatelessWidget {
  const BackdropImage({
    super.key,
    this.backdropPath,
    this.borderRadius = BorderRadius.zero,
  });

  final String? backdropPath;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = TmdbImages.backdrop(backdropPath);
    return ClipRRect(
      borderRadius: borderRadius,
      child: url == null
          ? const _ImageFallback(icon: Icons.panorama_rounded)
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              fadeInDuration: const Duration(milliseconds: 220),
              placeholder: (context, url) =>
                  const SkeletonBox(borderRadius: BorderRadius.zero),
              errorWidget: (context, url, error) =>
                  const _ImageFallback(icon: Icons.panorama_rounded),
            ),
    );
  }
}

class ProfileImage extends StatelessWidget {
  const ProfileImage({
    super.key,
    required this.name,
    this.profilePath,
    this.radius = 34,
  });

  final String name;
  final String? profilePath;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = TmdbImages.profile(profilePath);
    return ClipOval(
      child: SizedBox(
        width: radius * 2,
        height: radius * 2,
        child: url == null
            ? _InitialsAvatar(name: name)
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    const SkeletonBox(borderRadius: BorderRadius.zero),
                errorWidget: (context, url, error) =>
                    _InitialsAvatar(name: name),
              ),
      ),
    );
  }
}

class ProviderLogo extends StatelessWidget {
  const ProviderLogo({super.key, this.logoPath, this.size = 32});

  final String? logoPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = TmdbImages.providerLogo(logoPath);
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.tokens.backdropTint,
        borderRadius: AppRadius.rSm,
      ),
      child: Icon(
        Icons.live_tv_rounded,
        size: size * 0.55,
        color: context.tokens.muted,
      ),
    );
    if (url == null) return fallback;
    return ClipRRect(
      borderRadius: AppRadius.rSm,
      child: CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (context, url) =>
            SkeletonBox(width: size, height: size, borderRadius: AppRadius.rSm),
        errorWidget: (context, url, error) => fallback,
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return ColoredBox(
      color: context.tokens.backdropTint,
      child: Center(
        child: Text(
          initials.isEmpty ? '?' : initials,
          style: context.texts.titleMedium?.copyWith(
            color: context.tokens.muted,
          ),
        ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.tokens.backdropTint,
      child: Center(
        child: Icon(icon, color: context.tokens.muted.withValues(alpha: 0.55)),
      ),
    );
  }
}

/// Pulsing placeholder used while TMDB data or images load.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = AppRadius.rSm,
  });

  final double? width;
  final double? height;
  final BorderRadius borderRadius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.skeleton;
    return FadeTransition(
      opacity: Tween<double>(
        begin: 0.55,
        end: 1,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: widget.borderRadius,
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: tokens.surfaceRaised,
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.outline),
                ),
                child: Icon(icon, size: 34, color: tokens.accent),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(title, style: texts.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: texts.bodyMedium?.copyWith(color: tokens.muted),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.icon = Icons.cloud_off_rounded,
    this.compact = false,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: icon,
      title: title,
      message: message,
      actionLabel: onRetry == null ? null : retryLabel,
      onAction: onRetry,
      compact: compact,
    );
  }
}

/// Card container with the app's shared surface treatment.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.onLongPress,
    this.color,
    this.borderRadius = AppRadius.rLg,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final padded = Padding(padding: padding, child: child);
    return Material(
      color: color ?? tokens.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(color: tokens.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null && onLongPress == null
          ? padded
          : InkWell(
              borderRadius: borderRadius,
              onTap: onTap,
              onLongPress: onLongPress,
              child: padded,
            ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: texts.titleLarge),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text(
                      subtitle!,
                      style: texts.bodySmall?.copyWith(color: tokens.muted),
                    ),
                  ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

/// Interactive 1–10 rating control backed by Reelback's stored 0.5–5.0
/// half-star scale. Dragging snaps to whole scores; dragging to 0 or tapping
/// the clear button removes the rating.
class TenPointRating extends StatefulWidget {
  const TenPointRating({
    super.key,
    required this.rating,
    this.onChanged,
    this.label,
    this.compact = false,
  });

  final double? rating;
  final ValueChanged<double?>? onChanged;
  final String? label;

  /// Uses the smaller label style for dense surfaces like the feed panel.
  final bool compact;

  @override
  State<TenPointRating> createState() => _TenPointRatingState();
}

class _TenPointRatingState extends State<TenPointRating> {
  /// Local score while dragging so the thumb, tick marks and badge update
  /// immediately without writing every intermediate step to the database.
  int? _dragScore;

  @override
  void didUpdateWidget(covariant TenPointRating oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rating != widget.rating) {
      _dragScore = null;
    }
  }

  void _onChanged(double value) {
    if (widget.onChanged == null) return;
    final next = value.round().clamp(0, 10);
    final current = _dragScore ?? ratingToScore(widget.rating);
    if (next == current) return;
    HapticFeedback.selectionClick();
    setState(() => _dragScore = next);
  }

  void _onChangeEnd(double value) {
    if (widget.onChanged == null) return;
    final next = value.round().clamp(0, 10);
    final current = ratingToScore(widget.rating);
    final unchanged = next == 0 ? current == null : current == next;
    if (unchanged) {
      if (_dragScore != null) setState(() => _dragScore = null);
      return;
    }
    widget.onChanged!(next == 0 ? null : scoreToRating(next));
  }

  void _clear() {
    if (widget.onChanged == null) return;
    HapticFeedback.selectionClick();
    setState(() => _dragScore = null);
    widget.onChanged!(null);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final baseScore = ratingToScore(widget.rating);
    final score = _dragScore ?? baseScore;
    final sliderValue = (score ?? 0).clamp(0, 10).toDouble();
    final interactive = widget.onChanged != null;
    final hasClearableValue = baseScore != null || (_dragScore ?? 0) > 0;

    return Row(
      children: <Widget>[
        if (widget.label != null) ...<Widget>[
          Text(
            widget.label!,
            style: (widget.compact ? texts.bodySmall : texts.titleSmall)
                ?.copyWith(color: widget.compact ? tokens.muted : null),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Semantics(
            label: 'Rating out of 10',
            value: score == null || score == 0
                ? 'Not rated'
                : '$score out of 10',
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 5,
                activeTrackColor: tokens.accent,
                inactiveTrackColor: tokens.outline,
                disabledActiveTrackColor: tokens.accent.withValues(alpha: 0.4),
                disabledInactiveTrackColor: tokens.outline,
                thumbColor: tokens.accent,
                disabledThumbColor: tokens.muted,
                overlayColor: tokens.accent.withValues(alpha: 0.16),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
                tickMarkShape: const RoundSliderTickMarkShape(
                  tickMarkRadius: 1.5,
                ),
                activeTickMarkColor: tokens.background.withValues(alpha: 0.35),
                inactiveTickMarkColor: tokens.muted.withValues(alpha: 0.35),
                showValueIndicator: ShowValueIndicator.never,
              ),
              child: Slider(
                key: const Key('rating-slider'),
                value: sliderValue,
                min: 0,
                max: 10,
                divisions: 10,
                semanticFormatterCallback: (value) {
                  final rounded = value.round();
                  return rounded == 0 ? 'Not rated' : '$rounded out of 10';
                },
                onChanged: interactive ? _onChanged : null,
                onChangeEnd: interactive ? _onChangeEnd : null,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        AnimatedContainer(
          key: const Key('rating-score'),
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minWidth: 46),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: tokens.accent.withValues(alpha: score == null ? 0.08 : 0.16),
            borderRadius: AppRadius.rPill,
            border: Border.all(
              color: tokens.accent.withValues(
                alpha: score == null ? 0.2 : 0.45,
              ),
            ),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 190),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) {
              final scale = Tween<double>(
                begin: 0.55,
                end: 1,
              ).animate(animation);
              final slide = Tween<Offset>(
                begin: const Offset(0, 0.35),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: scale,
                  child: SlideTransition(position: slide, child: child),
                ),
              );
            },
            child: Text(
              score == null || score == 0 ? '–/10' : '$score/10',
              key: ValueKey<String>(
                score == null || score == 0 ? 'unrated' : '$score',
              ),
              textAlign: TextAlign.center,
              style: texts.labelMedium?.copyWith(
                color: score == null || score == 0
                    ? tokens.muted
                    : tokens.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        SizedBox(
          width: AppSpacing.touch,
          child: interactive && hasClearableValue
              ? IconButton(
                  key: const Key('rating-clear'),
                  tooltip: 'Clear rating',
                  padding: EdgeInsets.zero,
                  onPressed: _clear,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: tokens.muted,
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(label: actionLabel, onPressed: onAction)
            : null,
      ),
    );
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
}) async {
  final tokens = context.tokens;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: tokens.danger,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

/// Standard poster grid tile used across search, library and onboarding.
class PosterTile extends StatelessWidget {
  const PosterTile({
    super.key,
    required this.posterPath,
    required this.title,
    this.subtitle,
    this.heroTag,
    this.onTap,
    this.onLongPress,
    this.badge,
    this.selected = false,
  });

  final String? posterPath;
  final String title;
  final String? subtitle;
  final Object? heroTag;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? badge;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    Widget poster = AspectRatio(
      aspectRatio: 2 / 3,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          PosterImage(posterPath: posterPath),
          if (badge != null)
            Positioned(top: AppSpacing.xs, right: AppSpacing.xs, child: badge!),
          if (selected)
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: AppRadius.rMd,
                border: Border.all(color: tokens.accent, width: 2.5),
              ),
            ),
        ],
      ),
    );
    if (heroTag != null) {
      poster = Hero(tag: heroTag!, child: poster);
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: AppRadius.rMd,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            poster,
            const SizedBox(height: AppSpacing.xs),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: texts.titleSmall,
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: texts.bodySmall?.copyWith(color: tokens.muted),
              ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal list of skeleton tiles used while shelves load.
class SkeletonPosterRow extends StatelessWidget {
  const SkeletonPosterRow({super.key, this.height = 190, this.itemWidth = 116});

  final double height;
  final double itemWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        itemCount: 5,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) => SizedBox(
          width: itemWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: SkeletonBox(
                  width: itemWidth,
                  borderRadius: AppRadius.rMd,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const SkeletonBox(width: 80, height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// Simple status strip shown at the top of the screen when offline data is
/// being served from cache.
class CacheNotice extends StatelessWidget {
  const CacheNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.accent.withValues(alpha: 0.12),
        borderRadius: AppRadius.rSm,
        border: Border.all(color: tokens.accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.offline_pin_rounded, size: 16, color: tokens.accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(message, style: context.texts.bodySmall)),
        ],
      ),
    );
  }
}
