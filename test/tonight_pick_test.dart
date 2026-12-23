import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/domain/models.dart';
import 'package:reelback/domain/tonight_pick.dart';

LibraryEntry _entry({
  required int tmdbId,
  required String title,
  EntryStatus status = EntryStatus.want,
  List<String> genres = const <String>[],
  int? runtime,
  double? rating,
  MediaType mediaType = MediaType.movie,
  bool loved = false,
}) {
  final at = DateTime(2026, 1, 1);
  return LibraryEntry(
    tmdbId: tmdbId,
    mediaType: mediaType,
    status: status,
    title: title,
    genres: genres,
    runtime: runtime,
    rating: rating,
    loved: loved,
    addedAt: at,
    updatedAt: at,
  );
}

void main() {
  test('no watchlist entries means no suggestion', () {
    expect(
      pickTonight(
        const <LibraryEntry>[],
        mood: TonightMood.any,
        availableMinutes: 90,
      ),
      isNull,
    );
    expect(
      pickTonight(
        <LibraryEntry>[
          _entry(
            tmdbId: 1,
            title: 'Watched already',
            status: EntryStatus.watched,
          ),
        ],
        mood: TonightMood.laugh,
        availableMinutes: 90,
      ),
      isNull,
    );
  });

  test('mood match and time fit win over a stronger non-matching title', () {
    final suggestion = pickTonight(
      <LibraryEntry>[
        _entry(
          tmdbId: 1,
          title: 'Very long drama',
          genres: const <String>['Drama'],
          runtime: 200,
          rating: 5,
          loved: true,
        ),
        _entry(
          tmdbId: 2,
          title: 'Short comedy',
          genres: const <String>['Comedy'],
          runtime: 85,
        ),
      ],
      mood: TonightMood.laugh,
      availableMinutes: 90,
      random: Random(1),
    );

    expect(suggestion, isNotNull);
    expect(suggestion!.entry.title, 'Short comedy');
    expect(suggestion.fitsTime, isTrue);
    expect(suggestion.matchesMood, isTrue);
    expect(suggestion.reason, contains('Fits your 1h 30m'));
    expect(suggestion.reason, contains('Funny pick'));
    expect(suggestion.reason, contains('Comedy'));
  });

  test('prefers mood match even if it runs a little long', () {
    final suggestion = pickTonight(
      <LibraryEntry>[
        _entry(
          tmdbId: 1,
          title: 'Short documentary',
          genres: const <String>['Documentary'],
          runtime: 50,
        ),
        _entry(
          tmdbId: 2,
          title: 'Scary house',
          genres: const <String>['Horror'],
          runtime: 130,
        ),
      ],
      mood: TonightMood.scary,
      availableMinutes: 90,
      random: Random(1),
    );

    expect(suggestion!.entry.title, 'Scary house');
    expect(suggestion.fitsTime, isFalse);
    expect(suggestion.matchesMood, isTrue);
    expect(suggestion.reason, contains('a little longer than 1h 30m'));
  });

  test('falls back to a time fit when nothing matches the mood', () {
    final suggestion = pickTonight(
      <LibraryEntry>[
        _entry(
          tmdbId: 1,
          title: 'Too long',
          genres: const <String>['Drama'],
          runtime: 180,
        ),
        _entry(
          tmdbId: 2,
          title: 'Just right',
          genres: const <String>['Drama'],
          runtime: 60,
        ),
      ],
      mood: TonightMood.laugh,
      availableMinutes: 90,
      random: Random(1),
    );

    expect(suggestion!.entry.title, 'Just right');
    expect(suggestion.fitsTime, isTrue);
    expect(suggestion.matchesMood, isFalse);
    expect(suggestion.reason, contains('wildcard'));
  });

  test('any mood prefers something that fits the available time', () {
    final suggestion = pickTonight(
      <LibraryEntry>[
        _entry(tmdbId: 1, title: 'Long epic', runtime: 210, rating: 5),
        _entry(tmdbId: 2, title: 'Quick watch', runtime: 88),
      ],
      mood: TonightMood.any,
      availableMinutes: 90,
      random: Random(2),
    );
    expect(suggestion!.entry.title, 'Quick watch');
    expect(suggestion.reason, contains('Wildcard from your watchlist'));
  });

  test('unknown runtime still fits and TV shows use episode runtime', () {
    final unknown = pickTonight(
      <LibraryEntry>[_entry(tmdbId: 1, title: 'No runtime')],
      mood: TonightMood.any,
      availableMinutes: 30,
    );
    expect(unknown!.fitsTime, isTrue);

    final tv = pickTonight(
      <LibraryEntry>[
        _entry(
          tmdbId: 2,
          title: 'Comfort show',
          mediaType: MediaType.tv,
          runtime: 22,
          genres: const <String>['Comedy'],
        ),
      ],
      mood: TonightMood.cozy,
      availableMinutes: 30,
    );
    expect(tv!.entry.mediaType, MediaType.tv);
    expect(tv.reason, contains('22m episodes'));
    expect(tv.reason, contains('22m episodes'));
  });

  test('excluded titles are skipped until the pool is exhausted', () {
    final entries = <LibraryEntry>[
      _entry(
        tmdbId: 1,
        title: 'A',
        genres: const <String>['Comedy'],
        runtime: 80,
      ),
      _entry(
        tmdbId: 2,
        title: 'B',
        genres: const <String>['Comedy'],
        runtime: 80,
      ),
    ];
    final first = pickTonight(
      entries,
      mood: TonightMood.laugh,
      availableMinutes: 90,
      random: Random(5),
    );
    final second = pickTonight(
      entries,
      mood: TonightMood.laugh,
      availableMinutes: 90,
      excludeKeys: <String>{first!.entry.key},
      random: Random(5),
    );
    expect(second!.entry.key, isNot(first.entry.key));

    // Once everything is excluded, the pool resets to all candidates.
    final third = pickTonight(
      entries,
      mood: TonightMood.laugh,
      availableMinutes: 90,
      excludeKeys: <String>{first.entry.key, second.entry.key},
      random: Random(5),
    );
    expect(<String>{
      first.entry.key,
      second.entry.key,
    }, contains(third!.entry.key));
  });

  test('time labels and mood metadata are user-friendly', () {
    expect(tonightTimeLabel(30), '30m');
    expect(tonightTimeLabel(60), '1h');
    expect(tonightTimeLabel(90), '1h 30m');
    expect(tonightTimeLabel(120), '2h');
    expect(
      TonightMood.values.map((m) => m.key).toSet().length,
      TonightMood.values.length,
    );
    expect(TonightMood.laugh.label, 'Make me laugh');
    expect(TonightMood.laugh.genreNames, contains('Comedy'));
    expect(TonightMood.any.genreNames, isEmpty);
  });
}
