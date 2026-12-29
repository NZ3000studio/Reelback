import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/air_notifications.dart';

/// Platform-side scheduling for air-date reminders. Abstract so tests can
/// replace it and so plugin failures never leak into UI code.
abstract class AirDateNotifier {
  /// Initializes the notification plugin and requests the Android 13+
  /// notification permission. Returns whether notifications can be posted.
  Future<bool> requestPermission();

  /// Replaces all pending reminders with [plans] that still have a future
  /// trigger time. Returns how many notifications were scheduled.
  Future<int> sync(Iterable<AirNotificationPlan> plans);

  /// Cancels every pending reminder (used when notifications are turned off).
  Future<void> cancelAll();

  /// Payloads from reminders tapped while the app is running.
  Stream<String> get tapPayloads;

  /// Returns the payload that launched the app from a notification tap, once.
  Future<String?> takeLaunchPayload();
}

class LocalAirDateNotifier implements AirDateNotifier {
  LocalAirDateNotifier({
    FlutterLocalNotificationsPlugin? plugin,
    DateTime Function()? clock,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _now = clock ?? DateTime.now;

  static const String channelId = 'air_dates';
  static const String channelName = 'Air dates & releases';
  static const String channelDescription =
      'Reminders for tracked show episodes and watchlist releases.';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: 'ic_stat_reelback',
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _now;
  final StreamController<String> _taps = StreamController<String>.broadcast();
  Future<void>? _initializing;
  bool _launchPayloadRead = false;

  @override
  Stream<String> get tapPayloads => _taps.stream;

  Future<void> _ensureInitialized() async {
    try {
      await (_initializing ??= _initialize());
    } catch (_) {
      // Let a later resume or notification sync retry initialization.
      _initializing = null;
      rethrow;
    }
  }

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fall back to the timezone package's default location.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_reelback'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.trim().isNotEmpty) {
          _taps.add(payload);
        }
      },
    );
  }

  @override
  Future<String?> takeLaunchPayload() async {
    try {
      await _ensureInitialized();
      if (_launchPayloadRead) return null;
      _launchPayloadRead = true;
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp ?? false) {
        final payload = details?.notificationResponse?.payload;
        if (payload != null && payload.trim().isNotEmpty) return payload;
      }
    } catch (_) {
      // A plugin failure must never block app startup.
    }
    return null;
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await _ensureInitialized();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return false;
      final granted = await android.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<int> sync(Iterable<AirNotificationPlan> plans) async {
    await _ensureInitialized();
    await _plugin.cancelAllPendingNotifications();
    final now = _now();
    var scheduled = 0;
    for (final plan in plans) {
      final trigger = airNotificationTrigger(plan, now: now);
      if (trigger == null) continue;
      final when = tz.TZDateTime(
        tz.local,
        trigger.year,
        trigger.month,
        trigger.day,
        trigger.hour,
        trigger.minute,
      );
      if (!when.isAfter(tz.TZDateTime.now(tz.local))) continue;
      await _plugin.zonedSchedule(
        id: plan.id,
        title: plan.title,
        body: plan.body,
        scheduledDate: when,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: plan.payload,
      );
      scheduled++;
    }
    return scheduled;
  }

  @override
  Future<void> cancelAll() async {
    await _ensureInitialized();
    await _plugin.cancelAllPendingNotifications();
  }
}
