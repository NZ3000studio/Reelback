import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/tmdb/tmdb_models.dart';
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
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? tokens.surfaceRaised,
        borderRadius: borderRadius,
        border: Border.all(color: tokens.outline),
      ),
      child: child,
    );
    if (onTap == null && onLongPress == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: borderRadius,
        onTap: onTap,
        onLongPress: onLongPress,
        child: content,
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

/// Five-star rating with half-star precision. `onChanged == null` renders a
/// read-only display.
class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    this.rating,
    this.onChanged,
    this.size = 28,
    this.allowClear = true,
    this.spacing = 2,
  });

  final double? rating;
  final ValueChanged<double?>? onChanged;
  final double size;
  final bool allowClear;
  final double spacing;

  void _handleTap(int index, double value) {
    if (onChanged == null) return;
    HapticFeedback.selectionClick();
    final current = rating ?? 0;
    if (allowClear && (current - value).abs() < 0.01) {
      onChanged!(null);
    } else {
      onChanged!(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final value = rating ?? 0;
    final stars = List<Widget>.generate(5, (index) {
      final full = value >= index + 1;
      final half = !full && value >= index + 0.5;
      final icon = full
          ? Icons.star_rounded
          : half
          ? Icons.star_half_rounded
          : Icons.star_border_rounded;
      final star = Icon(
        icon,
        size: size,
        color: full || half ? tokens.star : tokens.muted.withValues(alpha: 0.6),
      );
      if (onChanged == null) {
        return Padding(
          padding: EdgeInsetsDirectional.only(end: spacing),
          child: star,
        );
      }
      return Semantics(
        button: true,
        label: 'Rate ${index + 1} stars',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final box = size;
            final half = details.localPosition.dx < box / 2;
            _handleTap(index, index + (half ? 0.5 : 1.0));
          },
          child: SizedBox(
            width: size + 10,
            height: AppSpacing.touch,
            child: Center(child: star),
          ),
        ),
      );
    });

    final row = Row(mainAxisSize: MainAxisSize.min, children: stars);
    if (onChanged == null) {
      return Semantics(
        label: rating == null
            ? 'Not rated'
            : 'Rated ${rating!.toStringAsFixed(1)} out of 5',
        child: ExcludeSemantics(child: row),
      );
    }
    return row;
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
