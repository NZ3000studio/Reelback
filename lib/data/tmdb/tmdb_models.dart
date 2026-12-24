import '../../domain/models.dart';

/// Official TMDB image CDN helpers.
abstract final class TmdbImages {
  static const String base = 'https://image.tmdb.org/t/p';

  static const String posterSize = 'w342';
  static const String posterLargeSize = 'w500';
  static const String backdropSize = 'w780';
  static const String backdropLargeSize = 'w1280';
  static const String profileSize = 'w185';
  static const String logroSize = 'w92';

  static String? poster(String? path, {String size = posterSize}) =>
      _url(path, size);

  static String? posterLarge(String? path) => _url(path, posterLargeSize);

  static String? backdrop(String? path, {String size = backdropSize}) =>
      _url(path, size);

  static String? backdropLarge(String? path) => _url(path, backdropLargeSize);

  static String? profile(String? path) => _url(path, profileSize);

  static String? providerLogo(String? path) => _url(path, logroSize);

  static String? _url(String? path, String size) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    final clean = path.startsWith('/') ? path.substring(1) : path;
    return '$base/$size/$clean';
  }
}

int _int(Object? value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _intOrNull(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double _double(Object? value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

String? _strOrNull(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  return null;
}

Map<String, dynamic> _map(Object? value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return const <String, dynamic>{};
}

List<Map<String, dynamic>> _mapList(Object? value) {
  if (value is List) {
    return value.whereType<Map>().map(_map).toList();
  }
  return const <Map<String, dynamic>>[];
}

List<int> _genreIdsFrom(Map<String, dynamic> json) {
  final raw = json['genre_ids'];
  if (raw is List) {
    return raw.map(_int).where((id) => id > 0).toList();
  }
  final genres = json['genres'];
  if (genres is List) {
    return genres
        .whereType<Map>()
        .map((g) => _int(g['id']))
        .where((id) => id > 0)
        .toList();
  }
  return const <int>[];
}

/// A movie or TV summary as returned by list/search endpoints.
class TmdbTitle {
  const TmdbTitle({
    required this.id,
    required this.mediaType,
    required this.title,
    this.originalTitle,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.voteAverage = 0,
    this.voteCount = 0,
    this.popularity = 0,
    this.genreIds = const <int>[],
    this.originalLanguage,
    this.adult = false,
  });

  factory TmdbTitle.fromJson(
    Map<String, dynamic> json, {
    MediaType? mediaType,
  }) {
    final type =
        mediaType ??
        (json['media_type'] == 'tv' ? MediaType.tv : MediaType.movie);
    final isTv = type == MediaType.tv;
    final rawTitle = isTv
        ? (json['name'] ?? json['title'] ?? json['original_name'])
        : (json['title'] ?? json['name'] ?? json['original_title']);
    final rawOriginal = isTv
        ? (json['original_name'] ?? json['original_title'])
        : (json['original_title'] ?? json['original_name']);
    final rawDate = isTv
        ? (json['first_air_date'] ?? json['release_date'])
        : (json['release_date'] ?? json['first_air_date']);
    return TmdbTitle(
      id: _int(json['id']),
      mediaType: type,
      title: rawTitle?.toString() ?? '',
      originalTitle: rawOriginal?.toString(),
      overview: _strOrNull(json['overview']),
      posterPath: _strOrNull(json['poster_path']),
      backdropPath: _strOrNull(json['backdrop_path']),
      releaseDate: _strOrNull(rawDate),
      voteAverage: _double(json['vote_average']),
      voteCount: _int(json['vote_count']),
      popularity: _double(json['popularity']),
      genreIds: _genreIdsFrom(json),
      originalLanguage: _strOrNull(json['original_language']),
      adult: json['adult'] == true,
    );
  }

  final int id;
  final MediaType mediaType;
  final String title;
  final String? originalTitle;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final double voteAverage;
  final int voteCount;
  final double popularity;
  final List<int> genreIds;
  final String? originalLanguage;
  final bool adult;

  int? get releaseYear => parseYear(releaseDate);

  String get key => '${mediaType.key}:$id';

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'media_type': mediaType.key,
    'title': title,
    'original_title': originalTitle,
    'overview': overview,
    'poster_path': posterPath,
    'backdrop_path': backdropPath,
    'release_date': releaseDate,
    'first_air_date': releaseDate,
    'vote_average': voteAverage,
    'vote_count': voteCount,
    'popularity': popularity,
    'genre_ids': genreIds,
    'original_language': originalLanguage,
    'adult': adult,
  };
}

class TmdbGenre {
  const TmdbGenre({required this.id, required this.name});

  factory TmdbGenre.fromJson(Map<String, dynamic> json) {
    return TmdbGenre(
      id: _int(json['id']),
      name: json['name']?.toString() ?? '',
    );
  }

  final int id;
  final String name;

  Map<String, dynamic> toJson() => <String, dynamic>{'id': id, 'name': name};
}

class TmdbPage<T> {
  const TmdbPage({
    required this.page,
    required this.totalPages,
    required this.totalResults,
    required this.results,
  });

  const TmdbPage.empty()
    : page = 1,
      totalPages = 0,
      totalResults = 0,
      results = const <Never>[];

  final int page;
  final int totalPages;
  final int totalResults;
  final List<T> results;

  bool get hasMore => page < totalPages;
}

class TmdbCastMember {
  const TmdbCastMember({
    required this.id,
    required this.name,
    this.character,
    this.profilePath,
    this.order = 0,
  });

  factory TmdbCastMember.fromJson(Map<String, dynamic> json) {
    return TmdbCastMember(
      id: _int(json['id']),
      name: json['name']?.toString() ?? '',
      character: _strOrNull(json['character']),
      profilePath: _strOrNull(json['profile_path']),
      order: _int(json['order']),
    );
  }

  final int id;
  final String name;
  final String? character;
  final String? profilePath;
  final int order;
}

class TmdbVideo {
  const TmdbVideo({
    required this.key,
    required this.site,
    required this.type,
    this.name = '',
    this.official = false,
  });

  factory TmdbVideo.fromJson(Map<String, dynamic> json) {
    return TmdbVideo(
      key: json['key']?.toString() ?? '',
      site: json['site']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      official: json['official'] == true,
    );
  }

  final String key;
  final String site;
  final String type;
  final String name;
  final bool official;

  bool get isYouTube => site.toLowerCase() == 'youtube' && key.isNotEmpty;

  Uri get youtubeUri => Uri.parse('https://www.youtube.com/watch?v=$key');
}

class TmdbEpisode {
  const TmdbEpisode({
    required this.seasonNumber,
    required this.episodeNumber,
    this.name = '',
    this.airDate,
    this.overview,
    this.runtime,
    this.stillPath,
  });

  factory TmdbEpisode.fromJson(Map<String, dynamic> json) {
    return TmdbEpisode(
      seasonNumber: _int(json['season_number']),
      episodeNumber: _int(json['episode_number']),
      name: json['name']?.toString() ?? '',
      airDate: _strOrNull(json['air_date']),
      overview: _strOrNull(json['overview']),
      runtime: _intOrNull(json['runtime']),
      stillPath: _strOrNull(json['still_path']),
    );
  }

  final int seasonNumber;
  final int episodeNumber;
  final String name;
  final String? airDate;
  final String? overview;
  final int? runtime;
  final String? stillPath;

  EpisodeInfo toDomain() => EpisodeInfo(
    seasonNumber: seasonNumber,
    episodeNumber: episodeNumber,
    name: name,
    airDate: airDate,
    overview: overview,
    runtime: runtime,
    stillPath: stillPath,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'season_number': seasonNumber,
    'episode_number': episodeNumber,
    'name': name,
    'air_date': airDate,
    'overview': overview,
    'runtime': runtime,
    'still_path': stillPath,
  };
}

/// One regional release date entry from TMDB's `release_dates` payload.
class TmdbReleaseDate {
  const TmdbReleaseDate({
    required this.country,
    required this.date,
    this.type = 0,
    this.note,
  });

  final String country;
  final String date;

  /// TMDB release type: 1 premiere, 2 limited theatrical, 3 theatrical,
  /// 4 digital, 5 physical, 6 TV.
  final int type;
  final String? note;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'iso_3166_1': country,
    'release_date': date,
    'type': type,
    'note': note,
  };
}

class TmdbWatchProvider {
  const TmdbWatchProvider({
    required this.id,
    required this.name,
    this.logoPath,
    this.displayPriority = 0,
  });

  factory TmdbWatchProvider.fromJson(Map<String, dynamic> json) {
    return TmdbWatchProvider(
      id: _int(json['provider_id'] ?? json['id']),
      name: json['provider_name']?.toString() ?? json['name']?.toString() ?? '',
      logoPath: _strOrNull(json['logo_path']),
      displayPriority: _int(json['display_priority']),
    );
  }

  final int id;
  final String name;
  final String? logoPath;
  final int displayPriority;

  WatchProvider toDomain() => WatchProvider(id: id, name: name);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'provider_id': id,
    'provider_name': name,
    'logo_path': logoPath,
    'display_priority': displayPriority,
  };
}

