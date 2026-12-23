import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/app.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/data/tmdb/token_store.dart';
import 'package:reelback/features/onboarding/token_screen.dart';
import 'package:reelback/state/auth.dart';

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

  test('all three themes expose tokens', () {
    for (final mode in AppThemeMode.values) {
      final theme = AppTheme.forMode(mode);
      expect(theme.extension<ReelbackTokens>(), isNotNull);
      expect(theme.useMaterial3, isTrue);
    }
  });
}
