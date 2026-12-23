import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The three themes Reelback ships with. Dark cinematic is the default.
enum AppThemeMode {
  dark('dark', 'Cinema dark'),
  black('black', 'True black'),
  light('light', 'Light');

  const AppThemeMode(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static AppThemeMode fromKey(String? key) {
    return AppThemeMode.values.firstWhere(
      (mode) => mode.storageKey == key,
      orElse: () => AppThemeMode.dark,
    );
  }
}

/// 8dp spacing grid. Use these tokens everywhere; never invent magic padding.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Page horizontal padding.
  static const double page = 20;

  /// Minimum touch target (accessibility).
  static const double touch = 48;
}

/// Corner radii. Three steps plus a pill.
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  static const BorderRadius rSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius rMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius rLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius rXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius rPill = BorderRadius.all(Radius.circular(999));
}

/// The one warm accent, in its variants.
abstract final class AppColors {
  static const Color ember = Color(0xFFF2A65A);
  static const Color emberBright = Color(0xFFFFC17F);
  static const Color emberDeep = Color(0xFFB36A1F);
  static const Color emberInk = Color(0xFF1C1206);

  static const Color danger = Color(0xFFFF6B6B);
  static const Color success = Color(0xFF6FD08C);
  static const Color star = Color(0xFFFFC857);
}

/// Extra semantic colors that are not part of [ColorScheme].
@immutable
class ReelbackTokens extends ThemeExtension<ReelbackTokens> {
  const ReelbackTokens({
    required this.background,
    required this.surfaceRaised,
    required this.outline,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.danger,
    required this.success,
    required this.star,
    required this.backdropTint,
    required this.skeleton,
    required this.overlay,
  });

  final Color background;
  final Color surfaceRaised;
  final Color outline;
  final Color muted;
  final Color accent;
  final Color onAccent;
  final Color danger;
  final Color success;
  final Color star;
  final Color backdropTint;
  final Color skeleton;
  final Color overlay;

  @override
  ReelbackTokens copyWith({
    Color? background,
    Color? surfaceRaised,
    Color? outline,
    Color? muted,
    Color? accent,
    Color? onAccent,
    Color? danger,
    Color? success,
    Color? star,
    Color? backdropTint,
    Color? skeleton,
    Color? overlay,
  }) {
    return ReelbackTokens(
      background: background ?? this.background,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      outline: outline ?? this.outline,
      muted: muted ?? this.muted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      danger: danger ?? this.danger,
      success: success ?? this.success,
      star: star ?? this.star,
      backdropTint: backdropTint ?? this.backdropTint,
      skeleton: skeleton ?? this.skeleton,
      overlay: overlay ?? this.overlay,
    );
  }

  @override
  ReelbackTokens lerp(ThemeExtension<ReelbackTokens>? other, double t) {
    if (other is! ReelbackTokens) return this;
    return ReelbackTokens(
      background: Color.lerp(background, other.background, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      success: Color.lerp(success, other.success, t)!,
      star: Color.lerp(star, other.star, t)!,
      backdropTint: Color.lerp(backdropTint, other.backdropTint, t)!,
      skeleton: Color.lerp(skeleton, other.skeleton, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
    );
  }
}

extension ReelbackContextX on BuildContext {
  ReelbackTokens get tokens =>
      Theme.of(this).extension<ReelbackTokens>() ??
      AppTheme.tokensFor(AppThemeMode.dark);

  ColorScheme get scheme => Theme.of(this).colorScheme;

  TextTheme get texts => Theme.of(this).textTheme;
}

/// Single source of truth for Reelback's visual language.
abstract final class AppTheme {
  static ThemeData forMode(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.dark => dark(),
      AppThemeMode.black => black(),
      AppThemeMode.light => light(),
    };
  }

  static ReelbackTokens tokensFor(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.dark => _darkTokens,
      AppThemeMode.black => _blackTokens,
      AppThemeMode.light => _lightTokens,
    };
  }

  static const _darkTokens = ReelbackTokens(
    background: Color(0xFF0B0C0F),
    surfaceRaised: Color(0xFF1B1E25),
    outline: Color(0xFF2E323B),
    muted: Color(0xFFA7A9B3),
    accent: AppColors.ember,
    onAccent: AppColors.emberInk,
    danger: AppColors.danger,
    success: AppColors.success,
    star: AppColors.star,
    backdropTint: Color(0xFF161922),
    skeleton: Color(0xFF1E2129),
    overlay: Color(0xCC0B0C0F),
  );

  static const _blackTokens = ReelbackTokens(
    background: Color(0xFF000000),
    surfaceRaised: Color(0xFF111111),
    outline: Color(0xFF262626),
    muted: Color(0xFF9E9EA7),
    accent: AppColors.ember,
    onAccent: AppColors.emberInk,
    danger: AppColors.danger,
    success: AppColors.success,
    star: AppColors.star,
    backdropTint: Color(0xFF0A0A0A),
    skeleton: Color(0xFF161616),
    overlay: Color(0xE6000000),
  );

