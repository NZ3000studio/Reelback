import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../db/metadata_cache_database.dart';
import 'tmdb_client.dart';
import 'tmdb_models.dart';

/// TMDB access with a durable SQLite cache.
///
/// - Details, credits, recommendations, collections, providers, genres and
///   `/find` results live for 180 days, then refresh on next access.
/// - Discover/search/trending lists live for 24 hours.
/// - If a refresh fails (offline, server down) stale cached data is returned.
class TmdbRepository {
  TmdbRepository({
    required this.client,
    required this.cacheDb,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  static const Duration detailsTtl = Duration(days: 180);
  static const Duration listTtl = Duration(hours: 24);

  final TmdbClient client;
  final MetadataCacheDatabase cacheDb;
  final DateTime Function() _now;

  Future<Map<String, dynamic>> _cachedJson(
    String key, {
    required Duration ttl,
    required Future<Map<String, dynamic>> Function() fetch,
    bool forceRefresh = false,
  }) async {
    final cached = await (cacheDb.select(
      cacheDb.metadataCache,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    final now = _now();

    Map<String, dynamic>? decoded;
    if (cached != null) {
      try {
        final value = jsonDecode(cached.payload);
        if (value is Map) decoded = Map<String, dynamic>.from(value);
      } catch (_) {
        decoded = null;
      }
    }

    final fresh =
        decoded != null &&
        now.difference(cached!.fetchedAt) < ttl &&
        !forceRefresh;
    if (fresh) return decoded;

    try {
      final fetched = await fetch();
      await cacheDb
          .into(cacheDb.metadataCache)
          .insertOnConflictUpdate(
            MetadataCacheCompanion.insert(
              key: key,
              payload: jsonEncode(fetched),
              fetchedAt: now,
            ),
          );
      return fetched;
    } on TmdbException {
      if (decoded != null) return decoded;
      rethrow;
    }
  }

  static String _canonicalQuery(Map<String, dynamic>? query) {
    if (query == null || query.isEmpty) return '';
    final keys = query.keys.toList()..sort();
    return keys.map((k) => '$k=${query[k]}').join('&');
  }

  /// Genre list for movies or TV.
  Future<List<TmdbGenre>> genres(
    MediaType type, {
    bool forceRefresh = false,
  }) async {
    final raw = await _cachedJson(
      'genres:${type.key}',
      ttl: detailsTtl,
      forceRefresh: forceRefresh,
      fetch: () => client.getJson(
        '/genre/${type.key}/list',
        query: <String, dynamic>{'language': 'en-US'},
      ),
    );
    return _parseGenres(raw);
  }

  List<TmdbGenre> _parseGenres(Map<String, dynamic> raw) {
    final list = raw['genres'];
    if (list is! List) return const <TmdbGenre>[];
    return list
        .whereType<Map>()
        .map((e) => TmdbGenre.fromJson(Map<String, dynamic>.from(e)))
        .where((g) => g.id > 0 && g.name.isNotEmpty)
        .toList();
  }

  /// Combined movie + TV genre list (used for favourite genres and labels).
  Future<List<TmdbGenre>> allGenres({bool forceRefresh = false}) async {
    final results = await Future.wait(<Future<List<TmdbGenre>>>[
      genres(MediaType.movie, forceRefresh: forceRefresh),
      genres(MediaType.tv, forceRefresh: forceRefresh),
    ]);
    final byId = <int, TmdbGenre>{};
    for (final genre in <TmdbGenre>[...results[0], ...results[1]]) {
      byId.putIfAbsent(genre.id, () => genre);
    }
    final list = byId.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<Map<int, String>> genreMap({bool forceRefresh = false}) async {
    final list = await allGenres(forceRefresh: forceRefresh);
    return <int, String>{for (final g in list) g.id: g.name};
  }

  Future<TmdbPage<TmdbTitle>> trending({
    String timeWindow = 'week',
    int page = 1,
    bool forceRefresh = false,
  }) async {
    final raw = await _cachedJson(
      'list:trending:$timeWindow:$page',
      ttl: listTtl,
      forceRefresh: forceRefresh,
      fetch: () => client.getJson(
        '/trending/all/$timeWindow',
        query: <String, dynamic>{'language': 'en-US', 'page': page},
      ),
    );
    return _parseTitlePage(raw, allowMixedMediaTypes: true);
  }

  Future<TmdbPage<TmdbTitle>> discover(
    MediaType type, {
    Map<String, dynamic>? query,
    int page = 1,
    bool forceRefresh = false,
  }) async {
    final params = <String, dynamic>{
      'include_adult': false,
      'include_video': false,
      'language': 'en-US',
      'sort_by': 'popularity.desc',
      'vote_count.gte': 40,
      'page': page,
      ...?query,
    };
    final key = 'list:discover:${type.key}:${_canonicalQuery(params)}';
    final raw = await _cachedJson(
      key,
      ttl: listTtl,
      forceRefresh: forceRefresh,
      fetch: () => client.getJson('/discover/${type.key}', query: params),
    );
    return _parseTitlePage(raw, mediaType: type);
  }

  /// Titles similar to one movie/show, used as a fallback when TMDB has no
  /// recommendations for a watched favorite. Cached alongside details.
  Future<TmdbPage<TmdbTitle>> similar(
    MediaType type,
    int id, {
    int page = 1,
    bool forceRefresh = false,
  }) async {
    if (id <= 0) return const TmdbPage<TmdbTitle>.empty();
    final params = <String, dynamic>{'language': 'en-US', 'page': page};
    final raw = await _cachedJson(
      'list:similar:${type.key}:$id:$page',
      ttl: detailsTtl,
      forceRefresh: forceRefresh,
      fetch: () => client.getJson('/${type.key}/$id/similar', query: params),
    );
    return _parseTitlePage(raw, mediaType: type);
  }

  Future<TmdbPage<TmdbTitle>> search(
    String query, {
    MediaType? type,
    int page = 1,
    bool forceRefresh = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const TmdbPage<TmdbTitle>.empty();
    final path = type == null ? '/search/multi' : '/search/${type.key}';
    final params = <String, dynamic>{
      'query': trimmed,
      'include_adult': false,
      'language': 'en-US',
      'page': page,
    };
    final key =
        'list:search:${type?.key ?? 'multi'}:${Uri(queryParameters: params.map((k, v) => MapEntry(k, '$v'))).query}';
    final raw = await _cachedJson(
      key,
      ttl: listTtl,
      forceRefresh: forceRefresh,
      fetch: () => client.getJson(path, query: params),
    );
    return _parseTitlePage(
      raw,
      mediaType: type,
      allowMixedMediaTypes: type == null,
    );
  }

  TmdbPage<TmdbTitle> _parseTitlePage(
    Map<String, dynamic> raw, {
    MediaType? mediaType,
    bool allowMixedMediaTypes = false,
  }) {
    final results = <TmdbTitle>[];
    final rawResults = raw['results'];
    if (rawResults is List) {
      for (final item in rawResults) {
        if (item is! Map) continue;
        final json = Map<String, dynamic>.from(item);
        if (allowMixedMediaTypes) {
          final mediaTypeRaw = json['media_type'];
          if (mediaTypeRaw == 'person' || mediaTypeRaw == null) continue;
        }
        final title = TmdbTitle.fromJson(json, mediaType: mediaType);
        if (title.id <= 0 || title.title.trim().isEmpty) continue;
        if (title.adult) continue;
        results.add(title);
      }
    }
    return TmdbPage<TmdbTitle>(
      page: (raw['page'] as num?)?.toInt() ?? 1,
      totalPages: (raw['total_pages'] as num?)?.toInt() ?? 1,
      totalResults: (raw['total_results'] as num?)?.toInt() ?? results.length,
      results: results,
    );
  }

  /// Full details for a title (cached up to 180 days).
  Future<TmdbDetails> details(
    MediaType type,
    int id, {
    bool forceRefresh = false,
  }) async {
    final raw = await _cachedJson(
      'details:${type.key}:$id',
      ttl: detailsTtl,
      forceRefresh: forceRefresh,
      fetch: () => client.getJson(
        '/${type.key}/$id',
        query: <String, dynamic>{
          'language': 'en-US',
          'append_to_response': type == MediaType.movie
              ? 'credits,recommendations,watch/providers,videos,external_ids,release_dates'
              : 'credits,recommendations,watch/providers,videos,external_ids',
        },
      ),
    );
    return TmdbDetails.fromJson(raw, type);
  }

  /// Episode list for one season of a TV show (cached up to 180 days).
  Future<List<TmdbEpisode>> seasonEpisodes(
    int tvId,
    int seasonNumber, {
    bool forceRefresh = false,
  }) async {
    if (tvId <= 0 || seasonNumber < 0) return const <TmdbEpisode>[];
    final raw = await _cachedJson(
      'season:$tvId:$seasonNumber',
      ttl: detailsTtl,
      forceRefresh: forceRefresh,
      fetch: () => client.getJson(
        '/tv/$tvId/season/$seasonNumber',
        query: <String, dynamic>{'language': 'en-US'},
      ),
    );
    final list = raw['episodes'];
    if (list is! List) return const <TmdbEpisode>[];
    final byNumber = <int, TmdbEpisode>{};
    for (final item in list.whereType<Map>()) {
      final episode = TmdbEpisode.fromJson(Map<String, dynamic>.from(item));
      if (episode.episodeNumber <= 0) continue;
      byNumber[episode.episodeNumber] = episode.seasonNumber > 0
          ? episode
          : TmdbEpisode(
              seasonNumber: seasonNumber,
              episodeNumber: episode.episodeNumber,
              name: episode.name,
              airDate: episode.airDate,
              overview: episode.overview,
              runtime: episode.runtime,
              stillPath: episode.stillPath,
            );
    }
    final episodes = byNumber.values.toList()
      ..sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
    return episodes;
  }

  Future<TmdbCollection> collection(int id, {bool forceRefresh = false}) async {
    final raw = await _cachedJson(
      'collection:$id',
      ttl: detailsTtl,
      forceRefresh: forceRefresh,
      fetch: () => client.getJson(
        '/collection/$id',
        query: <String, dynamic>{'language': 'en-US'},
      ),
    );
    return TmdbCollection.fromJson(raw);
  }

  /// Finds movies and TV shows by IMDb id (`tt…`).
  Future<List<TmdbTitle>> findByImdb(
    String imdbId, {
    bool forceRefresh = false,
  }) async {
    final clean = imdbId.trim().toLowerCase();
    if (clean.isEmpty) return const <TmdbTitle>[];
    final raw = await _cachedJson(
      'find:imdb:$clean',
      ttl: detailsTtl,
      forceRefresh: forceRefresh,
      fetch: () => client.getJson(
        '/find/$clean',
        query: <String, dynamic>{
          'external_source': 'imdb_id',
          'language': 'en-US',
        },
      ),
    );
    final results = <TmdbTitle>[];
    for (final entry in <(String, MediaType)>[
      ('movie_results', MediaType.movie),
      ('tv_results', MediaType.tv),
    ]) {
      final list = raw[entry.$1];
      if (list is List) {
        for (final item in list.whereType<Map>()) {
          final title = TmdbTitle.fromJson(
            Map<String, dynamic>.from(item),
            mediaType: entry.$2,
          );
          if (title.id > 0 && title.title.isNotEmpty) results.add(title);
        }
      }
    }
    return results;
  }

  /// Filmography credits for a person looked up by name.
  ///
  /// Used by the feed to find titles from directors and actors the user has
  /// already watched. With [directorOnly] only directed titles are returned;
  /// otherwise acting credits are returned. Results are cached for 180 days.
  Future<List<TmdbTitle>> personCredits(
    String name, {
    bool directorOnly = false,
    int limit = 16,
    bool forceRefresh = false,
  }) async {
    final clean = name.trim();
    if (clean.isEmpty) return const <TmdbTitle>[];
    final raw = await _cachedJson(
      'person:${directorOnly ? 'director' : 'cast'}:${clean.toLowerCase()}',
      ttl: detailsTtl,
      forceRefresh: forceRefresh,
      fetch: () async {
        final search = await client.getJson(
          '/search/person',
          query: <String, dynamic>{
            'query': clean,
            'include_adult': false,
            'language': 'en-US',
            'page': 1,
          },
        );
        final results = search['results'];
        int? personId;
        String? matchedName;
        if (results is List) {
          for (final item in results.whereType<Map>()) {
            final id = (item['id'] as num?)?.toInt();
            final personName = item['name']?.toString() ?? '';
            if (id == null || id <= 0) continue;
            // Prefer the exact name match; otherwise take the most popular.
            if (normalizeTitle(personName) == normalizeTitle(clean)) {
              personId = id;
              matchedName = personName;
              break;
            }
            personId ??= id;
            matchedName ??= personName;
          }
        }
        if (personId == null) {
          return <String, dynamic>{
            'id': null,
            'cast': <dynamic>[],
            'crew': <dynamic>[],
          };
        }
        final credits = await client.getJson(
          '/person/$personId/combined_credits',
          query: <String, dynamic>{'language': 'en-US'},
        );
        return <String, dynamic>{
          'id': personId,
          'name': matchedName ?? clean,
          'cast': credits['cast'] ?? const <dynamic>[],
          'crew': credits['crew'] ?? const <dynamic>[],
        };
      },
    );
    final rawList = raw[directorOnly ? 'crew' : 'cast'];
    if (rawList is! List) return const <TmdbTitle>[];
    final titles = <TmdbTitle>[];
    final seen = <String>{};
    for (final item in rawList.whereType<Map>()) {
      final json = Map<String, dynamic>.from(item);
      if (directorOnly && json['job']?.toString() != 'Director') continue;
      final mediaTypeRaw = json['media_type']?.toString();
      if (mediaTypeRaw != 'movie' && mediaTypeRaw != 'tv') continue;
      if (json['adult'] == true) continue;
      final type = mediaTypeRaw == 'tv' ? MediaType.tv : MediaType.movie;
      final title = TmdbTitle.fromJson(json, mediaType: type);
      if (title.id <= 0 || title.title.trim().isEmpty) continue;
      if (!seen.add(title.key)) continue;
      titles.add(title);
    }
    titles.sort((a, b) {
      final byPop = b.popularity.compareTo(a.popularity);
      if (byPop != 0) return byPop;
      return b.voteCount.compareTo(a.voteCount);
    });
    return titles.take(limit).toList();
  }

  /// Removes all cached TMDB payloads so the next access re-fetches.
  Future<void> invalidateAll() async {
    await cacheDb.delete(cacheDb.metadataCache).go();
  }

  /// Drops cache entries older than [maxAge] (defaults to the 180-day rule).
  Future<int> pruneOlderThan(Duration maxAge) async {
    final cutoff = _now().subtract(maxAge);
    return (cacheDb.delete(
      cacheDb.metadataCache,
    )..where((t) => t.fetchedAt.isSmallerThanValue(cutoff))).go();
  }
}