/// Streaming offers for one country (TMDB data is powered by JustWatch).
class TmdbProviderGroup {
  const TmdbProviderGroup({
    this.link,
    this.flatrate = const <TmdbWatchProvider>[],
    this.free = const <TmdbWatchProvider>[],
    this.ads = const <TmdbWatchProvider>[],
    this.rent = const <TmdbWatchProvider>[],
    this.buy = const <TmdbWatchProvider>[],
  });

  factory TmdbProviderGroup.fromJson(Map<String, dynamic> json) {
    List<TmdbWatchProvider> parse(Object? raw) {
      if (raw is! List) return const <TmdbWatchProvider>[];
      final list = raw
          .whereType<Map>()
          .map((e) => TmdbWatchProvider.fromJson(_map(e)))
          .where((p) => p.id > 0 && p.name.isNotEmpty)
          .toList();
      list.sort((a, b) => a.displayPriority.compareTo(b.displayPriority));
      return list;
    }

    return TmdbProviderGroup(
      link: _strOrNull(json['link']),
      flatrate: parse(json['flatrate']),
      free: parse(json['free']),
      ads: parse(json['ads']),
      rent: parse(json['rent']),
      buy: parse(json['buy']),
    );
  }

  final String? link;
  final List<TmdbWatchProvider> flatrate;
  final List<TmdbWatchProvider> free;
  final List<TmdbWatchProvider> ads;
  final List<TmdbWatchProvider> rent;
  final List<TmdbWatchProvider> buy;

