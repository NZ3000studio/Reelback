import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';

/// Active theme. Persisted through the settings repository from Milestone 2 on.
final themeModeProvider = NotifierProvider<ThemeModeController, AppThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<AppThemeMode> {
  @override
  AppThemeMode build() => AppThemeMode.dark;

  void setMode(AppThemeMode mode) {
    if (state == mode) return;
    state = mode;
  }
}
