import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/domain/deep_links.dart';
import 'package:reelback/state/deep_links.dart';

void main() {
  test('normalizes notification entry keys and title routes', () {
    expect(normalizeDeepLinkRoute('movie:603'), '/title/movie/603');
    expect(normalizeDeepLinkRoute(' tv:1399 '), '/title/tv/1399');
    expect(normalizeDeepLinkRoute('/title/movie/603'), '/title/movie/603');
    expect(normalizeDeepLinkRoute('/title/tv/1399'), '/title/tv/1399');
    expect(normalizeDeepLinkRoute('/watchlist'), '/watchlist');
    expect(normalizeDeepLinkRoute('/watchlist/all'), '/watchlist/all');
    expect(normalizeDeepLinkRoute('/for-you'), '/for-you');
  });

  test('rejects malformed or unsupported routes', () {
    expect(normalizeDeepLinkRoute(null), isNull);
    expect(normalizeDeepLinkRoute(''), isNull);
    expect(normalizeDeepLinkRoute('movie:0'), isNull);
    expect(normalizeDeepLinkRoute('movie:abc'), isNull);
    expect(normalizeDeepLinkRoute('person:1'), isNull);
    expect(normalizeDeepLinkRoute('/title/person/1'), isNull);
    expect(normalizeDeepLinkRoute('/title/movie/0'), isNull);
    expect(normalizeDeepLinkRoute('/settings'), isNull);
    expect(normalizeDeepLinkRoute('https://example.com/watchlist'), isNull);
  });

  testWidgets('openDeepLink forwards normalized routes through the provider', (
    tester,
  ) async {
    final routes = <String>[];
    late WidgetRef capturedRef;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deepLinkNavigatorProvider.overrideWithValue((route) async {
            routes.add(route);
          }),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            capturedRef = ref;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    await openDeepLink(capturedRef, 'movie:603');
    await openDeepLink(capturedRef, '/watchlist');
    await openDeepLink(capturedRef, 'https://example.com');
    await openDeepLink(capturedRef, null);
    expect(routes, <String>['/title/movie/603', '/watchlist']);
  });
}
