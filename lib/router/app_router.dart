import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../features/library/library_screen.dart';
import '../features/lists/list_detail_screen.dart';
import '../features/lists/lists_screen.dart';
import '../features/me/about_screen.dart';
import '../features/me/backup_screen.dart';
import '../features/me/import_screen.dart';
import '../features/me/life_screen.dart';
import '../features/me/me_screen.dart';
import '../features/me/settings_screen.dart';
import '../features/me/taste_screen.dart';
import '../features/me/unfinished_screen.dart';
import '../features/feed/feed_screen.dart';
import '../features/onboarding/time_machine_screen.dart';
import '../features/onboarding/token_screen.dart';
import '../features/recommendations/recommendations_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/search/search_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/title/title_page.dart';
import '../features/up_next/up_next_screen.dart';
import '../features/watchlist/watchlist_screen.dart';
import '../domain/models.dart';
import '../state/auth.dart';
import '../state/providers.dart';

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

      final settingsAsync = ref.read(appSettingsProvider);
      final settings = settingsAsync.value;
      if (settings == null && !settingsAsync.hasError) {
        return location == '/splash' ? null : '/splash';
      }
      final needsOnboarding = settings?.onboarding.needsAttention ?? false;
      if (needsOnboarding && location != '/onboarding/time-machine') {
        return '/onboarding/time-machine';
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
        path: '/onboarding/time-machine',
        builder: (context, state) => const TimeMachineScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/recommendations',
        builder: (context, state) => const RecommendationsScreen(),
      ),
      GoRoute(path: '/lists', builder: (context, state) => const ListsScreen()),
      GoRoute(
        path: '/lists/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null || id <= 0) {
            return const ListsScreen();
          }
          return CustomListDetailScreen(listId: id);
        },
      ),
      GoRoute(
        path: '/me/life',
        builder: (context, state) => const LifeScreen(),
      ),
      GoRoute(
        path: '/me/taste',
        builder: (context, state) => const TasteScreen(),
      ),
      GoRoute(
        path: '/me/unfinished',
        builder: (context, state) => const UnfinishedScreen(),
      ),
      GoRoute(
        path: '/me/import',
        builder: (context, state) => const ImportScreen(),
      ),
      GoRoute(
        path: '/me/backup',
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(
        path: '/me/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/me/about',
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/me/token',
        builder: (context, state) => const TokenScreen(isSettingsReplace: true),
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
                builder: (context, state) => const UpNextScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'all',
                    builder: (context, state) => const WatchlistScreen(),
                  ),
                ],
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
      if ((next.value ?? '').isNotEmpty) _listenSettings(ref);
    });
    // Settings are only loaded once a token exists; a signed-out app never
    // touches the database during the token screen.
    final auth = ref.read(authControllerProvider).value;
    if ((auth ?? '').isNotEmpty) _listenSettings(ref);
  }

  ProviderSubscription<AsyncValue<AppSettings>>? _settingsSubscription;

  void _listenSettings(Ref ref) {
    if (_settingsSubscription != null) return;
    _settingsSubscription = ref.listen<AsyncValue<AppSettings>>(
      appSettingsProvider,
      (previous, next) {
        final wasLoading = previous?.isLoading ?? true;
        final prevNeeds = previous?.value?.onboarding.needsAttention;
        final nextNeeds = next.value?.onboarding.needsAttention;
        if (wasLoading != next.isLoading || prevNeeds != nextNeeds) {
          notifyListeners();
        }
      },
    );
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
