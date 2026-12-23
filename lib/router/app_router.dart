import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../features/library/library_screen.dart';
import '../features/me/me_screen.dart';
import '../features/feed/feed_screen.dart';
import '../features/onboarding/token_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/search/search_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/title/title_page.dart';
import '../features/watchlist/watchlist_screen.dart';
import '../domain/models.dart';
import '../state/auth.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (auth.isLoading) {
        return location == '/splash' ? null : '/splash';
      }

      final signedIn = (auth.value ?? '').isNotEmpty;
      if (!signedIn) {
        return location == '/token' ? null : '/token';
      }

      if (location == '/token' || location == '/splash' || location == '/') {
        return '/for-you';
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/token', builder: (context, state) => const TokenScreen()),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/title/:type/:id',
        builder: (context, state) {
          final type = mediaTypeFromKey(state.pathParameters['type']);
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null || id <= 0) {
            return _RouteErrorScreen(location: state.uri.toString());
          }
          final extra = state.extra;
          return TitlePage(
            mediaType: type,
            tmdbId: id,
            heroPosterPath: extra is String ? extra : null,
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/for-you',
                builder: (context, state) => const FeedScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/library',
                builder: (context, state) => const LibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/watchlist',
                builder: (context, state) => const WatchlistScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/me',
                builder: (context, state) => const MeScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) =>
        _RouteErrorScreen(location: state.uri.toString()),
  );
});

class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen<AsyncValue<String?>>(authControllerProvider, (previous, next) {
      if (previous?.isLoading != next.isLoading ||
          previous?.value != next.value) {
        notifyListeners();
      }
    });
  }
}

class _RouteErrorScreen extends StatelessWidget {
  const _RouteErrorScreen({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Lost the reel')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.explore_off_rounded, size: 56, color: tokens.muted),
              const SizedBox(height: AppSpacing.md),
              Text(
                'That screen doesn’t exist.',
                style: context.texts.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                location,
                style: context.texts.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () => context.go('/for-you'),
                child: const Text('Back to For You'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
