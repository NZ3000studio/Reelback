import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/home_widget.dart';

/// Pushes the widget snapshot to Android. Abstract so tests can replace it.
abstract class HomeWidgetBridge {
  Future<void> update(HomeWidgetSnapshot snapshot);

  /// Returns and clears the route from the most recent widget tap, if any.
  Future<String?> consumeLaunchTarget();
}

/// Mirrors the snapshot into native SharedPreferences through MainActivity's
/// `com.reelback.app/home_widget` method channel and refreshes all placed
/// widgets. Failures (for example on non-Android platforms) are swallowed.
class PlatformHomeWidgetBridge implements HomeWidgetBridge {
  static const MethodChannel channel = MethodChannel(
    'com.reelback.app/home_widget',
  );

  @override
  Future<void> update(HomeWidgetSnapshot snapshot) async {
    try {
      await channel.invokeMethod<void>('update', jsonEncode(snapshot.toJson()));
    } catch (_) {
      // Home-screen widgets are optional; never break the app if the native
      // side is unavailable.
    }
  }

  @override
  Future<String?> consumeLaunchTarget() async {
    try {
      final route = await channel.invokeMethod<String>('consumeLaunchTarget');
      if (route == null || route.trim().isEmpty) return null;
      return route;
    } catch (_) {
      return null;
    }
  }
}
