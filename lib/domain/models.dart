import 'dart:convert';
import 'dart:math' as math;

enum MediaType { movie, tv }

extension MediaTypeX on MediaType {
  String get key => name;

  String get label => this == MediaType.movie ? 'Movie' : 'TV Show';

  String get pluralLabel => this == MediaType.movie ? 'Movies' : 'TV Shows';
}

MediaType mediaTypeFromKey(String? key) {
  return key == 'tv' ? MediaType.tv : MediaType.movie;
}

/// Every answer the user can give to a title. Any entry means "answered" and
/// therefore never appears in the For You feed again.
enum EntryStatus { watched, want, notSeen, notInterested }

extension EntryStatusX on EntryStatus {
  String get key => name;

  String get label => switch (this) {
    EntryStatus.watched => 'Watched',
    EntryStatus.want => 'Want to watch',
    EntryStatus.notSeen => 'Not seen',
    EntryStatus.notInterested => 'Not interested',
  };

  String get shortLabel => switch (this) {
    EntryStatus.watched => 'Watched',
    EntryStatus.want => 'Watchlist',
    EntryStatus.notSeen => 'Not seen',
    EntryStatus.notInterested => 'Not for me',
  };

  bool get isPositive =>
      this == EntryStatus.watched || this == EntryStatus.want;
}

EntryStatus entryStatusFromKey(String? key) {
  return EntryStatus.values.firstWhere(
    (status) => status.key == key,
    orElse: () => EntryStatus.watched,
  );
}

class SeasonInfo {
  const SeasonInfo({
    required this.number,
    this.name = '',
    this.episodeCount = 0,
    this.airDate,
  });

