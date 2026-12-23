import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Reelback's app mark: a warm ember tile with a rewind glyph.
class ReelbackMark extends StatelessWidget {
  const ReelbackMark({super.key, this.size = 56, this.glow = true});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            AppColors.emberBright,
            AppColors.ember,
            AppColors.emberDeep,
          ],
        ),
        boxShadow: glow
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.ember.withValues(alpha: 0.35),
                  blurRadius: size * 0.5,
                  offset: Offset(0, size * 0.12),
                ),
              ]
            : null,
      ),
      child: Icon(
        Icons.replay_rounded,
        size: size * 0.62,
        color: AppColors.emberInk,
      ),
    );
  }
}

/// Brand mark + wordmark laid out horizontally.
class ReelbackBrand extends StatelessWidget {
  const ReelbackBrand({
    super.key,
    this.markSize = 40,
    this.showTagline = false,
  });

  final double markSize;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ReelbackMark(size: markSize, glow: false),
        SizedBox(width: markSize * 0.28),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Reelback',
              style: text.titleLarge?.copyWith(
                fontSize: markSize * 0.56,
                letterSpacing: -0.3,
              ),
            ),
            if (showTagline)
              Text(
                'YOUR MOVIE MEMORY',
                style: text.labelSmall?.copyWith(
                  letterSpacing: 1.6,
                  color: context.tokens.muted,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Ambient cinematic backdrop used on onboarding-style screens.
class ReelbackAmbient extends StatelessWidget {
  const ReelbackAmbient({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return ColoredBox(
      color: tokens.background,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  tokens.backdropTint.withValues(alpha: isLight ? 0.9 : 1),
                  tokens.background,
                ],
                stops: const <double>[0, 0.62],
              ),
            ),
          ),
          Positioned(
            top: -140,
            right: -110,
            child: IgnorePointer(
              child: _Glow(
                color: AppColors.ember.withValues(alpha: isLight ? 0.18 : 0.16),
                size: 380,
              ),
            ),
          ),
          Positioned(
            bottom: -180,
            left: -140,
            child: IgnorePointer(
              child: _Glow(
                color: const Color(
                  0xFF4C6FFF,
                ).withValues(alpha: isLight ? 0.06 : 0.10),
                size: 420,
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}