  bool get isEmpty =>
      flatrate.isEmpty &&
      free.isEmpty &&
      ads.isEmpty &&
      rent.isEmpty &&
      buy.isEmpty;

  /// Unique providers across every offer type, subscription streaming first.
  List<TmdbWatchProvider> get allOrdered {
    final seen = <int>{};
    final result = <TmdbWatchProvider>[];
    for (final list in <List<TmdbWatchProvider>>[
      flatrate,
      free,
      ads,
      rent,
      buy,
    ]) {
      for (final provider in list) {
        if (seen.add(provider.id)) result.add(provider);
      }
    }
    return result;
  }

  List<WatchProvider> get allDomain =>
      allOrdered.map((p) => p.toDomain()).toList();

  Map<String, dynamic> toJson() => <String, dynamic>{
    'link': link,
    'flatrate': flatrate.map((p) => p.toJson()).toList(),
    'free': free.map((p) => p.toJson()).toList(),
    'ads': ads.map((p) => p.toJson()).toList(),
    'rent': rent.map((p) => p.toJson()).toList(),
    'buy': buy.map((p) => p.toJson()).toList(),
  };
}

class TmdbSeason {
  const TmdbSeason({
    required this.seasonNumber,
    this.name = '',
    this.episodeCount = 0,
    this.airDate,
    this.overview,
    this.posterPath,
  });

