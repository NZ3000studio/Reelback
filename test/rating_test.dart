import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/core/theme/app_theme.dart';
import 'package:reelback/core/widgets/common.dart';
import 'package:reelback/domain/rating.dart';

void main() {
  group('1–10 rating mapping', () {
    test('maps stored half-star ratings onto whole scores', () {
      expect(ratingToScore(null), isNull);
      expect(ratingToScore(0.5), 1);
      expect(ratingToScore(1.0), 2);
      expect(ratingToScore(3.5), 7);
      expect(ratingToScore(4.5), 9);
      expect(ratingToScore(5.0), 10);
      expect(formatRatingScore(4.5), '9/10');
      expect(formatRatingScore(null), 'Not rated');
    });

    test('maps scores back to stored half-star ratings', () {
      expect(scoreToRating(1), 0.5);
      expect(scoreToRating(8), 4.0);
      expect(scoreToRating(10), 5.0);
      expect(scoreToRating(99), 5.0);
    });
  });

  testWidgets('TenPointRating previews while dragging and saves on release', (
    tester,
  ) async {
    double? changed;
    var saves = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return TenPointRating(
                label: 'My rating',
                rating: changed,
                onChanged: (value) {
                  setState(() {
                    changed = value;
                    saves++;
                  });
                },
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('–/10'), findsOneWidget);
    expect(find.byKey(const Key('rating-clear')), findsNothing);

    final slider = tester.widget<Slider>(
      find.byKey(const Key('rating-slider')),
    );
    slider.onChanged!(7);
    await tester.pump();
    expect(find.text('7/10'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('rating-score')),
        matching: find.byType(AnimatedSwitcher),
      ),
      findsOneWidget,
      reason: 'each score number animates into place',
    );
    await tester.pump(const Duration(milliseconds: 220));
    expect(
      saves,
      0,
      reason: 'dragging should not write every intermediate step',
    );

    tester.widget<Slider>(find.byKey(const Key('rating-slider'))).onChangeEnd!(
      7,
    );
    await tester.pump();
    expect(changed, 3.5);
    expect(saves, 1);
    expect(find.text('7/10'), findsOneWidget);

    await tester.tap(find.byKey(const Key('rating-clear')));
    await tester.pump();
    expect(changed, isNull);
    expect(saves, 2);
    expect(find.text('–/10'), findsOneWidget);
  });
}
