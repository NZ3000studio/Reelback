import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/tmdb/tmdb_client.dart';
import '../data/tmdb/token_store.dart';

/// Where the TMDB token is persisted. Overridden in tests.
final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

/// Shared TMDB client. Reads the current token lazily on each request so token
/// changes (or removal) take effect immediately without recreating the client.
final tmdbClientProvider = Provider<TmdbClient>((ref) {
  return TmdbClient(
    tokenProvider: () => ref.read(authControllerProvider).value,
  );
});

/// Holds the stored TMDB token, or `null` when the user has not completed the
/// token step yet. `AsyncLoading` only during the first secure-storage read.
final authControllerProvider = AsyncNotifierProvider<AuthController, String?>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final store = ref.watch(tokenStoreProvider);
    return store.read();
  }

  /// Validates [token] against TMDB, stores it securely, and flips the app to
  /// signed-in. Throws [TmdbException] if validation fails.
  Future<void> validateAndSave(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      throw const TmdbException.unauthorized(
        'Paste your TMDB Read Access Token first.',
      );
    }
    try {
      await ref.read(tmdbClientProvider).validateToken(trimmed);
    } on TmdbException {
      // Keep auth state reflecting what is actually stored (nothing new).
      rethrow;
    }
    await ref.read(tokenStoreProvider).write(trimmed);
    state = AsyncData(trimmed);
  }

  /// Removes the stored token.
  Future<void> signOut() async {
    await ref.read(tokenStoreProvider).clear();
    state = const AsyncData(null);
  }
}
