import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'domain/air_notifications.dart';
import 'domain/models.dart';
import 'router/app_router.dart';
import 'state/home_widget_sync.dart';
import 'state/providers.dart';

class ReelbackApp extends ConsumerWidget {
  const ReelbackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Reelback',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.forMode(themeMode),
      routerConfig: router,
      builder: (context, child) => HomeWidgetHost(
        child: _AirNotificationsHost(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

/// Keeps scheduled air-date reminders in sync with the library and setting.
/// Best-effort: notification/plugin failures are swallowed so the app always
/// keeps working.
class _AirNotificationsHost extends ConsumerStatefulWidget {
  const _AirNotificationsHost({required this.child});

  final Widget child;

  @override
  ConsumerState<_AirNotificationsHost> createState() =>
      _AirNotificationsHostState();
}

class _AirNotificationsHostState extends ConsumerState<_AirNotificationsHost>
    with WidgetsBindingObserver {
  bool _syncing = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) _sync();
  }

  Future<void> _sync() async {
    if (_syncing) {
      _dirty = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _dirty = false;
        final settings = ref.read(appSettingsProvider).value;
        if (settings == null) break;
        final notifier = ref.read(airDateNotifierProvider);
        if (!settings.airDateNotifications) {
          await notifier.cancelAll();
        } else {
          final entries = await ref.read(libraryRepositoryProvider).all();
          await notifier.sync(buildAirNotificationPlans(entries));
        }
      } while (_dirty && mounted);
    } catch (_) {
      // Notifications are optional; never let a plugin failure break the app.
    } finally {
      _syncing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AppSettings>>(appSettingsProvider, (_, next) {
      if (next.hasValue) _sync();
    });
    ref.listen<AsyncValue<List<LibraryEntry>>>(allEntriesProvider, (_, next) {
      if (next.hasValue &&
          ref.read(appSettingsProvider).value?.airDateNotifications == true) {
        _sync();
      }
    });
    return widget.child;
  }
}