  factory SeasonInfo.fromJson(Map<String, dynamic> json) {
    return SeasonInfo(
      number: (json['number'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      episodeCount: (json['episodeCount'] as num?)?.toInt() ?? 0,
      airDate: json['airDate'] as String?,
    );
  }

  final int number;
  final String name;
  final int episodeCount;
  final String? airDate;

  String get displayName {
    if (number == 0) return 'Specials';
    if (name.isEmpty || name == 'Season $number') return 'Season $number';
    return 'Season $number · $name';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'number': number,
    'name': name,
    'episodeCount': episodeCount,
    'airDate': airDate,
  };
}

class WatchProvider {
  const WatchProvider({required this.id, required this.name});

  factory WatchProvider.fromJson(Map<String, dynamic> json) {
    return WatchProvider(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
    );
  }

  final int id;
  final String name;

  Map<String, dynamic> toJson() => <String, dynamic>{'id': id, 'name': name};

  @override
  bool operator ==(Object other) =>
      other is WatchProvider && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// One TV episode from TMDB's `next_episode_to_air` / `last_episode_to_air`.
class EpisodeInfo {
  const EpisodeInfo({
    required this.seasonNumber,
    required this.episodeNumber,
    this.name = '',
    this.airDate,
    this.overview,
    this.runtime,
    this.stillPath,
  });

  factory EpisodeInfo.fromJson(Map<String, dynamic> json) {
    return EpisodeInfo(
      seasonNumber: (json['seasonNumber'] as num?)?.toInt() ?? 0,
      episodeNumber: (json['episodeNumber'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      airDate: json['airDate'] as String?,
      overview: json['overview'] as String?,
      runtime: (json['runtime'] as num?)?.toInt(),
      stillPath: json['stillPath'] as String?,
    );
  }

  final int seasonNumber;
  final int episodeNumber;
  final String name;
  final String? airDate;
  final String? overview;
  final int? runtime;
  final String? stillPath;

  String get codeLabel => 'S$seasonNumber E$episodeNumber';

  String get displayName {
    if (name.trim().isEmpty) return codeLabel;
    return '$codeLabel · $name';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'seasonNumber': seasonNumber,
    'episodeNumber': episodeNumber,
    'name': name,
    'airDate': airDate,
    'overview': overview,
    'runtime': runtime,
    'stillPath': stillPath,
  };
}

/// The user's relationship to a title, together with a metadata snapshot so
/// every library screen works offline.
class LibraryEntry {
  const LibraryEntry({
    this.id,
    required this.tmdbId,
    required this.mediaType,
    required this.status,
    required this.title,
    this.originalTitle,
    this.posterPath,
    this.backdropPath,
    this.releaseYear,
    this.overview,
    this.genres = const <String>[],
    this.genreIds = const <int>[],
    this.originalLanguage,
    this.runtime,
    this.seasons = const <SeasonInfo>[],
    this.collectionId,
    this.collectionName,
    this.collectionPosterPath,
    this.director,
    this.cast = const <String>[],
    this.providers = const <WatchProvider>[],
    this.enriched = false,
    this.rating,
    this.loved = false,
    this.notes,
    this.watchYear,
    this.watchAge,
    this.rewatchCount = 0,
    this.watchedSeasons,
    this.watchedEpisodes,
    this.releaseDate,
    this.nextEpisode,
    this.lastEpisode,
    this.showStatus,
    this.watchSoonRank,
    this.progressSeason,
    this.progressEpisode,
    this.metadataRefreshedAt,
    this.source = 'manual',
    required this.addedAt,
    required this.updatedAt,
  });

  final int? id;
  final int tmdbId;
  final MediaType mediaType;
  final EntryStatus status;
  final String title;
  final String? originalTitle;
  final String? posterPath;
  final String? backdropPath;
  final int? releaseYear;
  final String? overview;
  final List<String> genres;
  final List<int> genreIds;
  final String? originalLanguage;

  /// Minutes. For TV this is the per-episode runtime.
  final int? runtime;
  final List<SeasonInfo> seasons;
  final int? collectionId;
  final String? collectionName;
  final String? collectionPosterPath;
  final String? director;
  final List<String> cast;
  final List<WatchProvider> providers;
  final bool enriched;
  final double? rating;
  final bool loved;
  final String? notes;
  final int? watchYear;
  final int? watchAge;
  final int rewatchCount;

  /// Null or empty on a watched TV show means "the whole show".
  final List<int>? watchedSeasons;

  /// Episode-level progress for partially watched seasons: season number ->
  /// watched episode numbers. Fully watched seasons live in [watchedSeasons],
  /// and a whole-show watch ignores this map. Null means no partial season is
  /// stored (entries created before M14 rely on [progressSeason] /
  /// [progressEpisode] as a linear cursor).
  final Map<int, List<int>>? watchedEpisodes;

  /// Exact release / first-air date (`YYYY-MM-DD`) when TMDB knows it.
  final String? releaseDate;

  /// Time-sensitive TV metadata, refreshed daily while on Up Next.
  final EpisodeInfo? nextEpisode;
  final EpisodeInfo? lastEpisode;
  final String? showStatus;

  /// 0..2 when pinned to the three-title "Watch soon" queue.
  final int? watchSoonRank;

  /// In-progress season and how many of its episodes are watched.
  final int? progressSeason;
  final int? progressEpisode;

  /// Last time time-sensitive TMDB metadata was refreshed for Up Next.
  final DateTime? metadataRefreshedAt;
  final String source;
  final DateTime addedAt;
  final DateTime updatedAt;

  String get key => '${mediaType.key}:$tmdbId';

  bool get isWatchSoon => watchSoonRank != null;

  /// On TV a null [watchedSeasons] means the whole show was watched; a list
  /// (even an empty one) means only those seasons were watched.
  bool get hasExplicitSeasons =>
      mediaType == MediaType.tv &&
      status == EntryStatus.watched &&
      watchedSeasons != null;

  bool get isWholeShowWatched =>
      status == EntryStatus.watched &&
      (mediaType == MediaType.movie || !hasExplicitSeasons);

  bool hasWatchedSeason(int seasonNumber) {
    if (status != EntryStatus.watched) return false;
    if (!hasExplicitSeasons) return true;
    if (watchedSeasons!.contains(seasonNumber)) return true;
    final count = regularSeasons
        .where((s) => s.number == seasonNumber)
        .fold<int>(0, (sum, s) => sum + s.episodeCount);
    if (count <= 0) return false;
    final map = watchedEpisodes;
    if (map != null && map.containsKey(seasonNumber)) {
      final watched = map[seasonNumber]!.where((e) => e >= 1 && e <= count);
      return watched.toSet().length >= count;
    }
    if (map == null || !map.containsKey(seasonNumber)) {
      if (progressSeason == seasonNumber) {
        return (progressEpisode ?? 0) >= count;
      }
    }
    return false;
  }

  /// Seasons that matter for a TV show (Specials excluded unless the show has
  /// nothing else).
  List<SeasonInfo> get regularSeasons {
    final regular = seasons.where((s) => s.number > 0).toList();
    return regular.isEmpty ? seasons : regular;
  }

  int get watchedEpisodeCount {
    if (mediaType != MediaType.tv) return 0;
    if (status != EntryStatus.watched) return 0;
    if (!hasExplicitSeasons) {
      return regularSeasons.fold<int>(0, (sum, s) => sum + s.episodeCount);
    }
    final full = watchedSeasons!.toSet();
    final map = watchedEpisodes;
    var total = 0;
    for (final season in regularSeasons) {
      final count = season.episodeCount;
      if (full.contains(season.number)) {
        total += count;
        continue;
      }
      if (count <= 0) continue;
      if (map != null && map.containsKey(season.number)) {
        total += map[season.number]!
            .where((episode) => episode >= 1 && episode <= count)
            .toSet()
            .length;
      } else if (progressSeason == season.number) {
        total += (progressEpisode ?? 0).clamp(0, count);
      }
    }
    return total;
  }

  int get totalEpisodeCount =>
      regularSeasons.fold<int>(0, (sum, s) => sum + s.episodeCount);

  bool get hasUnwatchedSeasons =>
      mediaType == MediaType.tv &&
      status == EntryStatus.watched &&
      regularSeasons.isNotEmpty &&
      hasExplicitSeasons &&
      regularSeasons.any((s) => !watchedSeasons!.contains(s.number));

  /// Best-effort total minutes watched, including rewatches.
  int get watchedMinutes {
    if (status != EntryStatus.watched) return 0;
    final multiplier = 1 + rewatchCount;
    if (mediaType == MediaType.movie) {
      return (runtime ?? 0) * multiplier;
    }
    var minutes = (runtime ?? 0) * watchedEpisodeCount * multiplier;
    if (minutes == 0 && runtime == null) {
      // Unknown runtime: estimate 42 minutes per episode for TV.
      minutes = 42 * watchedEpisodeCount * multiplier;
    }
    return minutes;
  }

  double get watchedHours => watchedMinutes / 60.0;

  LibraryEntry copyWith({
    int? id,
    int? tmdbId,
    MediaType? mediaType,
    EntryStatus? status,
    String? title,
    String? originalTitle,
    String? posterPath,
    String? backdropPath,
    int? releaseYear,
    String? overview,
    List<String>? genres,
    List<int>? genreIds,
    String? originalLanguage,
    int? runtime,
    List<SeasonInfo>? seasons,
    int? collectionId,
    String? collectionName,
    String? collectionPosterPath,
    String? director,
    List<String>? cast,
    List<WatchProvider>? providers,
    bool? enriched,
    double? rating,
    bool clearRating = false,
    bool? loved,
    String? notes,
    bool clearNotes = false,
    int? watchYear,
    int? watchAge,
    bool clearWatchDate = false,
    int? rewatchCount,
    List<int>? watchedSeasons,
    bool clearWatchedSeasons = false,
    Map<int, List<int>>? watchedEpisodes,
    bool clearWatchedEpisodes = false,
    String? releaseDate,
    bool clearReleaseDate = false,
    EpisodeInfo? nextEpisode,
    bool clearNextEpisode = false,
    EpisodeInfo? lastEpisode,
    bool clearLastEpisode = false,
    String? showStatus,
    bool clearShowStatus = false,
    int? watchSoonRank,
    bool clearWatchSoonRank = false,
    int? progressSeason,
    int? progressEpisode,
    bool clearProgress = false,
    DateTime? metadataRefreshedAt,
    String? source,
    DateTime? addedAt,
    DateTime? updatedAt,
  }) {
    return LibraryEntry(
      id: id ?? this.id,
      tmdbId: tmdbId ?? this.tmdbId,
      mediaType: mediaType ?? this.mediaType,
      status: status ?? this.status,
      title: title ?? this.title,
      originalTitle: originalTitle ?? this.originalTitle,
      posterPath: posterPath ?? this.posterPath,
      backdropPath: backdropPath ?? this.backdropPath,
      releaseYear: releaseYear ?? this.releaseYear,
      overview: overview ?? this.overview,
      genres: genres ?? this.genres,
      genreIds: genreIds ?? this.genreIds,
      originalLanguage: originalLanguage ?? this.originalLanguage,
      runtime: runtime ?? this.runtime,
      seasons: seasons ?? this.seasons,
      collectionId: collectionId ?? this.collectionId,
      collectionName: collectionName ?? this.collectionName,
      collectionPosterPath: collectionPosterPath ?? this.collectionPosterPath,
      director: director ?? this.director,
      cast: cast ?? this.cast,
      providers: providers ?? this.providers,
      enriched: enriched ?? this.enriched,
      rating: clearRating ? null : (rating ?? this.rating),
      loved: loved ?? this.loved,
      notes: clearNotes ? null : (notes ?? this.notes),
      watchYear: clearWatchDate ? null : (watchYear ?? this.watchYear),
      watchAge: clearWatchDate ? null : (watchAge ?? this.watchAge),
      rewatchCount: rewatchCount ?? this.rewatchCount,
      watchedSeasons: clearWatchedSeasons
          ? null
          : (watchedSeasons ?? this.watchedSeasons),
      watchedEpisodes: clearWatchedEpisodes
          ? null
          : (watchedEpisodes ?? this.watchedEpisodes),
      releaseDate: clearReleaseDate ? null : (releaseDate ?? this.releaseDate),
      nextEpisode: clearNextEpisode ? null : (nextEpisode ?? this.nextEpisode),
      lastEpisode: clearLastEpisode ? null : (lastEpisode ?? this.lastEpisode),
      showStatus: clearShowStatus ? null : (showStatus ?? this.showStatus),
      watchSoonRank: clearWatchSoonRank
          ? null
          : (watchSoonRank ?? this.watchSoonRank),
      progressSeason: clearProgress
          ? null
          : (progressSeason ?? this.progressSeason),
      progressEpisode: clearProgress
          ? null
          : (progressEpisode ?? this.progressEpisode),
      metadataRefreshedAt: metadataRefreshedAt ?? this.metadataRefreshedAt,
      source: source ?? this.source,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'tmdbId': tmdbId,
    'mediaType': mediaType.key,
    'status': status.key,
    'title': title,
    'originalTitle': originalTitle,
    'posterPath': posterPath,
    'backdropPath': backdropPath,
    'releaseYear': releaseYear,
    'overview': overview,
    'genres': genres,
    'genreIds': genreIds,
    'originalLanguage': originalLanguage,
    'runtime': runtime,
    'seasons': seasons.map((s) => s.toJson()).toList(),
    'collectionId': collectionId,
    'collectionName': collectionName,
    'collectionPosterPath': collectionPosterPath,
    'director': director,
    'cast': cast,
    'providers': providers.map((p) => p.toJson()).toList(),
    'enriched': enriched,
    'rating': rating,
    'loved': loved,
    'notes': notes,
    'watchYear': watchYear,
    'watchAge': watchAge,
    'rewatchCount': rewatchCount,
    'watchedSeasons': watchedSeasons,
    'watchedEpisodes': watchedEpisodes?.map(
      (season, episodes) => MapEntry(season.toString(), episodes),
    ),
    'releaseDate': releaseDate,
    'nextEpisode': nextEpisode?.toJson(),
    'lastEpisode': lastEpisode?.toJson(),
    'showStatus': showStatus,
    'watchSoonRank': watchSoonRank,
    'progressSeason': progressSeason,
    'progressEpisode': progressEpisode,
    'metadataRefreshedAt': metadataRefreshedAt?.toUtc().toIso8601String(),
    'source': source,
    'addedAt': addedAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory LibraryEntry.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return LibraryEntry(
      tmdbId: (json['tmdbId'] as num?)?.toInt() ?? 0,
      mediaType: mediaTypeFromKey(json['mediaType'] as String?),
      status: entryStatusFromKey(json['status'] as String?),
      title: json['title'] as String? ?? '',
      originalTitle: json['originalTitle'] as String?,
      posterPath: json['posterPath'] as String?,
      backdropPath: json['backdropPath'] as String?,
      releaseYear: (json['releaseYear'] as num?)?.toInt(),
      overview: json['overview'] as String?,
      genres: _stringList(json['genres']),
      genreIds: _intList(json['genreIds']),
      originalLanguage: json['originalLanguage'] as String?,
      runtime: (json['runtime'] as num?)?.toInt(),
      seasons: (json['seasons'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map>()
          .map((e) => SeasonInfo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      collectionId: (json['collectionId'] as num?)?.toInt(),
      collectionName: json['collectionName'] as String?,
      collectionPosterPath: json['collectionPosterPath'] as String?,
      director: json['director'] as String?,
      cast: _stringList(json['cast']),
      providers: (json['providers'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map>()
          .map((e) => WatchProvider.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      enriched: json['enriched'] as bool? ?? false,
      rating: (json['rating'] as num?)?.toDouble(),
      loved: json['loved'] as bool? ?? false,
      notes: json['notes'] as String?,
      watchYear: (json['watchYear'] as num?)?.toInt(),
      watchAge: (json['watchAge'] as num?)?.toInt(),
      rewatchCount: (json['rewatchCount'] as num?)?.toInt() ?? 0,
      watchedSeasons: json['watchedSeasons'] == null
          ? null
          : _intList(json['watchedSeasons']),
      watchedEpisodes: _episodeMap(json['watchedEpisodes']),
      releaseDate: json['releaseDate'] as String?,
      nextEpisode: json['nextEpisode'] is Map
          ? EpisodeInfo.fromJson(
              Map<String, dynamic>.from(json['nextEpisode'] as Map),
            )
          : null,
      lastEpisode: json['lastEpisode'] is Map
          ? EpisodeInfo.fromJson(
              Map<String, dynamic>.from(json['lastEpisode'] as Map),
            )
          : null,
      showStatus: json['showStatus'] as String?,
      watchSoonRank: (json['watchSoonRank'] as num?)?.toInt(),
      progressSeason: (json['progressSeason'] as num?)?.toInt(),
      progressEpisode: (json['progressEpisode'] as num?)?.toInt(),
      metadataRefreshedAt: DateTime.tryParse(
        json['metadataRefreshedAt'] as String? ?? '',
      ),
      source: json['source'] as String? ?? 'manual',
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? now,
    );
  }
}

List<String> _stringList(Object? value) {
  if (value is List) {
    return value.map((e) => e.toString()).toList();
  }
  return const <String>[];
}

List<int> _intList(Object? value) {
  if (value is List) {
    return value
        .map((e) => e is num ? e.toInt() : int.tryParse(e.toString()))
        .whereType<int>()
        .toList();
  }
  return const <int>[];
}

Map<int, List<int>>? _episodeMap(Object? value) {
  if (value is! Map) return null;
  final result = <int, List<int>>{};
  value.forEach((key, raw) {
    final season = int.tryParse(key.toString());
    if (season == null || season <= 0) return;
    final episodes = _intList(
      raw,
    ).where((episode) => episode > 0).toSet().toList()..sort();
    if (episodes.isNotEmpty) result[season] = episodes;
  });
  return result.isEmpty ? null : result;
}

/// Personal profile collected in onboarding and editable in Settings.
class UserProfile {
  const UserProfile({
    this.birthYear,
    this.languageCodes = const <String>['en'],
    this.countryCode = 'US',
    this.favoriteGenreIds = const <int>[],
    this.favoriteGenreNames = const <String>[],
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      birthYear: (json['birthYear'] as num?)?.toInt(),
      languageCodes: _stringList(json['languageCodes']),
      countryCode: json['countryCode'] as String? ?? 'US',
      favoriteGenreIds: _intList(json['favoriteGenreIds']),
      favoriteGenreNames: _stringList(json['favoriteGenreNames']),
    );
  }

  final int? birthYear;
  final List<String> languageCodes;
  final String countryCode;
  final List<int> favoriteGenreIds;
  final List<String> favoriteGenreNames;

  bool get isComplete => birthYear != null && languageCodes.isNotEmpty;

  int ageIn(int year) => birthYear == null ? 0 : year - birthYear!;

  int? get currentAge =>
      birthYear == null ? null : DateTime.now().year - birthYear!;

  UserProfile copyWith({
    int? birthYear,
    List<String>? languageCodes,
    String? countryCode,
    List<int>? favoriteGenreIds,
    List<String>? favoriteGenreNames,
  }) {
    return UserProfile(
      birthYear: birthYear ?? this.birthYear,
      languageCodes: languageCodes ?? this.languageCodes,
      countryCode: countryCode ?? this.countryCode,
      favoriteGenreIds: favoriteGenreIds ?? this.favoriteGenreIds,
      favoriteGenreNames: favoriteGenreNames ?? this.favoriteGenreNames,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'birthYear': birthYear,
    'languageCodes': languageCodes,
    'countryCode': countryCode,
    'favoriteGenreIds': favoriteGenreIds,
    'favoriteGenreNames': favoriteGenreNames,
  };
}

/// Learned adjustments for the guessing engine. Maps are keyed by genre id,
/// decade start (e.g. 1990) and original language code.
class TasteWeights {
  const TasteWeights({
    this.genreWeights = const <int, double>{},
    this.decadeWeights = const <int, double>{},
    this.languageWeights = const <String, double>{},
    this.answers = 0,
  });

  factory TasteWeights.fromJson(Map<String, dynamic> json) {
    Map<int, double> intMap(Object? raw) {
      if (raw is! Map) return const <int, double>{};
      final result = <int, double>{};
      raw.forEach((key, value) {
        final k = int.tryParse(key.toString());
        if (k != null && value is num) result[k] = value.toDouble();
      });
      return result;
    }

    Map<String, double> stringMap(Object? raw) {
      if (raw is! Map) return const <String, double>{};
      final result = <String, double>{};
      raw.forEach((key, value) {
        if (value is num) result[key.toString()] = value.toDouble();
      });
      return result;
    }

    return TasteWeights(
      genreWeights: intMap(json['genreWeights']),
      decadeWeights: intMap(json['decadeWeights']),
      languageWeights: stringMap(json['languageWeights']),
      answers: (json['answers'] as num?)?.toInt() ?? 0,
    );
  }

  final Map<int, double> genreWeights;
  final Map<int, double> decadeWeights;
  final Map<String, double> languageWeights;
  final int answers;

  double genreWeight(int id) => genreWeights[id] ?? 0;
  double decadeWeight(int decade) => decadeWeights[decade] ?? 0;
  double languageWeight(String code) => languageWeights[code] ?? 0;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'genreWeights': genreWeights.map((k, v) => MapEntry(k.toString(), v)),
    'decadeWeights': decadeWeights.map((k, v) => MapEntry(k.toString(), v)),
    'languageWeights': languageWeights,
    'answers': answers,
  };
}

/// Progress of the "Time Machine" onboarding. Skippable and resumable.
class OnboardingState {
  const OnboardingState({
    this.started = false,
    this.completed = false,
    this.skipped = false,
    this.eraIndex = 0,
    this.selectedByEra = const <String, List<String>>{},
  });

  factory OnboardingState.fromJson(Map<String, dynamic> json) {
    final raw = json['selectedByEra'];
    final selected = <String, List<String>>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        selected[key.toString()] = _stringList(value);
      });
    }
    return OnboardingState(
      started: json['started'] as bool? ?? false,
      completed: json['completed'] as bool? ?? false,
      skipped: json['skipped'] as bool? ?? false,
      eraIndex: (json['eraIndex'] as num?)?.toInt() ?? 0,
      selectedByEra: selected,
    );
  }

  final bool started;
  final bool completed;
  final bool skipped;
  final int eraIndex;

  /// Era label -> list of `movie:123` / `tv:456` keys the user tapped.
  final Map<String, List<String>> selectedByEra;

  bool get needsAttention => !completed && !skipped;

  OnboardingState copyWith({
    bool? started,
    bool? completed,
    bool? skipped,
    int? eraIndex,
    Map<String, List<String>>? selectedByEra,
  }) {
    return OnboardingState(
      started: started ?? this.started,
      completed: completed ?? this.completed,
      skipped: skipped ?? this.skipped,
      eraIndex: eraIndex ?? this.eraIndex,
      selectedByEra: selectedByEra ?? this.selectedByEra,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'started': started,
    'completed': completed,
    'skipped': skipped,
    'eraIndex': eraIndex,
    'selectedByEra': selectedByEra,
  };
}

/// Everything that lives in the settings key-value table, in one immutable
/// object so the UI reacts to any change at once.
class AppSettings {
  const AppSettings({
    this.profile = const UserProfile(),
    this.onboarding = const OnboardingState(),
    this.weights = const TasteWeights(),
    this.themeModeKey = 'dark',
    this.gridDensity = 3,
    this.listView = false,
    this.airDateNotifications = false,
  });

  final UserProfile profile;
  final OnboardingState onboarding;
  final TasteWeights weights;
  final String themeModeKey;
  final int gridDensity;
  final bool listView;

  /// Local reminders on episode air dates and watchlist release dates.
  final bool airDateNotifications;

  AppSettings copyWith({
    UserProfile? profile,
    OnboardingState? onboarding,
    TasteWeights? weights,
    String? themeModeKey,
    int? gridDensity,
    bool? listView,
    bool? airDateNotifications,
  }) {
    return AppSettings(
      profile: profile ?? this.profile,
      onboarding: onboarding ?? this.onboarding,
      weights: weights ?? this.weights,
      themeModeKey: themeModeKey ?? this.themeModeKey,
      gridDensity: gridDensity ?? this.gridDensity,
      listView: listView ?? this.listView,
      airDateNotifications: airDateNotifications ?? this.airDateNotifications,
    );
  }
}

/// Combinable library filters. Serialises to JSON for saved presets.
class EntryFilter {
  const EntryFilter({
    this.query = '',
    this.mediaType,
    this.genre,
    this.decade,
    this.releaseYear,
    this.watchedYearFrom,
    this.watchedYearTo,
    this.minRating,
    this.lovedOnly = false,
    this.language,
    this.minRuntime,
    this.maxRuntime,
    this.actor,
    this.director,
    this.providerId,
    this.providerName,
  });

  factory EntryFilter.fromJson(Map<String, dynamic> json) {
    return EntryFilter(
      query: json['query'] as String? ?? '',
      mediaType: json['mediaType'] == null
          ? null
          : mediaTypeFromKey(json['mediaType'] as String?),
      genre: json['genre'] as String?,
      decade: (json['decade'] as num?)?.toInt(),
      releaseYear: (json['releaseYear'] as num?)?.toInt(),
      watchedYearFrom: (json['watchedYearFrom'] as num?)?.toInt(),
      watchedYearTo: (json['watchedYearTo'] as num?)?.toInt(),
      minRating: (json['minRating'] as num?)?.toDouble(),
      lovedOnly: json['lovedOnly'] as bool? ?? false,
      language: json['language'] as String?,
      minRuntime: (json['minRuntime'] as num?)?.toInt(),
      maxRuntime: (json['maxRuntime'] as num?)?.toInt(),
      actor: json['actor'] as String?,
      director: json['director'] as String?,
      providerId: (json['providerId'] as num?)?.toInt(),
      providerName: json['providerName'] as String?,
    );
  }

  final String query;
  final MediaType? mediaType;
  final String? genre;
  final int? decade;
  final int? releaseYear;
  final int? watchedYearFrom;
  final int? watchedYearTo;
  final double? minRating;
  final bool lovedOnly;
  final String? language;
  final int? minRuntime;
  final int? maxRuntime;
  final String? actor;
  final String? director;
  final int? providerId;
  final String? providerName;

  bool get hasActiveFilters =>
      mediaType != null ||
      genre != null ||
      decade != null ||
      releaseYear != null ||
      watchedYearFrom != null ||
      watchedYearTo != null ||
      minRating != null ||
      lovedOnly ||
      language != null ||
      minRuntime != null ||
      maxRuntime != null ||
      actor != null ||
      director != null ||
      providerId != null;

  bool get isEmpty => query.trim().isEmpty && !hasActiveFilters;

  EntryFilter copyWith({
    String? query,
    MediaType? mediaType,
    bool clearMediaType = false,
    String? genre,
    bool clearGenre = false,
    int? decade,
    bool clearDecade = false,
    int? releaseYear,
    bool clearReleaseYear = false,
    int? watchedYearFrom,
    bool clearWatchedYearFrom = false,
    int? watchedYearTo,
    bool clearWatchedYearTo = false,
    double? minRating,
    bool clearMinRating = false,
    bool? lovedOnly,
    String? language,
    bool clearLanguage = false,
    int? minRuntime,
    bool clearMinRuntime = false,
    int? maxRuntime,
    bool clearMaxRuntime = false,
    String? actor,
    bool clearActor = false,
    String? director,
    bool clearDirector = false,
    int? providerId,
    String? providerName,
    bool clearProvider = false,
  }) {
    return EntryFilter(
      query: query ?? this.query,
      mediaType: clearMediaType ? null : (mediaType ?? this.mediaType),
      genre: clearGenre ? null : (genre ?? this.genre),
      decade: clearDecade ? null : (decade ?? this.decade),
      releaseYear: clearReleaseYear ? null : (releaseYear ?? this.releaseYear),
      watchedYearFrom: clearWatchedYearFrom
          ? null
          : (watchedYearFrom ?? this.watchedYearFrom),
      watchedYearTo: clearWatchedYearTo
          ? null
          : (watchedYearTo ?? this.watchedYearTo),
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      lovedOnly: lovedOnly ?? this.lovedOnly,
      language: clearLanguage ? null : (language ?? this.language),
      minRuntime: clearMinRuntime ? null : (minRuntime ?? this.minRuntime),
      maxRuntime: clearMaxRuntime ? null : (maxRuntime ?? this.maxRuntime),
      actor: clearActor ? null : (actor ?? this.actor),
      director: clearDirector ? null : (director ?? this.director),
      providerId: clearProvider ? null : (providerId ?? this.providerId),
      providerName: clearProvider ? null : (providerName ?? this.providerName),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'query': query,
    'mediaType': mediaType?.key,
    'genre': genre,
    'decade': decade,
    'releaseYear': releaseYear,
    'watchedYearFrom': watchedYearFrom,
    'watchedYearTo': watchedYearTo,
    'minRating': minRating,
    'lovedOnly': lovedOnly,
    'language': language,
    'minRuntime': minRuntime,
    'maxRuntime': maxRuntime,
    'actor': actor,
    'director': director,
    'providerId': providerId,
    'providerName': providerName,
  };
}

class FilterPreset {
  const FilterPreset({
    this.id,
    required this.name,
    required this.filter,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final EntryFilter filter;
  final DateTime createdAt;
}

/// A title shown in the For You candidate pool, before scoring.
class FeedCandidate {
  const FeedCandidate({
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    this.originalTitle,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.releaseYear,
    this.voteAverage = 0,
    this.voteCount = 0,
    this.popularity = 0,
    this.genreIds = const <int>[],
    this.originalLanguage,
    this.collectionId,
    this.source = 'discover',
    this.reasonTitle,
  });

  final int tmdbId;
  final MediaType mediaType;
  final String title;
  final String? originalTitle;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final int? releaseYear;
  final double voteAverage;
  final int voteCount;
  final double popularity;
  final List<int> genreIds;
  final String? originalLanguage;

  /// Set when the candidate belongs to a franchise with a watched entry.
  final int? collectionId;
  final String source;

  /// Title of the watched entry that produced this candidate (recommendation
  /// or franchise seed), used for the "Because you watched …" reason.
  final String? reasonTitle;

  String get key => '${mediaType.key}:$tmdbId';

  FeedCandidate copyWith({
    int? collectionId,
    String? source,
    String? reasonTitle,
  }) {
    return FeedCandidate(
      tmdbId: tmdbId,
      mediaType: mediaType,
      title: title,
      originalTitle: originalTitle,
      overview: overview,
      posterPath: posterPath,
      backdropPath: backdropPath,
      releaseYear: releaseYear,
      voteAverage: voteAverage,
      voteCount: voteCount,
      popularity: popularity,
      genreIds: genreIds,
      originalLanguage: originalLanguage,
      collectionId: collectionId ?? this.collectionId,
      source: source ?? this.source,
      reasonTitle: reasonTitle ?? this.reasonTitle,
    );
  }
}

int? parseYear(String? date) {
  if (date == null || date.length < 4) return null;
  return int.tryParse(date.substring(0, 4));
}

int decadeOf(int year) => (year ~/ 10) * 10;

/// Formats minutes as "1h 42m" / "42m".
String formatRuntime(int? minutes) {
  if (minutes == null || minutes <= 0) return '';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '${m}m';
  if (m == 0) return '${h}h';
  return '${h}h ${m}m';
}

/// Formats hours for Taste DNA: "128 h" / "12.5 h".
String formatHours(double hours) {
  if (hours <= 0) return '0 h';
  if (hours < 10) return '${(hours * 10).round() / 10} h';
  return '${hours.round()} h';
}

/// Normalises a title for fuzzy comparisons (imports, duplicates).
String normalizeTitle(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final isAsciiLetter =
        (ch.codeUnitAt(0) >= 97 && ch.codeUnitAt(0) <= 122) ||
        (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57);
    if (isAsciiLetter) {
      buffer.write(ch);
    } else if (ch == ' ') {
      buffer.write(' ');
    }
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Shortest distance between two years (used by import matching).
int yearDistance(int? a, int? b) {
  if (a == null || b == null) return 9999;
  return math.max(a, b) - math.min(a, b);
}

/// Safe JSON decode for text columns.
dynamic decodeJsonOrNull(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    return jsonDecode(raw);
  } catch (_) {
    return null;
  }
}

/// Library sort options. Each has a sensible default direction.
enum LibrarySort {
  dateAdded,
  dateWatched,
  releaseDate,
  myRating,
  title,
  runtime,
}

extension LibrarySortX on LibrarySort {
  String get label => switch (this) {
    LibrarySort.dateAdded => 'Date added',
    LibrarySort.dateWatched => 'Date watched',
    LibrarySort.releaseDate => 'Release date',
    LibrarySort.myRating => 'My rating',
    LibrarySort.title => 'Title',
    LibrarySort.runtime => 'Runtime',
  };

  bool get defaultsToAscending => this == LibrarySort.title;
}

/// Distinct values present in the user's library, used to power filter pickers.
class LibraryFacets {
  const LibraryFacets({
    this.genres = const <String>[],
    this.languages = const <String>[],
    this.actors = const <String>[],
    this.directors = const <String>[],
    this.providers = const <WatchProvider>[],
    this.decades = const <int>[],
    this.releaseYears = const <int>[],
    this.watchedYears = const <int>[],
  });

  final List<String> genres;
  final List<String> languages;
  final List<String> actors;
  final List<String> directors;
  final List<WatchProvider> providers;
  final List<int> decades;
  final List<int> releaseYears;
  final List<int> watchedYears;
}