  factory TmdbSeason.fromJson(Map<String, dynamic> json) {
    return TmdbSeason(
      seasonNumber: _int(json['season_number']),
      name: json['name']?.toString() ?? '',
      episodeCount: _int(json['episode_count']),
      airDate: _strOrNull(json['air_date']),
      overview: _strOrNull(json['overview']),
      posterPath: _strOrNull(json['poster_path']),
    );
  }

  final int seasonNumber;
  final String name;
  final int episodeCount;
  final String? airDate;
  final String? overview;
  final String? posterPath;

  SeasonInfo toDomain() => SeasonInfo(
    number: seasonNumber,
    name: name,
    episodeCount: episodeCount,
    airDate: airDate,
  );
}

class TmdbCollection {
  const TmdbCollection({
    required this.id,
    required this.name,
    this.posterPath,
    this.backdropPath,
    this.overview,
    this.parts = const <TmdbTitle>[],
  });

  factory TmdbCollection.fromJson(Map<String, dynamic> json) {
    return TmdbCollection(
      id: _int(json['id']),
      name: json['name']?.toString() ?? '',
      posterPath: _strOrNull(json['poster_path']),
      backdropPath: _strOrNull(json['backdrop_path']),
      overview: _strOrNull(json['overview']),
      parts: _mapList(
        json['parts'],
      ).map((e) => TmdbTitle.fromJson(e, mediaType: MediaType.movie)).toList(),
    );
  }

  final int id;
  final String name;
  final String? posterPath;
  final String? backdropPath;
  final String? overview;
  final List<TmdbTitle> parts;
}

/// Full title payload built from `/movie/{id}` or `/tv/{id}` with
/// `append_to_response=credits,recommendations,watch/providers,videos,external_ids`.
class TmdbDetails {
  const TmdbDetails({
    required this.summary,
    this.tagline,
    this.status,
    this.homepage,
    this.genres = const <TmdbGenre>[],
    this.runtime,
    this.numberOfSeasons,
    this.numberOfEpisodes,
    this.seasons = const <TmdbSeason>[],
    this.collectionId,
    this.collectionName,
    this.collectionPosterPath,
    this.collectionBackdropPath,
    this.cast = const <TmdbCastMember>[],
    this.directors = const <String>[],
    this.recommendations = const <TmdbTitle>[],
    this.trailer,
    this.imdbId,
    this.providersByCountry = const <String, TmdbProviderGroup>{},
    this.nextEpisodeToAir,
    this.lastEpisodeToAir,
    this.inProduction = false,
    this.releaseDatesByCountry = const <String, List<TmdbReleaseDate>>{},
  });

