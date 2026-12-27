import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reelback/data/db/app_database.dart';
import 'package:reelback/data/db/metadata_cache_database.dart';
import 'package:reelback/data/entry_builder.dart';
import 'package:reelback/data/library_repository.dart';
import 'package:reelback/data/tmdb/tmdb_client.dart';
import 'package:reelback/data/tmdb/tmdb_repository.dart';
import 'package:reelback/domain/models.dart';

void main() {
  final tokenFile = File('/tmp/opencode/tmdb_token');
  test(
    'live TMDB smoke: validate, search, details, collection, save',
    skip: tokenFile.existsSync()
        ? false
        : 'No TMDB token file at /tmp/opencode/tmdb_token',
    () async {
      final token = tokenFile.readAsStringSync().trim();
      final client = TmdbClient(tokenProvider: () => token);
      await client.validateToken(token);

      final db = AppDatabase(NativeDatabase.memory());
      final cacheDb = MetadataCacheDatabase(NativeDatabase.memory());
      final repo = TmdbRepository(client: client, cacheDb: cacheDb);
      final library = LibraryRepository(db: db);

      final search = await repo.search('Shrek');
      expect(search.results, isNotEmpty);
      final shrek = search.results.firstWhere((t) => t.title == 'Shrek');
      final details = await repo.details(shrek.mediaType, shrek.id);
      expect(details.summary.title, 'Shrek');
      expect(details.cast, isNotEmpty);
      expect(details.recommendations, isNotEmpty);

      final entry = buildEntryFromDetails(
        details,
        status: EntryStatus.watched,
        region: 'US',
        watchYear: 2005,
        rating: 4.5,
        loved: true,
      );
      final saved = await library.save(entry);
      expect(saved.id, isNotNull);
      expect(saved.cast, isNotEmpty);
      expect(saved.genres, isNotEmpty);

      final all = await library.all(onlyWatched: true);
      expect(all, hasLength(1));

      final filtered = await library.query(
        const EntryFilter(genre: 'Animation', minRating: 4),
      );
      expect(filtered, hasLength(1));

      if (details.collectionId != null) {
        final collection = await repo.collection(details.collectionId!);
        expect(collection.parts, isNotEmpty);
      }

      final found = await repo.findByImdb('tt0126029');
      expect(found.any((t) => t.title == 'Shrek'), isTrue);

      // Cached second read should not hit the network.
      final cached = await repo.details(shrek.mediaType, shrek.id);
      expect(cached.summary.title, 'Shrek');

      final tvSearch = await repo.search('Breaking Bad', type: MediaType.tv);
      expect(tvSearch.results, isNotEmpty);
      final tv = tvSearch.results.first;
      final tvDetails = await repo.details(tv.mediaType, tv.id);
      expect(tvDetails.seasons, isNotEmpty);
      expect(tvDetails.runtime, isNotNull);

      final trending = await repo.trending();
      expect(trending.results, isNotEmpty);

      await db.close();
      await cacheDb.close();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
