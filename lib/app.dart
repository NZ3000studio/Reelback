import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'domain/air_notifications.dart';
import 'domain/models.dart';
import 'router/app_router.dart';
import 'state/deep_links.dart';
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
        child: AirNotificationsHost(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

/// Keeps scheduled air-date reminders in sync with the library and setting.
/// Best-effort: notification/plugin failures are swallowed so the app always
/// keeps working.
class AirNotificationsHost extends ConsumerStatefulWidget {
  const AirNotificationsHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AirNotificationsHost> createState() =>
      AirNotificationsHostState();
}

class AirNotificationsHostState extends ConsumerState<AirNotificationsHost>
    with WidgetsBindingObserver {
  bool _syncing = false;
  bool _dirty = false;
  StreamSubscription<String>? _tapSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    try {
      _tapSubscription = ref
          .read(airDateNotifierProvider)
          .tapPayloads
          .listen((payload) => unawaited(openDeepLink(ref, payload)));
    } catch (_) {
      // Notification taps are optional.
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sync();
      unawaited(_consumeLaunchPayload());
    });
  }

  @override
  void dispose() {
    unawaited(_tapSubscription?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _sync();
      unawaited(_consumeLaunchPayload());
    }
  }

  Future<void> _consumeLaunchPayload() async {
    try {
      final payload = await ref
          .read(airDateNotifierProvider)
          .takeLaunchPayload();
      if (!mounted) return;
      if (payload != null && payload.trim().isNotEmpty) {
        unawaited(openDeepLink(ref, payload));
      }
    } catch (_) {
      // A launch payload failure must never block startup.
    }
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
