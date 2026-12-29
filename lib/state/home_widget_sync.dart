import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/home_widget.dart';
import '../domain/models.dart';
import 'deep_links.dart';
import 'providers.dart';

/// Keeps the Android home-screen widget snapshot in sync with the library.
/// Best-effort: any native failure is swallowed so the app keeps working.
class HomeWidgetHost extends ConsumerStatefulWidget {
  const HomeWidgetHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<HomeWidgetHost> createState() => _HomeWidgetHostState();
}

class _HomeWidgetHostState extends ConsumerState<HomeWidgetHost>
    with WidgetsBindingObserver {
  bool _syncing = false;
  bool _consumingTarget = false;
  String? _lastPayload;
  List<LibraryEntry>? _pending;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_syncFromRepository());
      unawaited(_consumeLaunchTarget());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_syncFromRepository());
      unawaited(_consumeLaunchTarget());
    }
  }

  Future<void> _consumeLaunchTarget() async {
    if (_consumingTarget) return;
    _consumingTarget = true;
    try {
      final route = await ref
          .read(homeWidgetBridgeProvider)
          .consumeLaunchTarget();
      if (!mounted) return;
      if (route != null && route.trim().isNotEmpty) {
        unawaited(openDeepLink(ref, route));
      }
    } catch (_) {
      // A widget tap must never break the app.
    } finally {
      _consumingTarget = false;
    }
  }

  Future<void> _syncFromRepository() async {
    try {
      final entries = await ref.read(libraryRepositoryProvider).all();
      if (!mounted) return;
      _sync(entries);
    } catch (_) {
      // The widget is optional; a database read failure must not affect UI.
    }
  }

  void _sync(List<LibraryEntry> entries) {
    _pending = entries;
    if (_syncing) return;
    _syncing = true;
    unawaited(_drain());
  }

  Future<void> _drain() async {
    try {
      while (mounted && _pending != null) {
        final entries = _pending!;
        _pending = null;
        final snapshot = buildHomeWidgetSnapshot(entries);
        final payload = jsonEncode(snapshot.toJson());
        if (payload == _lastPayload) continue;
        await ref.read(homeWidgetBridgeProvider).update(snapshot);
        _lastPayload = payload;
      }
    } catch (_) {
      // Keep the app alive if the widget bridge is unavailable.
    } finally {
      _syncing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<LibraryEntry>>>(allEntriesProvider, (_, next) {
      if (next.hasValue) _sync(next.value!);
    });
    return widget.child;
  }
}
