import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/deep_links.dart';
import '../router/app_router.dart';
import 'auth.dart';
import 'providers.dart';

/// Opens a validated in-app route once auth/settings have finished loading.
typedef DeepLinkNavigator = Future<void> Function(String route);

/// Overridden in tests to capture deep-link routes without a full app.
final deepLinkNavigatorProvider = Provider<DeepLinkNavigator>((ref) {
  return (route) async {
    // A cold start may still be reading secure storage and settings. Wait
    // briefly so a notification/widget tap lands on the real screen instead of
    // being lost in the splash redirect.
    for (var attempt = 0; attempt < 80; attempt++) {
      final auth = ref.read(authControllerProvider);
      final settings = ref.read(appSettingsProvider);
      final signedIn = (auth.value ?? '').isNotEmpty;
      final ready =
          signedIn &&
          settings.hasValue &&
          !(settings.value?.onboarding.needsAttention ?? true);
      if (ready) {
        final router = ref.read(appRouterProvider);
        if (route.startsWith('/title/')) {
          final current = router.routerDelegate.currentConfiguration.uri.path;
          const transient = <String>{
            '',
            '/',
            '/splash',
            '/token',
            '/onboarding/time-machine',
          };
          if (transient.contains(current)) {
            router.go('/for-you');
            await Future<void>.delayed(Duration.zero);
          }
          await router.push(route);
        } else {
          router.go(route);
        }
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  };
});

/// Normalizes [raw] and sends it through the deep-link navigator. Failures are
/// swallowed so a bad tap can never break the app.
Future<void> openDeepLink(WidgetRef ref, String? raw) async {
  final route = normalizeDeepLinkRoute(raw);
  if (route == null) return;
  try {
    await ref.read(deepLinkNavigatorProvider)(route);
  } catch (_) {
    // Deep links are optional; keep the app usable.
  }
}