  factory TmdbDetails.fromJson(Map<String, dynamic> json, MediaType type) {
    final summary = TmdbTitle.fromJson(json, mediaType: type);

    final genres = _mapList(json['genres']).map(TmdbGenre.fromJson).toList();

    final rawRuntime = type == MediaType.movie
        ? _intOrNull(json['runtime'])
        : _firstPositiveInt(json['episode_run_time']) ??
              _intOrNull(_map(json['last_episode_to_air'])['runtime']);

    final seasons = _mapList(json['seasons']).map(TmdbSeason.fromJson).toList();

    final collectionMap = _map(json['belongs_to_collection']);
    final collectionId = _intOrNull(collectionMap['id']);

    final credits = _map(json['credits']);
    final cast = _mapList(credits['cast'])
        .map(TmdbCastMember.fromJson)
        .where((member) => member.name.isNotEmpty)
        .take(16)
        .toList();
    final crew = _mapList(credits['crew']);

    final directors = <String>[];
    void addDirector(String? name) {
      if (name != null && name.trim().isNotEmpty && !directors.contains(name)) {
        directors.add(name.trim());
      }
    }

    if (type == MediaType.tv) {
      for (final creator in _mapList(json['created_by'])) {
        addDirector(creator['name']?.toString());
      }
    }
    for (final member in crew) {
      if (member['job']?.toString() == 'Director') {
        addDirector(member['name']?.toString());
      }
    }
    if (directors.length > 3) directors.removeRange(3, directors.length);

    final recommendations = _mapList(_map(json['recommendations'])['results'])
        .map((e) => TmdbTitle.fromJson(e, mediaType: type))
        .where((t) => t.id != summary.id && t.id > 0)
        .toList();

    final videos = _mapList(
      _map(json['videos'])['results'],
    ).map(TmdbVideo.fromJson).where((v) => v.isYouTube).toList();

    TmdbVideo? trailer;
    for (final video in videos) {
      if (video.type == 'Trailer' && video.official) {
        trailer = video;
        break;
      }
    }
    trailer ??= _firstWhereOrNull(videos, (v) => v.type == 'Trailer');
    trailer ??= _firstWhereOrNull(videos, (v) => v.type == 'Teaser');
    trailer ??= videos.isEmpty ? null : videos.first;

    final externalIds = _map(json['external_ids']);
    final providersRaw = _map(_map(json['watch/providers'])['results']);
    final providers = <String, TmdbProviderGroup>{};
    providersRaw.forEach((country, value) {
      if (value is Map) {
        providers[country] = TmdbProviderGroup.fromJson(_map(value));
      }
    });

    TmdbEpisode? parseEpisode(Object? raw) {
      if (raw is! Map) return null;
      final map = _map(raw);
      final season = _intOrNull(map['season_number']);
      final episode = _intOrNull(map['episode_number']);
      if (season == null || episode == null || season <= 0 || episode <= 0) {
        return null;
      }
      return TmdbEpisode.fromJson(map);
    }

    final releaseDates = <String, List<TmdbReleaseDate>>{};
    final releaseResults = _map(json['release_dates'])['results'];
    if (releaseResults is List) {
      for (final item in releaseResults.whereType<Map>()) {
        final country = item['iso_3166_1']?.toString().toUpperCase();
        final dates = item['release_dates'];
        if (country == null || country.isEmpty || dates is! List) continue;
        final parsed = <TmdbReleaseDate>[];
        for (final dateItem in dates.whereType<Map>()) {
          final date = _strOrNull(dateItem['release_date']);
          if (date == null || date.length < 10) continue;
          parsed.add(
            TmdbReleaseDate(
              country: country,
              date: date,
              type: _int(dateItem['type']),
              note: _strOrNull(dateItem['note']),
            ),
          );
        }
        if (parsed.isNotEmpty) {
          parsed.sort((a, b) => a.date.compareTo(b.date));
          releaseDates[country] = parsed;
        }
      }
    }

    return TmdbDetails(
      summary: summary,
      tagline: _strOrNull(json['tagline']),
      status: _strOrNull(json['status']),
      homepage: _strOrNull(json['homepage']),
      genres: genres,
      runtime: rawRuntime,
      numberOfSeasons: _intOrNull(json['number_of_seasons']),
      numberOfEpisodes: _intOrNull(json['number_of_episodes']),
      seasons: seasons,
      collectionId: collectionId,
      collectionName: _strOrNull(collectionMap['name']),
      collectionPosterPath: _strOrNull(collectionMap['poster_path']),
      collectionBackdropPath: _strOrNull(collectionMap['backdrop_path']),
      cast: cast,
      directors: directors,
      recommendations: recommendations,
      trailer: trailer,
      imdbId: _strOrNull(externalIds['imdb_id']),
      providersByCountry: providers,
      nextEpisodeToAir: parseEpisode(json['next_episode_to_air']),
      lastEpisodeToAir: parseEpisode(json['last_episode_to_air']),
      inProduction: json['in_production'] == true,
      releaseDatesByCountry: releaseDates,
    );
  }

  final TmdbTitle summary;
  final String? tagline;
  final String? status;
  final String? homepage;
  final List<TmdbGenre> genres;
  final int? runtime;
  final int? numberOfSeasons;
  final int? numberOfEpisodes;
  final List<TmdbSeason> seasons;
  final int? collectionId;
  final String? collectionName;
  final String? collectionPosterPath;
  final String? collectionBackdropPath;
  final List<TmdbCastMember> cast;
  final List<String> directors;
  final List<TmdbTitle> recommendations;
  final TmdbVideo? trailer;
  final String? imdbId;
  final Map<String, TmdbProviderGroup> providersByCountry;
  final TmdbEpisode? nextEpisodeToAir;
  final TmdbEpisode? lastEpisodeToAir;
  final bool inProduction;
  final Map<String, List<TmdbReleaseDate>> releaseDatesByCountry;

