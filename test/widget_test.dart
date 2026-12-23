import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/app.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/tmdb/tmdb_models.dart';
import 'package:reelback/data/tmdb/tmdb_repository.dart';
import 'package:reelback/data/tmdb/token_store.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/features/onboarding/token_screen.dart';
import 'package:reelback/state/auth.dart';
import 'package:reelback/state/providers.dart';

class _EmptyTmdbRepository implements TmdbRepository {
  @override
  Future<List<TmdbGenre>> allGenres({bool forceRefresh = false}) async =>
      const <TmdbGenre>[];

  @override
  Future<TmdbPage<TmdbTitle>> discover(
    MediaType type, {
    Map<String, dynamic>? query,
    int page = 1,
    bool forceRefresh = false,
  }) async {
    return const TmdbPage<TmdbTitle>(
      page: 1,
      totalPages: 1,
      totalResults: 0,
      results: <TmdbTitle>[],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('token screen validates empty input without network', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [tokenStoreProvider.overrideWithValue(MemoryTokenStore())],
        child: MaterialApp(theme: AppTheme.dark(), home: const TokenScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connect TMDB'), findsOneWidget);

    final submit = find.byKey(const Key('token-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('token-error')), findsOneWidget);
    expect(find.textContaining('Paste your TMDB'), findsOneWidget);
  });

  testWidgets('app redirects to token screen when no token is stored', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [tokenStoreProvider.overrideWithValue(MemoryTokenStore())],
        child: const ReelbackApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connect TMDB'), findsOneWidget);
  });

  testWidgets('signed-in new user lands on the Time Machine onboarding', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(MemoryTokenStore('fake-token')),
          databaseProvider.overrideWithValue(db),
          tmdbRepositoryProvider.overrideWithValue(_EmptyTmdbRepository()),
        ],
        child: const ReelbackApp(),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }

    expect(find.text('Let’s set the dial'), findsOneWidget);
    expect(find.byKey(const Key('tm-profile')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  test('all three themes expose tokens', () {
    for (final mode in AppThemeMode.values) {
      final theme = AppTheme.forMode(mode);
      expect(theme.extension<ReelbackTokens>(), isNotNull);
      expect(theme.useMaterial3, isTrue);
    }
  });
}