  static const _lightTokens = ReelbackTokens(
    background: Color(0xFFF7F5F1),
    surfaceRaised: Color(0xFFFFFFFF),
    outline: Color(0xFFDAD5CC),
    muted: Color(0xFF5F616B),
    accent: AppColors.emberDeep,
    onAccent: Color(0xFFFFFFFF),
    danger: Color(0xFFC0392B),
    success: Color(0xFF2E7D4F),
    star: AppColors.emberDeep,
    backdropTint: Color(0xFFEDE9E1),
    skeleton: Color(0xFFE9E5DD),
    overlay: Color(0xCCF7F5F1),
  );

  static ThemeData dark() => _build(
    mode: AppThemeMode.dark,
    brightness: Brightness.dark,
    tokens: _darkTokens,
    scheme: const ColorScheme.dark(
      primary: AppColors.ember,
      onPrimary: AppColors.emberInk,
      primaryContainer: Color(0xFF4A3215),
      onPrimaryContainer: AppColors.emberBright,
      secondary: Color(0xFFB8C0D4),
      onSecondary: Color(0xFF1A1D24),
      secondaryContainer: Color(0xFF2A2F3A),
      onSecondaryContainer: Color(0xFFDCE2F0),
      tertiary: Color(0xFF8FB8A2),
      onTertiary: Color(0xFF0F1F16),
      error: AppColors.danger,
      onError: Color(0xFF2A0808),
      errorContainer: Color(0xFF4A1C1C),
      onErrorContainer: Color(0xFFFFD5D5),
      surface: Color(0xFF14161B),
      onSurface: Color(0xFFF2F0EB),
      surfaceContainerHighest: Color(0xFF20242C),
      onSurfaceVariant: Color(0xFFA7A9B3),
      outline: Color(0xFF2E323B),
      outlineVariant: Color(0xFF232730),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFFEDEFEF),
      onInverseSurface: Color(0xFF1A1D24),
      inversePrimary: AppColors.emberDeep,
      surfaceTint: AppColors.ember,
    ),
    systemOverlayStyle: SystemUiOverlayStyle.light,
  );

  static ThemeData black() => _build(
    mode: AppThemeMode.black,
    brightness: Brightness.dark,
    tokens: _blackTokens,
    scheme: const ColorScheme.dark(
      primary: AppColors.ember,
      onPrimary: AppColors.emberInk,
      primaryContainer: Color(0xFF3A2811),
      onPrimaryContainer: AppColors.emberBright,
      secondary: Color(0xFFB8C0D4),
      onSecondary: Color(0xFF1A1D24),
      secondaryContainer: Color(0xFF1C1C1C),
      onSecondaryContainer: Color(0xFFE0E0E0),
      tertiary: Color(0xFF8FB8A2),
      onTertiary: Color(0xFF0F1F16),
      error: AppColors.danger,
      onError: Color(0xFF2A0808),
      errorContainer: Color(0xFF3A1414),
      onErrorContainer: Color(0xFFFFD5D5),
      surface: Color(0xFF000000),
      onSurface: Color(0xFFF2F0EB),
      surfaceContainerHighest: Color(0xFF161616),
      onSurfaceVariant: Color(0xFF9E9EA7),
      outline: Color(0xFF262626),
      outlineVariant: Color(0xFF1B1B1B),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFFEDEFEF),
      onInverseSurface: Color(0xFF1A1D24),
      inversePrimary: AppColors.emberDeep,
      surfaceTint: AppColors.ember,
    ),
    systemOverlayStyle: SystemUiOverlayStyle.light,
  );

  static ThemeData light() => _build(
    mode: AppThemeMode.light,
    brightness: Brightness.light,
    tokens: _lightTokens,
    scheme: const ColorScheme.light(
      primary: AppColors.emberDeep,
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFFCE3C4),
      onPrimaryContainer: Color(0xFF4A2C0A),
      secondary: Color(0xFF535B6B),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFE3E6EC),
      onSecondaryContainer: Color(0xFF1B2029),
      tertiary: Color(0xFF3D6B52),
      onTertiary: Color(0xFFFFFFFF),
      error: Color(0xFFC0392B),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFFADBD8),
      onErrorContainer: Color(0xFF5A120C),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF16161A),
      surfaceContainerHighest: Color(0xFFEFECE6),
      onSurfaceVariant: Color(0xFF5F616B),
      outline: Color(0xFFDAD5CC),
      outlineVariant: Color(0xFFE9E5DD),
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: Color(0xFF1E2026),
      onInverseSurface: Color(0xFFF2F0EB),
      inversePrimary: AppColors.emberBright,
      surfaceTint: AppColors.emberDeep,
    ),
    systemOverlayStyle: SystemUiOverlayStyle.dark,
  );

  static TextTheme _textTheme(Color onSurface, Color muted) {
    TextStyle base(
      double size,
      FontWeight weight,
      double height, {
      double? spacing,
      Color? color,
    }) {
      return TextStyle(
        fontSize: size,
        fontWeight: weight,
        height: height / size,
        letterSpacing: spacing ?? 0,
        color: color ?? onSurface,
      );
    }

    return TextTheme(
      displayLarge: base(40, FontWeight.w700, 44, spacing: -0.8),
      displayMedium: base(34, FontWeight.w700, 38, spacing: -0.6),
      displaySmall: base(30, FontWeight.w700, 36, spacing: -0.4),
      headlineLarge: base(28, FontWeight.w700, 34, spacing: -0.3),
      headlineMedium: base(24, FontWeight.w700, 30, spacing: -0.2),
      headlineSmall: base(22, FontWeight.w600, 28),
      titleLarge: base(20, FontWeight.w600, 26),
      titleMedium: base(16, FontWeight.w600, 22),
      titleSmall: base(14, FontWeight.w600, 20),
      bodyLarge: base(16, FontWeight.w400, 24),
      bodyMedium: base(14, FontWeight.w400, 20),
      bodySmall: base(12, FontWeight.w400, 16, color: muted),
      labelLarge: base(14, FontWeight.w600, 20, spacing: 0.1),
      labelMedium: base(12, FontWeight.w600, 16, spacing: 0.2),
      labelSmall: base(11, FontWeight.w500, 14, spacing: 0.4, color: muted),
    );
  }

  static ThemeData _build({
    required AppThemeMode mode,
    required Brightness brightness,
    required ReelbackTokens tokens,
    required ColorScheme scheme,
    required SystemUiOverlayStyle systemOverlayStyle,
  }) {
    final textTheme = _textTheme(scheme.onSurface, tokens.muted);
    final shapeMd = RoundedRectangleBorder(borderRadius: AppRadius.rMd);
    final shapeSm = RoundedRectangleBorder(borderRadius: AppRadius.rSm);
    final shapePill = const StadiumBorder();

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.background,
      canvasColor: tokens.background,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: scheme.onSurface,
        systemOverlayStyle: systemOverlayStyle,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: scheme.onSurface, size: 24),
        actionsIconTheme: IconThemeData(color: scheme.onSurface, size: 24),
      ),
      cardTheme: CardThemeData(
        color: tokens.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
        clipBehavior: Clip.antiAlias,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surfaceRaised,
        selectedColor: scheme.primaryContainer,
        disabledColor: tokens.surfaceRaised,
        side: BorderSide(color: tokens.outline),
        shape: shapePill,
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: 0,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        showCheckmark: false,
        brightness: brightness,
        pressElevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.touch),
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: tokens.outline,
          disabledForegroundColor: tokens.muted,
          textStyle: textTheme.labelLarge,
          shape: shapeMd,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.touch),
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: tokens.outline),
          textStyle: textTheme.labelLarge,
          shape: shapeMd,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.touch),
          foregroundColor: scheme.primary,
          textStyle: textTheme.labelLarge,
          shape: shapeSm,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(AppSpacing.touch, AppSpacing.touch),
          foregroundColor: scheme.onSurface,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: tokens.surfaceRaised,
        hintStyle: textTheme.bodyLarge?.copyWith(color: tokens.muted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: tokens.muted),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(
          color: scheme.primary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.rMd,
          borderSide: BorderSide(color: tokens.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.rMd,
          borderSide: BorderSide(color: tokens.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.rMd,
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.rMd,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.rMd,
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surfaceRaised,
        modalBackgroundColor: tokens.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: tokens.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rLg),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.onSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.surface),
        actionTextColor: scheme.primary,
        shape: shapeMd,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppSpacing.md),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.background,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: shapePill,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontSize: 11,
            color: selected ? scheme.primary : tokens.muted,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.primary : tokens.muted,
          );
        }),
      ),
      dividerTheme: DividerThemeData(color: tokens.outline, thickness: 1),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, AppSpacing.touch)),
          textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
          shape: WidgetStatePropertyAll(shapePill),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? scheme.primaryContainer
                : tokens.surfaceRaised,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurface,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: tokens.outline)),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: tokens.outline,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.12),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: tokens.outline,
        refreshBackgroundColor: tokens.surfaceRaised,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        tileColor: Colors.transparent,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        minVerticalPadding: AppSpacing.sm,
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(color: tokens.muted),
        shape: shapeMd,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: ReelbackPageTransitionsBuilder(),
        },
      ),
    );
  }
}

/// Subtle fade + slide-up page transition that feels native on Android.
class ReelbackPageTransitionsBuilder extends PageTransitionsBuilder {
  const ReelbackPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