  List<String> get genreNames => genres.map((g) => g.name).toList();

  List<int> get genreIds => genres.map((g) => g.id).toList();

  String? get director => directors.isEmpty ? null : directors.first;

  TmdbProviderGroup? providersFor(String countryCode) {
    final exact = providersByCountry[countryCode.toUpperCase()];
    if (exact != null) return exact;
    return null;
  }

  /// Release date for a country when TMDB has regional release info; falls
  /// back to the title's primary release/first-air date.
  String? releaseDateFor(String countryCode) {
    final dates = releaseDatesByCountry[countryCode.toUpperCase()];
    if (dates == null || dates.isEmpty) return summary.releaseDate;
    final wide = dates.where((d) => d.type >= 2 && d.type <= 5).toList();
    final pool = wide.isNotEmpty ? wide : dates;
    pool.sort((a, b) => a.date.compareTo(b.date));
    return pool.first.date;
  }

  /// Cache-preserving serialisation of what we parsed (used for lightweight
  /// backup/inspection; the raw API payload is cached separately).
  Map<String, dynamic> toJson() => <String, dynamic>{
    'summary': summary.toJson(),
    'tagline': tagline,
    'status': status,
    'homepage': homepage,
    'genres': genres.map((g) => g.toJson()).toList(),
    'runtime': runtime,
    'number_of_seasons': numberOfSeasons,
    'number_of_episodes': numberOfEpisodes,
    'seasons': seasons
        .map(
          (s) => <String, dynamic>{
            'season_number': s.seasonNumber,
            'name': s.name,
            'episode_count': s.episodeCount,
            'air_date': s.airDate,
            'overview': s.overview,
            'poster_path': s.posterPath,
          },
        )
        .toList(),
    'belongs_to_collection': collectionId == null
        ? null
        : <String, dynamic>{
            'id': collectionId,
            'name': collectionName,
            'poster_path': collectionPosterPath,
            'backdrop_path': collectionBackdropPath,
          },
    'credits': <String, dynamic>{
      'cast': cast
          .map(
            (c) => <String, dynamic>{
              'id': c.id,
              'name': c.name,
              'character': c.character,
              'profile_path': c.profilePath,
              'order': c.order,
            },
          )
          .toList(),
    },
    'recommendations': <String, dynamic>{
      'results': recommendations.map((t) => t.toJson()).toList(),
    },
    'videos': <String, dynamic>{
      'results': trailer == null
          ? const <dynamic>[]
          : <Map<String, dynamic>>[
              <String, dynamic>{
                'key': trailer!.key,
                'site': trailer!.site,
                'type': trailer!.type,
                'name': trailer!.name,
                'official': trailer!.official,
              },
            ],
    },
    'external_ids': <String, dynamic>{'imdb_id': imdbId},
    'watch/providers': <String, dynamic>{
      'results': providersByCountry.map(
        (country, group) => MapEntry(country, group.toJson()),
      ),
    },
    'next_episode_to_air': nextEpisodeToAir?.toJson(),
    'last_episode_to_air': lastEpisodeToAir?.toJson(),
    'in_production': inProduction,
    'release_dates': <String, dynamic>{
      'results': releaseDatesByCountry.entries
          .map(
            (entry) => <String, dynamic>{
              'iso_3166_1': entry.key,
              'release_dates': entry.value.map((d) => d.toJson()).toList(),
            },
          )
          .toList(),
    },
  };
}

int? _firstPositiveInt(Object? value) {
  if (value is! List) return null;
  for (final item in value) {
    final parsed = _intOrNull(item);
    if (parsed != null && parsed > 0) return parsed;
  }
  return null;
}

T? _firstWhereOrNull<T>(List<T> list, bool Function(T) test) {
  for (final item in list) {
    if (test(item)) return item;
  }
  return null;
}
