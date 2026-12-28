// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $EntriesTable extends Entries with TableInfo<$EntriesTable, EntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _tmdbIdMeta = const VerificationMeta('tmdbId');
  @override
  late final GeneratedColumn<int> tmdbId = GeneratedColumn<int>(
    'tmdb_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mediaTypeMeta = const VerificationMeta(
    'mediaType',
  );
  @override
  late final GeneratedColumn<String> mediaType = GeneratedColumn<String>(
    'media_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originalTitleMeta = const VerificationMeta(
    'originalTitle',
  );
  @override
  late final GeneratedColumn<String> originalTitle = GeneratedColumn<String>(
    'original_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _posterPathMeta = const VerificationMeta(
    'posterPath',
  );
  @override
  late final GeneratedColumn<String> posterPath = GeneratedColumn<String>(
    'poster_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _backdropPathMeta = const VerificationMeta(
    'backdropPath',
  );
  @override
  late final GeneratedColumn<String> backdropPath = GeneratedColumn<String>(
    'backdrop_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _releaseYearMeta = const VerificationMeta(
    'releaseYear',
  );
  @override
  late final GeneratedColumn<int> releaseYear = GeneratedColumn<int>(
    'release_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _overviewMeta = const VerificationMeta(
    'overview',
  );
  @override
  late final GeneratedColumn<String> overview = GeneratedColumn<String>(
    'overview',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _genresMeta = const VerificationMeta('genres');
  @override
  late final GeneratedColumn<String> genres = GeneratedColumn<String>(
    'genres',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _genreIdsMeta = const VerificationMeta(
    'genreIds',
  );
  @override
  late final GeneratedColumn<String> genreIds = GeneratedColumn<String>(
    'genre_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _originalLanguageMeta = const VerificationMeta(
    'originalLanguage',
  );
  @override
  late final GeneratedColumn<String> originalLanguage = GeneratedColumn<String>(
    'original_language',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _runtimeMeta = const VerificationMeta(
    'runtime',
  );
  @override
  late final GeneratedColumn<int> runtime = GeneratedColumn<int>(
    'runtime',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seasonsMeta = const VerificationMeta(
    'seasons',
  );
  @override
  late final GeneratedColumn<String> seasons = GeneratedColumn<String>(
    'seasons',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _collectionIdMeta = const VerificationMeta(
    'collectionId',
  );
  @override
  late final GeneratedColumn<int> collectionId = GeneratedColumn<int>(
    'collection_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _collectionNameMeta = const VerificationMeta(
    'collectionName',
  );
  @override
  late final GeneratedColumn<String> collectionName = GeneratedColumn<String>(
    'collection_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _collectionPosterPathMeta =
      const VerificationMeta('collectionPosterPath');
  @override
  late final GeneratedColumn<String> collectionPosterPath =
      GeneratedColumn<String>(
        'collection_poster_path',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _directorMeta = const VerificationMeta(
    'director',
  );
  @override
  late final GeneratedColumn<String> director = GeneratedColumn<String>(
    'director',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _castMeta = const VerificationMeta('cast');
  @override
  late final GeneratedColumn<String> cast = GeneratedColumn<String>(
    'cast',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _providersMeta = const VerificationMeta(
    'providers',
  );
  @override
  late final GeneratedColumn<String> providers = GeneratedColumn<String>(
    'providers',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _providerIdsMeta = const VerificationMeta(
    'providerIds',
  );
  @override
  late final GeneratedColumn<String> providerIds = GeneratedColumn<String>(
    'provider_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(','),
  );
  static const VerificationMeta _enrichedMeta = const VerificationMeta(
    'enriched',
  );
  @override
  late final GeneratedColumn<bool> enriched = GeneratedColumn<bool>(
    'enriched',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enriched" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lovedMeta = const VerificationMeta('loved');
  @override
  late final GeneratedColumn<bool> loved = GeneratedColumn<bool>(
    'loved',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("loved" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _watchYearMeta = const VerificationMeta(
    'watchYear',
  );
  @override
  late final GeneratedColumn<int> watchYear = GeneratedColumn<int>(
    'watch_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _watchAgeMeta = const VerificationMeta(
    'watchAge',
  );
  @override
  late final GeneratedColumn<int> watchAge = GeneratedColumn<int>(
    'watch_age',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rewatchCountMeta = const VerificationMeta(
    'rewatchCount',
  );
  @override
  late final GeneratedColumn<int> rewatchCount = GeneratedColumn<int>(
    'rewatch_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _watchedSeasonsMeta = const VerificationMeta(
    'watchedSeasons',
  );
  @override
  late final GeneratedColumn<String> watchedSeasons = GeneratedColumn<String>(
    'watched_seasons',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _watchedEpisodesMeta = const VerificationMeta(
    'watchedEpisodes',
  );
  @override
  late final GeneratedColumn<String> watchedEpisodes = GeneratedColumn<String>(
    'watched_episodes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _releaseDateMeta = const VerificationMeta(
    'releaseDate',
  );
  @override
  late final GeneratedColumn<String> releaseDate = GeneratedColumn<String>(
    'release_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextEpisodeMeta = const VerificationMeta(
    'nextEpisode',
  );
  @override
  late final GeneratedColumn<String> nextEpisode = GeneratedColumn<String>(
    'next_episode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastEpisodeMeta = const VerificationMeta(
    'lastEpisode',
  );
  @override
  late final GeneratedColumn<String> lastEpisode = GeneratedColumn<String>(
    'last_episode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _showStatusMeta = const VerificationMeta(
    'showStatus',
  );
  @override
  late final GeneratedColumn<String> showStatus = GeneratedColumn<String>(
    'show_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _watchSoonRankMeta = const VerificationMeta(
    'watchSoonRank',
  );
  @override
  late final GeneratedColumn<int> watchSoonRank = GeneratedColumn<int>(
    'watch_soon_rank',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _progressSeasonMeta = const VerificationMeta(
    'progressSeason',
  );
  @override
  late final GeneratedColumn<int> progressSeason = GeneratedColumn<int>(
    'progress_season',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _progressEpisodeMeta = const VerificationMeta(
    'progressEpisode',
  );
  @override
  late final GeneratedColumn<int> progressEpisode = GeneratedColumn<int>(
    'progress_episode',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metadataRefreshedAtMeta =
      const VerificationMeta('metadataRefreshedAt');
  @override
  late final GeneratedColumn<DateTime> metadataRefreshedAt =
      GeneratedColumn<DateTime>(
        'metadata_refreshed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('manual'),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    tmdbId,
    mediaType,
    status,
    title,
    originalTitle,
    posterPath,
    backdropPath,
    releaseYear,
    overview,
    genres,
    genreIds,
    originalLanguage,
    runtime,
    seasons,
    collectionId,
    collectionName,
    collectionPosterPath,
    director,
    cast,
    providers,
    providerIds,
    enriched,
    rating,
    loved,
    notes,
    watchYear,
    watchAge,
    rewatchCount,
    watchedSeasons,
    watchedEpisodes,
    releaseDate,
    nextEpisode,
    lastEpisode,
    showStatus,
    watchSoonRank,
    progressSeason,
    progressEpisode,
    metadataRefreshedAt,
    source,
    addedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('tmdb_id')) {
      context.handle(
        _tmdbIdMeta,
        tmdbId.isAcceptableOrUnknown(data['tmdb_id']!, _tmdbIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tmdbIdMeta);
    }
    if (data.containsKey('media_type')) {
      context.handle(
        _mediaTypeMeta,
        mediaType.isAcceptableOrUnknown(data['media_type']!, _mediaTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaTypeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('original_title')) {
      context.handle(
        _originalTitleMeta,
        originalTitle.isAcceptableOrUnknown(
          data['original_title']!,
          _originalTitleMeta,
        ),
      );
    }
    if (data.containsKey('poster_path')) {
      context.handle(
        _posterPathMeta,
        posterPath.isAcceptableOrUnknown(data['poster_path']!, _posterPathMeta),
      );
    }
    if (data.containsKey('backdrop_path')) {
      context.handle(
        _backdropPathMeta,
        backdropPath.isAcceptableOrUnknown(
          data['backdrop_path']!,
          _backdropPathMeta,
        ),
      );
    }
    if (data.containsKey('release_year')) {
      context.handle(
        _releaseYearMeta,
        releaseYear.isAcceptableOrUnknown(
          data['release_year']!,
          _releaseYearMeta,
        ),
      );
    }
    if (data.containsKey('overview')) {
      context.handle(
        _overviewMeta,
        overview.isAcceptableOrUnknown(data['overview']!, _overviewMeta),
      );
    }
    if (data.containsKey('genres')) {
      context.handle(
        _genresMeta,
        genres.isAcceptableOrUnknown(data['genres']!, _genresMeta),
      );
    }
    if (data.containsKey('genre_ids')) {
      context.handle(
        _genreIdsMeta,
        genreIds.isAcceptableOrUnknown(data['genre_ids']!, _genreIdsMeta),
      );
    }
    if (data.containsKey('original_language')) {
      context.handle(
        _originalLanguageMeta,
        originalLanguage.isAcceptableOrUnknown(
          data['original_language']!,
          _originalLanguageMeta,
        ),
      );
    }
    if (data.containsKey('runtime')) {
      context.handle(
        _runtimeMeta,
        runtime.isAcceptableOrUnknown(data['runtime']!, _runtimeMeta),
      );
    }
    if (data.containsKey('seasons')) {
      context.handle(
        _seasonsMeta,
        seasons.isAcceptableOrUnknown(data['seasons']!, _seasonsMeta),
      );
    }
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(
          data['collection_id']!,
          _collectionIdMeta,
        ),
      );
    }
    if (data.containsKey('collection_name')) {
      context.handle(
        _collectionNameMeta,
        collectionName.isAcceptableOrUnknown(
          data['collection_name']!,
          _collectionNameMeta,
        ),
      );
    }
    if (data.containsKey('collection_poster_path')) {
      context.handle(
        _collectionPosterPathMeta,
        collectionPosterPath.isAcceptableOrUnknown(
          data['collection_poster_path']!,
          _collectionPosterPathMeta,
        ),
      );
    }
    if (data.containsKey('director')) {
      context.handle(
        _directorMeta,
        director.isAcceptableOrUnknown(data['director']!, _directorMeta),
      );
    }
    if (data.containsKey('cast')) {
      context.handle(
        _castMeta,
        cast.isAcceptableOrUnknown(data['cast']!, _castMeta),
      );
    }
    if (data.containsKey('providers')) {
      context.handle(
        _providersMeta,
        providers.isAcceptableOrUnknown(data['providers']!, _providersMeta),
      );
    }
    if (data.containsKey('provider_ids')) {
      context.handle(
        _providerIdsMeta,
        providerIds.isAcceptableOrUnknown(
          data['provider_ids']!,
          _providerIdsMeta,
        ),
      );
    }
    if (data.containsKey('enriched')) {
      context.handle(
        _enrichedMeta,
        enriched.isAcceptableOrUnknown(data['enriched']!, _enrichedMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('loved')) {
      context.handle(
        _lovedMeta,
        loved.isAcceptableOrUnknown(data['loved']!, _lovedMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('watch_year')) {
      context.handle(
        _watchYearMeta,
        watchYear.isAcceptableOrUnknown(data['watch_year']!, _watchYearMeta),
      );
    }
    if (data.containsKey('watch_age')) {
      context.handle(
        _watchAgeMeta,
        watchAge.isAcceptableOrUnknown(data['watch_age']!, _watchAgeMeta),
      );
    }
    if (data.containsKey('rewatch_count')) {
      context.handle(
        _rewatchCountMeta,
        rewatchCount.isAcceptableOrUnknown(
          data['rewatch_count']!,
          _rewatchCountMeta,
        ),
      );
    }
    if (data.containsKey('watched_seasons')) {
      context.handle(
        _watchedSeasonsMeta,
        watchedSeasons.isAcceptableOrUnknown(
          data['watched_seasons']!,
          _watchedSeasonsMeta,
        ),
      );
    }
    if (data.containsKey('watched_episodes')) {
      context.handle(
        _watchedEpisodesMeta,
        watchedEpisodes.isAcceptableOrUnknown(
          data['watched_episodes']!,
          _watchedEpisodesMeta,
        ),
      );
    }
    if (data.containsKey('release_date')) {
      context.handle(
        _releaseDateMeta,
        releaseDate.isAcceptableOrUnknown(
          data['release_date']!,
          _releaseDateMeta,
        ),
      );
    }
    if (data.containsKey('next_episode')) {
      context.handle(
        _nextEpisodeMeta,
        nextEpisode.isAcceptableOrUnknown(
          data['next_episode']!,
          _nextEpisodeMeta,
        ),
      );
    }
    if (data.containsKey('last_episode')) {
      context.handle(
        _lastEpisodeMeta,
        lastEpisode.isAcceptableOrUnknown(
          data['last_episode']!,
          _lastEpisodeMeta,
        ),
      );
    }
    if (data.containsKey('show_status')) {
      context.handle(
        _showStatusMeta,
        showStatus.isAcceptableOrUnknown(data['show_status']!, _showStatusMeta),
      );
    }
    if (data.containsKey('watch_soon_rank')) {
      context.handle(
        _watchSoonRankMeta,
        watchSoonRank.isAcceptableOrUnknown(
          data['watch_soon_rank']!,
          _watchSoonRankMeta,
        ),
      );
    }
    if (data.containsKey('progress_season')) {
      context.handle(
        _progressSeasonMeta,
        progressSeason.isAcceptableOrUnknown(
          data['progress_season']!,
          _progressSeasonMeta,
        ),
      );
    }
    if (data.containsKey('progress_episode')) {
      context.handle(
        _progressEpisodeMeta,
        progressEpisode.isAcceptableOrUnknown(
          data['progress_episode']!,
          _progressEpisodeMeta,
        ),
      );
    }
    if (data.containsKey('metadata_refreshed_at')) {
      context.handle(
        _metadataRefreshedAtMeta,
        metadataRefreshedAt.isAcceptableOrUnknown(
          data['metadata_refreshed_at']!,
          _metadataRefreshedAtMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {tmdbId, mediaType},
  ];
  @override
  EntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      tmdbId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tmdb_id'],
      )!,
      mediaType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_type'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      originalTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_title'],
      ),
      posterPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}poster_path'],
      ),
      backdropPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backdrop_path'],
      ),
      releaseYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}release_year'],
      ),
      overview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}overview'],
      ),
      genres: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genres'],
      )!,
      genreIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre_ids'],
      )!,
      originalLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_language'],
      ),
      runtime: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}runtime'],
      ),
      seasons: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}seasons'],
      )!,
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}collection_id'],
      ),
      collectionName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_name'],
      ),
      collectionPosterPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_poster_path'],
      ),
      director: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}director'],
      ),
      cast: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cast'],
      )!,
      providers: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}providers'],
      )!,
      providerIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_ids'],
      )!,
      enriched: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enriched'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      ),
      loved: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}loved'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      watchYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}watch_year'],
      ),
      watchAge: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}watch_age'],
      ),
      rewatchCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rewatch_count'],
      )!,
      watchedSeasons: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}watched_seasons'],
      ),
      watchedEpisodes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}watched_episodes'],
      ),
      releaseDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}release_date'],
      ),
      nextEpisode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_episode'],
      ),
      lastEpisode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_episode'],
      ),
      showStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}show_status'],
      ),
      watchSoonRank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}watch_soon_rank'],
      ),
      progressSeason: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}progress_season'],
      ),
      progressEpisode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}progress_episode'],
      ),
      metadataRefreshedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}metadata_refreshed_at'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $EntriesTable createAlias(String alias) {
    return $EntriesTable(attachedDatabase, alias);
  }
}

class EntryRow extends DataClass implements Insertable<EntryRow> {
  final int id;
  final int tmdbId;
  final String mediaType;
  final String status;
  final String title;
  final String? originalTitle;
  final String? posterPath;
  final String? backdropPath;
  final int? releaseYear;
  final String? overview;
  final String genres;
  final String genreIds;
  final String? originalLanguage;
  final int? runtime;
  final String seasons;
  final int? collectionId;
  final String? collectionName;
  final String? collectionPosterPath;
  final String? director;
  final String cast;
  final String providers;

  /// Comma-wrapped provider ids (",8,119,") for fast SQL membership tests.
  final String providerIds;
  final bool enriched;
  final double? rating;
  final bool loved;
  final String? notes;
  final int? watchYear;
  final int? watchAge;
  final int rewatchCount;
  final String? watchedSeasons;

  /// Partial-season episode map json: season number -> watched episodes.
  final String? watchedEpisodes;

  /// Exact release/first-air date (`YYYY-MM-DD`) for release radar and dates.
  final String? releaseDate;

  /// TV metadata snapshots: next/last episode json and TMDB show status.
  final String? nextEpisode;
  final String? lastEpisode;
  final String? showStatus;

  /// 0..2 when pinned to the three-title "Watch soon" queue.
  final int? watchSoonRank;

  /// Current season episode progress (only for TV shows being watched).
  final int? progressSeason;
  final int? progressEpisode;

  /// When Up Next metadata (release dates, next episode) was last refreshed.
  final DateTime? metadataRefreshedAt;
  final String source;
  final DateTime addedAt;
  final DateTime updatedAt;
  const EntryRow({
    required this.id,
    required this.tmdbId,
    required this.mediaType,
    required this.status,
    required this.title,
    this.originalTitle,
    this.posterPath,
    this.backdropPath,
    this.releaseYear,
    this.overview,
    required this.genres,
    required this.genreIds,
    this.originalLanguage,
    this.runtime,
    required this.seasons,
    this.collectionId,
    this.collectionName,
    this.collectionPosterPath,
    this.director,
    required this.cast,
    required this.providers,
    required this.providerIds,
    required this.enriched,
    this.rating,
    required this.loved,
    this.notes,
    this.watchYear,
    this.watchAge,
    required this.rewatchCount,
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
    required this.source,
    required this.addedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['tmdb_id'] = Variable<int>(tmdbId);
    map['media_type'] = Variable<String>(mediaType);
    map['status'] = Variable<String>(status);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || originalTitle != null) {
      map['original_title'] = Variable<String>(originalTitle);
    }
    if (!nullToAbsent || posterPath != null) {
      map['poster_path'] = Variable<String>(posterPath);
    }
    if (!nullToAbsent || backdropPath != null) {
      map['backdrop_path'] = Variable<String>(backdropPath);
    }
    if (!nullToAbsent || releaseYear != null) {
      map['release_year'] = Variable<int>(releaseYear);
    }
    if (!nullToAbsent || overview != null) {
      map['overview'] = Variable<String>(overview);
    }
    map['genres'] = Variable<String>(genres);
    map['genre_ids'] = Variable<String>(genreIds);
    if (!nullToAbsent || originalLanguage != null) {
      map['original_language'] = Variable<String>(originalLanguage);
    }
    if (!nullToAbsent || runtime != null) {
      map['runtime'] = Variable<int>(runtime);
    }
    map['seasons'] = Variable<String>(seasons);
    if (!nullToAbsent || collectionId != null) {
      map['collection_id'] = Variable<int>(collectionId);
    }
    if (!nullToAbsent || collectionName != null) {
      map['collection_name'] = Variable<String>(collectionName);
    }
    if (!nullToAbsent || collectionPosterPath != null) {
      map['collection_poster_path'] = Variable<String>(collectionPosterPath);
    }
    if (!nullToAbsent || director != null) {
      map['director'] = Variable<String>(director);
    }
    map['cast'] = Variable<String>(cast);
    map['providers'] = Variable<String>(providers);
    map['provider_ids'] = Variable<String>(providerIds);
    map['enriched'] = Variable<bool>(enriched);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<double>(rating);
    }
    map['loved'] = Variable<bool>(loved);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || watchYear != null) {
      map['watch_year'] = Variable<int>(watchYear);
    }
    if (!nullToAbsent || watchAge != null) {
      map['watch_age'] = Variable<int>(watchAge);
    }
    map['rewatch_count'] = Variable<int>(rewatchCount);
    if (!nullToAbsent || watchedSeasons != null) {
      map['watched_seasons'] = Variable<String>(watchedSeasons);
    }
    if (!nullToAbsent || watchedEpisodes != null) {
      map['watched_episodes'] = Variable<String>(watchedEpisodes);
    }
    if (!nullToAbsent || releaseDate != null) {
      map['release_date'] = Variable<String>(releaseDate);
    }
    if (!nullToAbsent || nextEpisode != null) {
      map['next_episode'] = Variable<String>(nextEpisode);
    }
    if (!nullToAbsent || lastEpisode != null) {
      map['last_episode'] = Variable<String>(lastEpisode);
    }
    if (!nullToAbsent || showStatus != null) {
      map['show_status'] = Variable<String>(showStatus);
    }
    if (!nullToAbsent || watchSoonRank != null) {
      map['watch_soon_rank'] = Variable<int>(watchSoonRank);
    }
    if (!nullToAbsent || progressSeason != null) {
      map['progress_season'] = Variable<int>(progressSeason);
    }
    if (!nullToAbsent || progressEpisode != null) {
      map['progress_episode'] = Variable<int>(progressEpisode);
    }
    if (!nullToAbsent || metadataRefreshedAt != null) {
      map['metadata_refreshed_at'] = Variable<DateTime>(metadataRefreshedAt);
    }
    map['source'] = Variable<String>(source);
    map['added_at'] = Variable<DateTime>(addedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  EntriesCompanion toCompanion(bool nullToAbsent) {
    return EntriesCompanion(
      id: Value(id),
      tmdbId: Value(tmdbId),
      mediaType: Value(mediaType),
      status: Value(status),
      title: Value(title),
      originalTitle: originalTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(originalTitle),
      posterPath: posterPath == null && nullToAbsent
          ? const Value.absent()
          : Value(posterPath),
      backdropPath: backdropPath == null && nullToAbsent
          ? const Value.absent()
          : Value(backdropPath),
      releaseYear: releaseYear == null && nullToAbsent
          ? const Value.absent()
          : Value(releaseYear),
      overview: overview == null && nullToAbsent
          ? const Value.absent()
          : Value(overview),
      genres: Value(genres),
      genreIds: Value(genreIds),
      originalLanguage: originalLanguage == null && nullToAbsent
          ? const Value.absent()
          : Value(originalLanguage),
      runtime: runtime == null && nullToAbsent
          ? const Value.absent()
          : Value(runtime),
      seasons: Value(seasons),
      collectionId: collectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(collectionId),
      collectionName: collectionName == null && nullToAbsent
          ? const Value.absent()
          : Value(collectionName),
      collectionPosterPath: collectionPosterPath == null && nullToAbsent
          ? const Value.absent()
          : Value(collectionPosterPath),
      director: director == null && nullToAbsent
          ? const Value.absent()
          : Value(director),
      cast: Value(cast),
      providers: Value(providers),
      providerIds: Value(providerIds),
      enriched: Value(enriched),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      loved: Value(loved),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      watchYear: watchYear == null && nullToAbsent
          ? const Value.absent()
          : Value(watchYear),
      watchAge: watchAge == null && nullToAbsent
          ? const Value.absent()
          : Value(watchAge),
      rewatchCount: Value(rewatchCount),
      watchedSeasons: watchedSeasons == null && nullToAbsent
          ? const Value.absent()
          : Value(watchedSeasons),
      watchedEpisodes: watchedEpisodes == null && nullToAbsent
          ? const Value.absent()
          : Value(watchedEpisodes),
      releaseDate: releaseDate == null && nullToAbsent
          ? const Value.absent()
          : Value(releaseDate),
      nextEpisode: nextEpisode == null && nullToAbsent
          ? const Value.absent()
          : Value(nextEpisode),
      lastEpisode: lastEpisode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastEpisode),
      showStatus: showStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(showStatus),
      watchSoonRank: watchSoonRank == null && nullToAbsent
          ? const Value.absent()
          : Value(watchSoonRank),
      progressSeason: progressSeason == null && nullToAbsent
          ? const Value.absent()
          : Value(progressSeason),
      progressEpisode: progressEpisode == null && nullToAbsent
          ? const Value.absent()
          : Value(progressEpisode),
      metadataRefreshedAt: metadataRefreshedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(metadataRefreshedAt),
      source: Value(source),
      addedAt: Value(addedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory EntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryRow(
      id: serializer.fromJson<int>(json['id']),
      tmdbId: serializer.fromJson<int>(json['tmdbId']),
      mediaType: serializer.fromJson<String>(json['mediaType']),
      status: serializer.fromJson<String>(json['status']),
      title: serializer.fromJson<String>(json['title']),
      originalTitle: serializer.fromJson<String?>(json['originalTitle']),
      posterPath: serializer.fromJson<String?>(json['posterPath']),
      backdropPath: serializer.fromJson<String?>(json['backdropPath']),
      releaseYear: serializer.fromJson<int?>(json['releaseYear']),
      overview: serializer.fromJson<String?>(json['overview']),
      genres: serializer.fromJson<String>(json['genres']),
      genreIds: serializer.fromJson<String>(json['genreIds']),
      originalLanguage: serializer.fromJson<String?>(json['originalLanguage']),
      runtime: serializer.fromJson<int?>(json['runtime']),
      seasons: serializer.fromJson<String>(json['seasons']),
      collectionId: serializer.fromJson<int?>(json['collectionId']),
      collectionName: serializer.fromJson<String?>(json['collectionName']),
      collectionPosterPath: serializer.fromJson<String?>(
        json['collectionPosterPath'],
      ),
      director: serializer.fromJson<String?>(json['director']),
      cast: serializer.fromJson<String>(json['cast']),
      providers: serializer.fromJson<String>(json['providers']),
      providerIds: serializer.fromJson<String>(json['providerIds']),
      enriched: serializer.fromJson<bool>(json['enriched']),
      rating: serializer.fromJson<double?>(json['rating']),
      loved: serializer.fromJson<bool>(json['loved']),
      notes: serializer.fromJson<String?>(json['notes']),
      watchYear: serializer.fromJson<int?>(json['watchYear']),
      watchAge: serializer.fromJson<int?>(json['watchAge']),
      rewatchCount: serializer.fromJson<int>(json['rewatchCount']),
      watchedSeasons: serializer.fromJson<String?>(json['watchedSeasons']),
      watchedEpisodes: serializer.fromJson<String?>(json['watchedEpisodes']),
      releaseDate: serializer.fromJson<String?>(json['releaseDate']),
      nextEpisode: serializer.fromJson<String?>(json['nextEpisode']),
      lastEpisode: serializer.fromJson<String?>(json['lastEpisode']),
      showStatus: serializer.fromJson<String?>(json['showStatus']),
      watchSoonRank: serializer.fromJson<int?>(json['watchSoonRank']),
      progressSeason: serializer.fromJson<int?>(json['progressSeason']),
      progressEpisode: serializer.fromJson<int?>(json['progressEpisode']),
      metadataRefreshedAt: serializer.fromJson<DateTime?>(
        json['metadataRefreshedAt'],
      ),
      source: serializer.fromJson<String>(json['source']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'tmdbId': serializer.toJson<int>(tmdbId),
      'mediaType': serializer.toJson<String>(mediaType),
      'status': serializer.toJson<String>(status),
      'title': serializer.toJson<String>(title),
      'originalTitle': serializer.toJson<String?>(originalTitle),
      'posterPath': serializer.toJson<String?>(posterPath),
      'backdropPath': serializer.toJson<String?>(backdropPath),
      'releaseYear': serializer.toJson<int?>(releaseYear),
      'overview': serializer.toJson<String?>(overview),
      'genres': serializer.toJson<String>(genres),
      'genreIds': serializer.toJson<String>(genreIds),
      'originalLanguage': serializer.toJson<String?>(originalLanguage),
      'runtime': serializer.toJson<int?>(runtime),
      'seasons': serializer.toJson<String>(seasons),
      'collectionId': serializer.toJson<int?>(collectionId),
      'collectionName': serializer.toJson<String?>(collectionName),
      'collectionPosterPath': serializer.toJson<String?>(collectionPosterPath),
      'director': serializer.toJson<String?>(director),
      'cast': serializer.toJson<String>(cast),
      'providers': serializer.toJson<String>(providers),
      'providerIds': serializer.toJson<String>(providerIds),
      'enriched': serializer.toJson<bool>(enriched),
      'rating': serializer.toJson<double?>(rating),
      'loved': serializer.toJson<bool>(loved),
      'notes': serializer.toJson<String?>(notes),
      'watchYear': serializer.toJson<int?>(watchYear),
      'watchAge': serializer.toJson<int?>(watchAge),
      'rewatchCount': serializer.toJson<int>(rewatchCount),
      'watchedSeasons': serializer.toJson<String?>(watchedSeasons),
      'watchedEpisodes': serializer.toJson<String?>(watchedEpisodes),
      'releaseDate': serializer.toJson<String?>(releaseDate),
      'nextEpisode': serializer.toJson<String?>(nextEpisode),
      'lastEpisode': serializer.toJson<String?>(lastEpisode),
      'showStatus': serializer.toJson<String?>(showStatus),
      'watchSoonRank': serializer.toJson<int?>(watchSoonRank),
      'progressSeason': serializer.toJson<int?>(progressSeason),
      'progressEpisode': serializer.toJson<int?>(progressEpisode),
      'metadataRefreshedAt': serializer.toJson<DateTime?>(metadataRefreshedAt),
      'source': serializer.toJson<String>(source),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  EntryRow copyWith({
    int? id,
    int? tmdbId,
    String? mediaType,
    String? status,
    String? title,
    Value<String?> originalTitle = const Value.absent(),
    Value<String?> posterPath = const Value.absent(),
    Value<String?> backdropPath = const Value.absent(),
    Value<int?> releaseYear = const Value.absent(),
    Value<String?> overview = const Value.absent(),
    String? genres,
    String? genreIds,
    Value<String?> originalLanguage = const Value.absent(),
    Value<int?> runtime = const Value.absent(),
    String? seasons,
    Value<int?> collectionId = const Value.absent(),
    Value<String?> collectionName = const Value.absent(),
    Value<String?> collectionPosterPath = const Value.absent(),
    Value<String?> director = const Value.absent(),
    String? cast,
    String? providers,
    String? providerIds,
    bool? enriched,
    Value<double?> rating = const Value.absent(),
    bool? loved,
    Value<String?> notes = const Value.absent(),
    Value<int?> watchYear = const Value.absent(),
    Value<int?> watchAge = const Value.absent(),
    int? rewatchCount,
    Value<String?> watchedSeasons = const Value.absent(),
    Value<String?> watchedEpisodes = const Value.absent(),
    Value<String?> releaseDate = const Value.absent(),
    Value<String?> nextEpisode = const Value.absent(),
    Value<String?> lastEpisode = const Value.absent(),
    Value<String?> showStatus = const Value.absent(),
    Value<int?> watchSoonRank = const Value.absent(),
    Value<int?> progressSeason = const Value.absent(),
    Value<int?> progressEpisode = const Value.absent(),
    Value<DateTime?> metadataRefreshedAt = const Value.absent(),
    String? source,
    DateTime? addedAt,
    DateTime? updatedAt,
  }) => EntryRow(
    id: id ?? this.id,
    tmdbId: tmdbId ?? this.tmdbId,
    mediaType: mediaType ?? this.mediaType,
    status: status ?? this.status,
    title: title ?? this.title,
    originalTitle: originalTitle.present
        ? originalTitle.value
        : this.originalTitle,
    posterPath: posterPath.present ? posterPath.value : this.posterPath,
    backdropPath: backdropPath.present ? backdropPath.value : this.backdropPath,
    releaseYear: releaseYear.present ? releaseYear.value : this.releaseYear,
    overview: overview.present ? overview.value : this.overview,
    genres: genres ?? this.genres,
    genreIds: genreIds ?? this.genreIds,
    originalLanguage: originalLanguage.present
        ? originalLanguage.value
        : this.originalLanguage,
    runtime: runtime.present ? runtime.value : this.runtime,
    seasons: seasons ?? this.seasons,
    collectionId: collectionId.present ? collectionId.value : this.collectionId,
    collectionName: collectionName.present
        ? collectionName.value
        : this.collectionName,
    collectionPosterPath: collectionPosterPath.present
        ? collectionPosterPath.value
        : this.collectionPosterPath,
    director: director.present ? director.value : this.director,
    cast: cast ?? this.cast,
    providers: providers ?? this.providers,
    providerIds: providerIds ?? this.providerIds,
    enriched: enriched ?? this.enriched,
    rating: rating.present ? rating.value : this.rating,
    loved: loved ?? this.loved,
    notes: notes.present ? notes.value : this.notes,
    watchYear: watchYear.present ? watchYear.value : this.watchYear,
    watchAge: watchAge.present ? watchAge.value : this.watchAge,
    rewatchCount: rewatchCount ?? this.rewatchCount,
    watchedSeasons: watchedSeasons.present
        ? watchedSeasons.value
        : this.watchedSeasons,
    watchedEpisodes: watchedEpisodes.present
        ? watchedEpisodes.value
        : this.watchedEpisodes,
    releaseDate: releaseDate.present ? releaseDate.value : this.releaseDate,
    nextEpisode: nextEpisode.present ? nextEpisode.value : this.nextEpisode,
    lastEpisode: lastEpisode.present ? lastEpisode.value : this.lastEpisode,
    showStatus: showStatus.present ? showStatus.value : this.showStatus,
    watchSoonRank: watchSoonRank.present
        ? watchSoonRank.value
        : this.watchSoonRank,
    progressSeason: progressSeason.present
        ? progressSeason.value
        : this.progressSeason,
    progressEpisode: progressEpisode.present
        ? progressEpisode.value
        : this.progressEpisode,
    metadataRefreshedAt: metadataRefreshedAt.present
        ? metadataRefreshedAt.value
        : this.metadataRefreshedAt,
    source: source ?? this.source,
    addedAt: addedAt ?? this.addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  EntryRow copyWithCompanion(EntriesCompanion data) {
    return EntryRow(
      id: data.id.present ? data.id.value : this.id,
      tmdbId: data.tmdbId.present ? data.tmdbId.value : this.tmdbId,
      mediaType: data.mediaType.present ? data.mediaType.value : this.mediaType,
      status: data.status.present ? data.status.value : this.status,
      title: data.title.present ? data.title.value : this.title,
      originalTitle: data.originalTitle.present
          ? data.originalTitle.value
          : this.originalTitle,
      posterPath: data.posterPath.present
          ? data.posterPath.value
          : this.posterPath,
      backdropPath: data.backdropPath.present
          ? data.backdropPath.value
          : this.backdropPath,
      releaseYear: data.releaseYear.present
          ? data.releaseYear.value
          : this.releaseYear,
      overview: data.overview.present ? data.overview.value : this.overview,
      genres: data.genres.present ? data.genres.value : this.genres,
      genreIds: data.genreIds.present ? data.genreIds.value : this.genreIds,
      originalLanguage: data.originalLanguage.present
          ? data.originalLanguage.value
          : this.originalLanguage,
      runtime: data.runtime.present ? data.runtime.value : this.runtime,
      seasons: data.seasons.present ? data.seasons.value : this.seasons,
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      collectionName: data.collectionName.present
          ? data.collectionName.value
          : this.collectionName,
      collectionPosterPath: data.collectionPosterPath.present
          ? data.collectionPosterPath.value
          : this.collectionPosterPath,
      director: data.director.present ? data.director.value : this.director,
      cast: data.cast.present ? data.cast.value : this.cast,
      providers: data.providers.present ? data.providers.value : this.providers,
      providerIds: data.providerIds.present
          ? data.providerIds.value
          : this.providerIds,
      enriched: data.enriched.present ? data.enriched.value : this.enriched,
      rating: data.rating.present ? data.rating.value : this.rating,
      loved: data.loved.present ? data.loved.value : this.loved,
      notes: data.notes.present ? data.notes.value : this.notes,
      watchYear: data.watchYear.present ? data.watchYear.value : this.watchYear,
      watchAge: data.watchAge.present ? data.watchAge.value : this.watchAge,
      rewatchCount: data.rewatchCount.present
          ? data.rewatchCount.value
          : this.rewatchCount,
      watchedSeasons: data.watchedSeasons.present
          ? data.watchedSeasons.value
          : this.watchedSeasons,
      watchedEpisodes: data.watchedEpisodes.present
          ? data.watchedEpisodes.value
          : this.watchedEpisodes,
      releaseDate: data.releaseDate.present
          ? data.releaseDate.value
          : this.releaseDate,
      nextEpisode: data.nextEpisode.present
          ? data.nextEpisode.value
          : this.nextEpisode,
      lastEpisode: data.lastEpisode.present
          ? data.lastEpisode.value
          : this.lastEpisode,
      showStatus: data.showStatus.present
          ? data.showStatus.value
          : this.showStatus,
      watchSoonRank: data.watchSoonRank.present
          ? data.watchSoonRank.value
          : this.watchSoonRank,
      progressSeason: data.progressSeason.present
          ? data.progressSeason.value
          : this.progressSeason,
      progressEpisode: data.progressEpisode.present
          ? data.progressEpisode.value
          : this.progressEpisode,
      metadataRefreshedAt: data.metadataRefreshedAt.present
          ? data.metadataRefreshedAt.value
          : this.metadataRefreshedAt,
      source: data.source.present ? data.source.value : this.source,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryRow(')
          ..write('id: $id, ')
          ..write('tmdbId: $tmdbId, ')
          ..write('mediaType: $mediaType, ')
          ..write('status: $status, ')
          ..write('title: $title, ')
          ..write('originalTitle: $originalTitle, ')
          ..write('posterPath: $posterPath, ')
          ..write('backdropPath: $backdropPath, ')
          ..write('releaseYear: $releaseYear, ')
          ..write('overview: $overview, ')
          ..write('genres: $genres, ')
          ..write('genreIds: $genreIds, ')
          ..write('originalLanguage: $originalLanguage, ')
          ..write('runtime: $runtime, ')
          ..write('seasons: $seasons, ')
          ..write('collectionId: $collectionId, ')
          ..write('collectionName: $collectionName, ')
          ..write('collectionPosterPath: $collectionPosterPath, ')
          ..write('director: $director, ')
          ..write('cast: $cast, ')
          ..write('providers: $providers, ')
          ..write('providerIds: $providerIds, ')
          ..write('enriched: $enriched, ')
          ..write('rating: $rating, ')
          ..write('loved: $loved, ')
          ..write('notes: $notes, ')
          ..write('watchYear: $watchYear, ')
          ..write('watchAge: $watchAge, ')
          ..write('rewatchCount: $rewatchCount, ')
          ..write('watchedSeasons: $watchedSeasons, ')
          ..write('watchedEpisodes: $watchedEpisodes, ')
          ..write('releaseDate: $releaseDate, ')
          ..write('nextEpisode: $nextEpisode, ')
          ..write('lastEpisode: $lastEpisode, ')
          ..write('showStatus: $showStatus, ')
          ..write('watchSoonRank: $watchSoonRank, ')
          ..write('progressSeason: $progressSeason, ')
          ..write('progressEpisode: $progressEpisode, ')
          ..write('metadataRefreshedAt: $metadataRefreshedAt, ')
          ..write('source: $source, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    tmdbId,
    mediaType,
    status,
    title,
    originalTitle,
    posterPath,
    backdropPath,
    releaseYear,
    overview,
    genres,
    genreIds,
    originalLanguage,
    runtime,
    seasons,
    collectionId,
    collectionName,
    collectionPosterPath,
    director,
    cast,
    providers,
    providerIds,
    enriched,
    rating,
    loved,
    notes,
    watchYear,
    watchAge,
    rewatchCount,
    watchedSeasons,
    watchedEpisodes,
    releaseDate,
    nextEpisode,
    lastEpisode,
    showStatus,
    watchSoonRank,
    progressSeason,
    progressEpisode,
    metadataRefreshedAt,
    source,
    addedAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryRow &&
          other.id == this.id &&
          other.tmdbId == this.tmdbId &&
          other.mediaType == this.mediaType &&
          other.status == this.status &&
          other.title == this.title &&
          other.originalTitle == this.originalTitle &&
          other.posterPath == this.posterPath &&
          other.backdropPath == this.backdropPath &&
          other.releaseYear == this.releaseYear &&
          other.overview == this.overview &&
          other.genres == this.genres &&
          other.genreIds == this.genreIds &&
          other.originalLanguage == this.originalLanguage &&
          other.runtime == this.runtime &&
          other.seasons == this.seasons &&
          other.collectionId == this.collectionId &&
          other.collectionName == this.collectionName &&
          other.collectionPosterPath == this.collectionPosterPath &&
          other.director == this.director &&
          other.cast == this.cast &&
          other.providers == this.providers &&
          other.providerIds == this.providerIds &&
          other.enriched == this.enriched &&
          other.rating == this.rating &&
          other.loved == this.loved &&
          other.notes == this.notes &&
          other.watchYear == this.watchYear &&
          other.watchAge == this.watchAge &&
          other.rewatchCount == this.rewatchCount &&
          other.watchedSeasons == this.watchedSeasons &&
          other.watchedEpisodes == this.watchedEpisodes &&
          other.releaseDate == this.releaseDate &&
          other.nextEpisode == this.nextEpisode &&
          other.lastEpisode == this.lastEpisode &&
          other.showStatus == this.showStatus &&
          other.watchSoonRank == this.watchSoonRank &&
          other.progressSeason == this.progressSeason &&
          other.progressEpisode == this.progressEpisode &&
          other.metadataRefreshedAt == this.metadataRefreshedAt &&
          other.source == this.source &&
          other.addedAt == this.addedAt &&
          other.updatedAt == this.updatedAt);
}

class EntriesCompanion extends UpdateCompanion<EntryRow> {
  final Value<int> id;
  final Value<int> tmdbId;
  final Value<String> mediaType;
  final Value<String> status;
  final Value<String> title;
  final Value<String?> originalTitle;
  final Value<String?> posterPath;
  final Value<String?> backdropPath;
  final Value<int?> releaseYear;
  final Value<String?> overview;
  final Value<String> genres;
  final Value<String> genreIds;
  final Value<String?> originalLanguage;
  final Value<int?> runtime;
  final Value<String> seasons;
  final Value<int?> collectionId;
  final Value<String?> collectionName;
  final Value<String?> collectionPosterPath;
  final Value<String?> director;
  final Value<String> cast;
  final Value<String> providers;
  final Value<String> providerIds;
  final Value<bool> enriched;
  final Value<double?> rating;
  final Value<bool> loved;
  final Value<String?> notes;
  final Value<int?> watchYear;
  final Value<int?> watchAge;
  final Value<int> rewatchCount;
  final Value<String?> watchedSeasons;
  final Value<String?> watchedEpisodes;
  final Value<String?> releaseDate;
  final Value<String?> nextEpisode;
  final Value<String?> lastEpisode;
  final Value<String?> showStatus;
  final Value<int?> watchSoonRank;
  final Value<int?> progressSeason;
  final Value<int?> progressEpisode;
  final Value<DateTime?> metadataRefreshedAt;
  final Value<String> source;
  final Value<DateTime> addedAt;
  final Value<DateTime> updatedAt;
  const EntriesCompanion({
    this.id = const Value.absent(),
    this.tmdbId = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.status = const Value.absent(),
    this.title = const Value.absent(),
    this.originalTitle = const Value.absent(),
    this.posterPath = const Value.absent(),
    this.backdropPath = const Value.absent(),
    this.releaseYear = const Value.absent(),
    this.overview = const Value.absent(),
    this.genres = const Value.absent(),
    this.genreIds = const Value.absent(),
    this.originalLanguage = const Value.absent(),
    this.runtime = const Value.absent(),
    this.seasons = const Value.absent(),
    this.collectionId = const Value.absent(),
    this.collectionName = const Value.absent(),
    this.collectionPosterPath = const Value.absent(),
    this.director = const Value.absent(),
    this.cast = const Value.absent(),
    this.providers = const Value.absent(),
    this.providerIds = const Value.absent(),
    this.enriched = const Value.absent(),
    this.rating = const Value.absent(),
    this.loved = const Value.absent(),
    this.notes = const Value.absent(),
    this.watchYear = const Value.absent(),
    this.watchAge = const Value.absent(),
    this.rewatchCount = const Value.absent(),
    this.watchedSeasons = const Value.absent(),
    this.watchedEpisodes = const Value.absent(),
    this.releaseDate = const Value.absent(),
    this.nextEpisode = const Value.absent(),
    this.lastEpisode = const Value.absent(),
    this.showStatus = const Value.absent(),
    this.watchSoonRank = const Value.absent(),
    this.progressSeason = const Value.absent(),
    this.progressEpisode = const Value.absent(),
    this.metadataRefreshedAt = const Value.absent(),
    this.source = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  EntriesCompanion.insert({
    this.id = const Value.absent(),
    required int tmdbId,
    required String mediaType,
    required String status,
    required String title,
    this.originalTitle = const Value.absent(),
    this.posterPath = const Value.absent(),
    this.backdropPath = const Value.absent(),
    this.releaseYear = const Value.absent(),
    this.overview = const Value.absent(),
    this.genres = const Value.absent(),
    this.genreIds = const Value.absent(),
    this.originalLanguage = const Value.absent(),
    this.runtime = const Value.absent(),
    this.seasons = const Value.absent(),
    this.collectionId = const Value.absent(),
    this.collectionName = const Value.absent(),
    this.collectionPosterPath = const Value.absent(),
    this.director = const Value.absent(),
    this.cast = const Value.absent(),
    this.providers = const Value.absent(),
    this.providerIds = const Value.absent(),
    this.enriched = const Value.absent(),
    this.rating = const Value.absent(),
    this.loved = const Value.absent(),
    this.notes = const Value.absent(),
    this.watchYear = const Value.absent(),
    this.watchAge = const Value.absent(),
    this.rewatchCount = const Value.absent(),
    this.watchedSeasons = const Value.absent(),
    this.watchedEpisodes = const Value.absent(),
    this.releaseDate = const Value.absent(),
    this.nextEpisode = const Value.absent(),
    this.lastEpisode = const Value.absent(),
    this.showStatus = const Value.absent(),
    this.watchSoonRank = const Value.absent(),
    this.progressSeason = const Value.absent(),
    this.progressEpisode = const Value.absent(),
    this.metadataRefreshedAt = const Value.absent(),
    this.source = const Value.absent(),
    required DateTime addedAt,
    required DateTime updatedAt,
  }) : tmdbId = Value(tmdbId),
       mediaType = Value(mediaType),
       status = Value(status),
       title = Value(title),
       addedAt = Value(addedAt),
       updatedAt = Value(updatedAt);
  static Insertable<EntryRow> custom({
    Expression<int>? id,
    Expression<int>? tmdbId,
    Expression<String>? mediaType,
    Expression<String>? status,
    Expression<String>? title,
    Expression<String>? originalTitle,
    Expression<String>? posterPath,
    Expression<String>? backdropPath,
    Expression<int>? releaseYear,
    Expression<String>? overview,
    Expression<String>? genres,
    Expression<String>? genreIds,
    Expression<String>? originalLanguage,
    Expression<int>? runtime,
    Expression<String>? seasons,
    Expression<int>? collectionId,
    Expression<String>? collectionName,
    Expression<String>? collectionPosterPath,
    Expression<String>? director,
    Expression<String>? cast,
    Expression<String>? providers,
    Expression<String>? providerIds,
    Expression<bool>? enriched,
    Expression<double>? rating,
    Expression<bool>? loved,
    Expression<String>? notes,
    Expression<int>? watchYear,
    Expression<int>? watchAge,
    Expression<int>? rewatchCount,
    Expression<String>? watchedSeasons,
    Expression<String>? watchedEpisodes,
    Expression<String>? releaseDate,
    Expression<String>? nextEpisode,
    Expression<String>? lastEpisode,
    Expression<String>? showStatus,
    Expression<int>? watchSoonRank,
    Expression<int>? progressSeason,
    Expression<int>? progressEpisode,
    Expression<DateTime>? metadataRefreshedAt,
    Expression<String>? source,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (tmdbId != null) 'tmdb_id': tmdbId,
      if (mediaType != null) 'media_type': mediaType,
      if (status != null) 'status': status,
      if (title != null) 'title': title,
      if (originalTitle != null) 'original_title': originalTitle,
      if (posterPath != null) 'poster_path': posterPath,
      if (backdropPath != null) 'backdrop_path': backdropPath,
      if (releaseYear != null) 'release_year': releaseYear,
      if (overview != null) 'overview': overview,
      if (genres != null) 'genres': genres,
      if (genreIds != null) 'genre_ids': genreIds,
      if (originalLanguage != null) 'original_language': originalLanguage,
      if (runtime != null) 'runtime': runtime,
      if (seasons != null) 'seasons': seasons,
      if (collectionId != null) 'collection_id': collectionId,
      if (collectionName != null) 'collection_name': collectionName,
      if (collectionPosterPath != null)
        'collection_poster_path': collectionPosterPath,
      if (director != null) 'director': director,
      if (cast != null) 'cast': cast,
      if (providers != null) 'providers': providers,
      if (providerIds != null) 'provider_ids': providerIds,
      if (enriched != null) 'enriched': enriched,
      if (rating != null) 'rating': rating,
      if (loved != null) 'loved': loved,
      if (notes != null) 'notes': notes,
      if (watchYear != null) 'watch_year': watchYear,
      if (watchAge != null) 'watch_age': watchAge,
      if (rewatchCount != null) 'rewatch_count': rewatchCount,
      if (watchedSeasons != null) 'watched_seasons': watchedSeasons,
      if (watchedEpisodes != null) 'watched_episodes': watchedEpisodes,
      if (releaseDate != null) 'release_date': releaseDate,
      if (nextEpisode != null) 'next_episode': nextEpisode,
      if (lastEpisode != null) 'last_episode': lastEpisode,
      if (showStatus != null) 'show_status': showStatus,
      if (watchSoonRank != null) 'watch_soon_rank': watchSoonRank,
      if (progressSeason != null) 'progress_season': progressSeason,
      if (progressEpisode != null) 'progress_episode': progressEpisode,
      if (metadataRefreshedAt != null)
        'metadata_refreshed_at': metadataRefreshedAt,
      if (source != null) 'source': source,
      if (addedAt != null) 'added_at': addedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  EntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? tmdbId,
    Value<String>? mediaType,
    Value<String>? status,
    Value<String>? title,
    Value<String?>? originalTitle,
    Value<String?>? posterPath,
    Value<String?>? backdropPath,
    Value<int?>? releaseYear,
    Value<String?>? overview,
    Value<String>? genres,
    Value<String>? genreIds,
    Value<String?>? originalLanguage,
    Value<int?>? runtime,
    Value<String>? seasons,
    Value<int?>? collectionId,
    Value<String?>? collectionName,
    Value<String?>? collectionPosterPath,
    Value<String?>? director,
    Value<String>? cast,
    Value<String>? providers,
    Value<String>? providerIds,
    Value<bool>? enriched,
    Value<double?>? rating,
    Value<bool>? loved,
    Value<String?>? notes,
    Value<int?>? watchYear,
    Value<int?>? watchAge,
    Value<int>? rewatchCount,
    Value<String?>? watchedSeasons,
    Value<String?>? watchedEpisodes,
    Value<String?>? releaseDate,
    Value<String?>? nextEpisode,
    Value<String?>? lastEpisode,
    Value<String?>? showStatus,
    Value<int?>? watchSoonRank,
    Value<int?>? progressSeason,
    Value<int?>? progressEpisode,
    Value<DateTime?>? metadataRefreshedAt,
    Value<String>? source,
    Value<DateTime>? addedAt,
    Value<DateTime>? updatedAt,
  }) {
    return EntriesCompanion(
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
      providerIds: providerIds ?? this.providerIds,
      enriched: enriched ?? this.enriched,
      rating: rating ?? this.rating,
      loved: loved ?? this.loved,
      notes: notes ?? this.notes,
      watchYear: watchYear ?? this.watchYear,
      watchAge: watchAge ?? this.watchAge,
      rewatchCount: rewatchCount ?? this.rewatchCount,
      watchedSeasons: watchedSeasons ?? this.watchedSeasons,
      watchedEpisodes: watchedEpisodes ?? this.watchedEpisodes,
      releaseDate: releaseDate ?? this.releaseDate,
      nextEpisode: nextEpisode ?? this.nextEpisode,
      lastEpisode: lastEpisode ?? this.lastEpisode,
      showStatus: showStatus ?? this.showStatus,
      watchSoonRank: watchSoonRank ?? this.watchSoonRank,
      progressSeason: progressSeason ?? this.progressSeason,
      progressEpisode: progressEpisode ?? this.progressEpisode,
      metadataRefreshedAt: metadataRefreshedAt ?? this.metadataRefreshedAt,
      source: source ?? this.source,
      addedAt: addedAt ?? this.addedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (tmdbId.present) {
      map['tmdb_id'] = Variable<int>(tmdbId.value);
    }
    if (mediaType.present) {
      map['media_type'] = Variable<String>(mediaType.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (originalTitle.present) {
      map['original_title'] = Variable<String>(originalTitle.value);
    }
    if (posterPath.present) {
      map['poster_path'] = Variable<String>(posterPath.value);
    }
    if (backdropPath.present) {
      map['backdrop_path'] = Variable<String>(backdropPath.value);
    }
    if (releaseYear.present) {
      map['release_year'] = Variable<int>(releaseYear.value);
    }
    if (overview.present) {
      map['overview'] = Variable<String>(overview.value);
    }
    if (genres.present) {
      map['genres'] = Variable<String>(genres.value);
    }
    if (genreIds.present) {
      map['genre_ids'] = Variable<String>(genreIds.value);
    }
    if (originalLanguage.present) {
      map['original_language'] = Variable<String>(originalLanguage.value);
    }
    if (runtime.present) {
      map['runtime'] = Variable<int>(runtime.value);
    }
    if (seasons.present) {
      map['seasons'] = Variable<String>(seasons.value);
    }
    if (collectionId.present) {
      map['collection_id'] = Variable<int>(collectionId.value);
    }
    if (collectionName.present) {
      map['collection_name'] = Variable<String>(collectionName.value);
    }
    if (collectionPosterPath.present) {
      map['collection_poster_path'] = Variable<String>(
        collectionPosterPath.value,
      );
    }
    if (director.present) {
      map['director'] = Variable<String>(director.value);
    }
    if (cast.present) {
      map['cast'] = Variable<String>(cast.value);
    }
    if (providers.present) {
      map['providers'] = Variable<String>(providers.value);
    }
    if (providerIds.present) {
      map['provider_ids'] = Variable<String>(providerIds.value);
    }
    if (enriched.present) {
      map['enriched'] = Variable<bool>(enriched.value);
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (loved.present) {
      map['loved'] = Variable<bool>(loved.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (watchYear.present) {
      map['watch_year'] = Variable<int>(watchYear.value);
    }
    if (watchAge.present) {
      map['watch_age'] = Variable<int>(watchAge.value);
    }
    if (rewatchCount.present) {
      map['rewatch_count'] = Variable<int>(rewatchCount.value);
    }
    if (watchedSeasons.present) {
      map['watched_seasons'] = Variable<String>(watchedSeasons.value);
    }
    if (watchedEpisodes.present) {
      map['watched_episodes'] = Variable<String>(watchedEpisodes.value);
    }
    if (releaseDate.present) {
      map['release_date'] = Variable<String>(releaseDate.value);
    }
    if (nextEpisode.present) {
      map['next_episode'] = Variable<String>(nextEpisode.value);
    }
    if (lastEpisode.present) {
      map['last_episode'] = Variable<String>(lastEpisode.value);
    }
    if (showStatus.present) {
      map['show_status'] = Variable<String>(showStatus.value);
    }
    if (watchSoonRank.present) {
      map['watch_soon_rank'] = Variable<int>(watchSoonRank.value);
    }
    if (progressSeason.present) {
      map['progress_season'] = Variable<int>(progressSeason.value);
    }
    if (progressEpisode.present) {
      map['progress_episode'] = Variable<int>(progressEpisode.value);
    }
    if (metadataRefreshedAt.present) {
      map['metadata_refreshed_at'] = Variable<DateTime>(
        metadataRefreshedAt.value,
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntriesCompanion(')
          ..write('id: $id, ')
          ..write('tmdbId: $tmdbId, ')
          ..write('mediaType: $mediaType, ')
          ..write('status: $status, ')
          ..write('title: $title, ')
          ..write('originalTitle: $originalTitle, ')
          ..write('posterPath: $posterPath, ')
          ..write('backdropPath: $backdropPath, ')
          ..write('releaseYear: $releaseYear, ')
          ..write('overview: $overview, ')
          ..write('genres: $genres, ')
          ..write('genreIds: $genreIds, ')
          ..write('originalLanguage: $originalLanguage, ')
          ..write('runtime: $runtime, ')
          ..write('seasons: $seasons, ')
          ..write('collectionId: $collectionId, ')
          ..write('collectionName: $collectionName, ')
          ..write('collectionPosterPath: $collectionPosterPath, ')
          ..write('director: $director, ')
          ..write('cast: $cast, ')
          ..write('providers: $providers, ')
          ..write('providerIds: $providerIds, ')
          ..write('enriched: $enriched, ')
          ..write('rating: $rating, ')
          ..write('loved: $loved, ')
          ..write('notes: $notes, ')
          ..write('watchYear: $watchYear, ')
          ..write('watchAge: $watchAge, ')
          ..write('rewatchCount: $rewatchCount, ')
          ..write('watchedSeasons: $watchedSeasons, ')
          ..write('watchedEpisodes: $watchedEpisodes, ')
          ..write('releaseDate: $releaseDate, ')
          ..write('nextEpisode: $nextEpisode, ')
          ..write('lastEpisode: $lastEpisode, ')
          ..write('showStatus: $showStatus, ')
          ..write('watchSoonRank: $watchSoonRank, ')
          ..write('progressSeason: $progressSeason, ')
          ..write('progressEpisode: $progressEpisode, ')
          ..write('metadataRefreshedAt: $metadataRefreshedAt, ')
          ..write('source: $source, ')
          ..write('addedAt: $addedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedFiltersTable extends SavedFilters
    with TableInfo<$SavedFiltersTable, SavedFilterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedFiltersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filterJsonMeta = const VerificationMeta(
    'filterJson',
  );
  @override
  late final GeneratedColumn<String> filterJson = GeneratedColumn<String>(
    'filter_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, filterJson, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_filters';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedFilterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('filter_json')) {
      context.handle(
        _filterJsonMeta,
        filterJson.isAcceptableOrUnknown(data['filter_json']!, _filterJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_filterJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedFilterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedFilterRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      filterJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}filter_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SavedFiltersTable createAlias(String alias) {
    return $SavedFiltersTable(attachedDatabase, alias);
  }
}

class SavedFilterRow extends DataClass implements Insertable<SavedFilterRow> {
  final int id;
  final String name;
  final String filterJson;
  final DateTime createdAt;
  const SavedFilterRow({
    required this.id,
    required this.name,
    required this.filterJson,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['filter_json'] = Variable<String>(filterJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SavedFiltersCompanion toCompanion(bool nullToAbsent) {
    return SavedFiltersCompanion(
      id: Value(id),
      name: Value(name),
      filterJson: Value(filterJson),
      createdAt: Value(createdAt),
    );
  }

  factory SavedFilterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedFilterRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      filterJson: serializer.fromJson<String>(json['filterJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'filterJson': serializer.toJson<String>(filterJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SavedFilterRow copyWith({
    int? id,
    String? name,
    String? filterJson,
    DateTime? createdAt,
  }) => SavedFilterRow(
    id: id ?? this.id,
    name: name ?? this.name,
    filterJson: filterJson ?? this.filterJson,
    createdAt: createdAt ?? this.createdAt,
  );
  SavedFilterRow copyWithCompanion(SavedFiltersCompanion data) {
    return SavedFilterRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      filterJson: data.filterJson.present
          ? data.filterJson.value
          : this.filterJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedFilterRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('filterJson: $filterJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, filterJson, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedFilterRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.filterJson == this.filterJson &&
          other.createdAt == this.createdAt);
}

class SavedFiltersCompanion extends UpdateCompanion<SavedFilterRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> filterJson;
  final Value<DateTime> createdAt;
  const SavedFiltersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.filterJson = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SavedFiltersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String filterJson,
    required DateTime createdAt,
  }) : name = Value(name),
       filterJson = Value(filterJson),
       createdAt = Value(createdAt);
  static Insertable<SavedFilterRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? filterJson,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (filterJson != null) 'filter_json': filterJson,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SavedFiltersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? filterJson,
    Value<DateTime>? createdAt,
  }) {
    return SavedFiltersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      filterJson: filterJson ?? this.filterJson,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (filterJson.present) {
      map['filter_json'] = Variable<String>(filterJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedFiltersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('filterJson: $filterJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CustomListsTable extends CustomLists
    with TableInfo<$CustomListsTable, CustomListRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomListsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_lists';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomListRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomListRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomListRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CustomListsTable createAlias(String alias) {
    return $CustomListsTable(attachedDatabase, alias);
  }
}

class CustomListRow extends DataClass implements Insertable<CustomListRow> {
  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CustomListRow({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CustomListsCompanion toCompanion(bool nullToAbsent) {
    return CustomListsCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CustomListRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomListRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CustomListRow copyWith({
    int? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CustomListRow(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CustomListRow copyWithCompanion(CustomListsCompanion data) {
    return CustomListRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomListRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomListRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CustomListsCompanion extends UpdateCompanion<CustomListRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const CustomListsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  CustomListsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CustomListRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  CustomListsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return CustomListsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomListsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $CustomListItemsTable extends CustomListItems
    with TableInfo<$CustomListItemsTable, CustomListItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomListItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  @override
  late final GeneratedColumn<int> listId = GeneratedColumn<int>(
    'list_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES custom_lists (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _tmdbIdMeta = const VerificationMeta('tmdbId');
  @override
  late final GeneratedColumn<int> tmdbId = GeneratedColumn<int>(
    'tmdb_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mediaTypeMeta = const VerificationMeta(
    'mediaType',
  );
  @override
  late final GeneratedColumn<String> mediaType = GeneratedColumn<String>(
    'media_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _posterPathMeta = const VerificationMeta(
    'posterPath',
  );
  @override
  late final GeneratedColumn<String> posterPath = GeneratedColumn<String>(
    'poster_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _releaseYearMeta = const VerificationMeta(
    'releaseYear',
  );
  @override
  late final GeneratedColumn<int> releaseYear = GeneratedColumn<int>(
    'release_year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    listId,
    tmdbId,
    mediaType,
    title,
    posterPath,
    releaseYear,
    position,
    addedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_list_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomListItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('list_id')) {
      context.handle(
        _listIdMeta,
        listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta),
      );
    } else if (isInserting) {
      context.missing(_listIdMeta);
    }
    if (data.containsKey('tmdb_id')) {
      context.handle(
        _tmdbIdMeta,
        tmdbId.isAcceptableOrUnknown(data['tmdb_id']!, _tmdbIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tmdbIdMeta);
    }
    if (data.containsKey('media_type')) {
      context.handle(
        _mediaTypeMeta,
        mediaType.isAcceptableOrUnknown(data['media_type']!, _mediaTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaTypeMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('poster_path')) {
      context.handle(
        _posterPathMeta,
        posterPath.isAcceptableOrUnknown(data['poster_path']!, _posterPathMeta),
      );
    }
    if (data.containsKey('release_year')) {
      context.handle(
        _releaseYearMeta,
        releaseYear.isAcceptableOrUnknown(
          data['release_year']!,
          _releaseYearMeta,
        ),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {listId, tmdbId, mediaType},
  ];
  @override
  CustomListItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomListItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      listId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}list_id'],
      )!,
      tmdbId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tmdb_id'],
      )!,
      mediaType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_type'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      posterPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}poster_path'],
      ),
      releaseYear: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}release_year'],
      ),
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  $CustomListItemsTable createAlias(String alias) {
    return $CustomListItemsTable(attachedDatabase, alias);
  }
}

class CustomListItemRow extends DataClass
    implements Insertable<CustomListItemRow> {
  final int id;
  final int listId;
  final int tmdbId;
  final String mediaType;
  final String title;
  final String? posterPath;
  final int? releaseYear;
  final int position;
  final DateTime addedAt;
  const CustomListItemRow({
    required this.id,
    required this.listId,
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    this.posterPath,
    this.releaseYear,
    required this.position,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['list_id'] = Variable<int>(listId);
    map['tmdb_id'] = Variable<int>(tmdbId);
    map['media_type'] = Variable<String>(mediaType);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || posterPath != null) {
      map['poster_path'] = Variable<String>(posterPath);
    }
    if (!nullToAbsent || releaseYear != null) {
      map['release_year'] = Variable<int>(releaseYear);
    }
    map['position'] = Variable<int>(position);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  CustomListItemsCompanion toCompanion(bool nullToAbsent) {
    return CustomListItemsCompanion(
      id: Value(id),
      listId: Value(listId),
      tmdbId: Value(tmdbId),
      mediaType: Value(mediaType),
      title: Value(title),
      posterPath: posterPath == null && nullToAbsent
          ? const Value.absent()
          : Value(posterPath),
      releaseYear: releaseYear == null && nullToAbsent
          ? const Value.absent()
          : Value(releaseYear),
      position: Value(position),
      addedAt: Value(addedAt),
    );
  }

  factory CustomListItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomListItemRow(
      id: serializer.fromJson<int>(json['id']),
      listId: serializer.fromJson<int>(json['listId']),
      tmdbId: serializer.fromJson<int>(json['tmdbId']),
      mediaType: serializer.fromJson<String>(json['mediaType']),
      title: serializer.fromJson<String>(json['title']),
      posterPath: serializer.fromJson<String?>(json['posterPath']),
      releaseYear: serializer.fromJson<int?>(json['releaseYear']),
      position: serializer.fromJson<int>(json['position']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'listId': serializer.toJson<int>(listId),
      'tmdbId': serializer.toJson<int>(tmdbId),
      'mediaType': serializer.toJson<String>(mediaType),
      'title': serializer.toJson<String>(title),
      'posterPath': serializer.toJson<String?>(posterPath),
      'releaseYear': serializer.toJson<int?>(releaseYear),
      'position': serializer.toJson<int>(position),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  CustomListItemRow copyWith({
    int? id,
    int? listId,
    int? tmdbId,
    String? mediaType,
    String? title,
    Value<String?> posterPath = const Value.absent(),
    Value<int?> releaseYear = const Value.absent(),
    int? position,
    DateTime? addedAt,
  }) => CustomListItemRow(
    id: id ?? this.id,
    listId: listId ?? this.listId,
    tmdbId: tmdbId ?? this.tmdbId,
    mediaType: mediaType ?? this.mediaType,
    title: title ?? this.title,
    posterPath: posterPath.present ? posterPath.value : this.posterPath,
    releaseYear: releaseYear.present ? releaseYear.value : this.releaseYear,
    position: position ?? this.position,
    addedAt: addedAt ?? this.addedAt,
  );
  CustomListItemRow copyWithCompanion(CustomListItemsCompanion data) {
    return CustomListItemRow(
      id: data.id.present ? data.id.value : this.id,
      listId: data.listId.present ? data.listId.value : this.listId,
      tmdbId: data.tmdbId.present ? data.tmdbId.value : this.tmdbId,
      mediaType: data.mediaType.present ? data.mediaType.value : this.mediaType,
      title: data.title.present ? data.title.value : this.title,
      posterPath: data.posterPath.present
          ? data.posterPath.value
          : this.posterPath,
      releaseYear: data.releaseYear.present
          ? data.releaseYear.value
          : this.releaseYear,
      position: data.position.present ? data.position.value : this.position,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomListItemRow(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('tmdbId: $tmdbId, ')
          ..write('mediaType: $mediaType, ')
          ..write('title: $title, ')
          ..write('posterPath: $posterPath, ')
          ..write('releaseYear: $releaseYear, ')
          ..write('position: $position, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    listId,
    tmdbId,
    mediaType,
    title,
    posterPath,
    releaseYear,
    position,
    addedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomListItemRow &&
          other.id == this.id &&
          other.listId == this.listId &&
          other.tmdbId == this.tmdbId &&
          other.mediaType == this.mediaType &&
          other.title == this.title &&
          other.posterPath == this.posterPath &&
          other.releaseYear == this.releaseYear &&
          other.position == this.position &&
          other.addedAt == this.addedAt);
}

class CustomListItemsCompanion extends UpdateCompanion<CustomListItemRow> {
  final Value<int> id;
  final Value<int> listId;
  final Value<int> tmdbId;
  final Value<String> mediaType;
  final Value<String> title;
  final Value<String?> posterPath;
  final Value<int?> releaseYear;
  final Value<int> position;
  final Value<DateTime> addedAt;
  const CustomListItemsCompanion({
    this.id = const Value.absent(),
    this.listId = const Value.absent(),
    this.tmdbId = const Value.absent(),
    this.mediaType = const Value.absent(),
    this.title = const Value.absent(),
    this.posterPath = const Value.absent(),
    this.releaseYear = const Value.absent(),
    this.position = const Value.absent(),
    this.addedAt = const Value.absent(),
  });
  CustomListItemsCompanion.insert({
    this.id = const Value.absent(),
    required int listId,
    required int tmdbId,
    required String mediaType,
    required String title,
    this.posterPath = const Value.absent(),
    this.releaseYear = const Value.absent(),
    required int position,
    required DateTime addedAt,
  }) : listId = Value(listId),
       tmdbId = Value(tmdbId),
       mediaType = Value(mediaType),
       title = Value(title),
       position = Value(position),
       addedAt = Value(addedAt);
  static Insertable<CustomListItemRow> custom({
    Expression<int>? id,
    Expression<int>? listId,
    Expression<int>? tmdbId,
    Expression<String>? mediaType,
    Expression<String>? title,
    Expression<String>? posterPath,
    Expression<int>? releaseYear,
    Expression<int>? position,
    Expression<DateTime>? addedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (listId != null) 'list_id': listId,
      if (tmdbId != null) 'tmdb_id': tmdbId,
      if (mediaType != null) 'media_type': mediaType,
      if (title != null) 'title': title,
      if (posterPath != null) 'poster_path': posterPath,
      if (releaseYear != null) 'release_year': releaseYear,
      if (position != null) 'position': position,
      if (addedAt != null) 'added_at': addedAt,
    });
  }

  CustomListItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? listId,
    Value<int>? tmdbId,
    Value<String>? mediaType,
    Value<String>? title,
    Value<String?>? posterPath,
    Value<int?>? releaseYear,
    Value<int>? position,
    Value<DateTime>? addedAt,
  }) {
    return CustomListItemsCompanion(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      tmdbId: tmdbId ?? this.tmdbId,
      mediaType: mediaType ?? this.mediaType,
      title: title ?? this.title,
      posterPath: posterPath ?? this.posterPath,
      releaseYear: releaseYear ?? this.releaseYear,
      position: position ?? this.position,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (listId.present) {
      map['list_id'] = Variable<int>(listId.value);
    }
    if (tmdbId.present) {
      map['tmdb_id'] = Variable<int>(tmdbId.value);
    }
    if (mediaType.present) {
      map['media_type'] = Variable<String>(mediaType.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (posterPath.present) {
      map['poster_path'] = Variable<String>(posterPath.value);
    }
    if (releaseYear.present) {
      map['release_year'] = Variable<int>(releaseYear.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomListItemsCompanion(')
          ..write('id: $id, ')
          ..write('listId: $listId, ')
          ..write('tmdbId: $tmdbId, ')
          ..write('mediaType: $mediaType, ')
          ..write('title: $title, ')
          ..write('posterPath: $posterPath, ')
          ..write('releaseYear: $releaseYear, ')
          ..write('position: $position, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $EntriesTable entries = $EntriesTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $SavedFiltersTable savedFilters = $SavedFiltersTable(this);
  late final $CustomListsTable customLists = $CustomListsTable(this);
  late final $CustomListItemsTable customListItems = $CustomListItemsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    entries,
    settings,
    savedFilters,
    customLists,
    customListItems,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'custom_lists',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('custom_list_items', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$EntriesTableCreateCompanionBuilder =
    EntriesCompanion Function({
      Value<int> id,
      required int tmdbId,
      required String mediaType,
      required String status,
      required String title,
      Value<String?> originalTitle,
      Value<String?> posterPath,
      Value<String?> backdropPath,
      Value<int?> releaseYear,
      Value<String?> overview,
      Value<String> genres,
      Value<String> genreIds,
      Value<String?> originalLanguage,
      Value<int?> runtime,
      Value<String> seasons,
      Value<int?> collectionId,
      Value<String?> collectionName,
      Value<String?> collectionPosterPath,
      Value<String?> director,
      Value<String> cast,
      Value<String> providers,
      Value<String> providerIds,
      Value<bool> enriched,
      Value<double?> rating,
      Value<bool> loved,
      Value<String?> notes,
      Value<int?> watchYear,
      Value<int?> watchAge,
      Value<int> rewatchCount,
      Value<String?> watchedSeasons,
      Value<String?> watchedEpisodes,
      Value<String?> releaseDate,
      Value<String?> nextEpisode,
      Value<String?> lastEpisode,
      Value<String?> showStatus,
      Value<int?> watchSoonRank,
      Value<int?> progressSeason,
      Value<int?> progressEpisode,
      Value<DateTime?> metadataRefreshedAt,
      Value<String> source,
      required DateTime addedAt,
      required DateTime updatedAt,
    });
typedef $$EntriesTableUpdateCompanionBuilder =
    EntriesCompanion Function({
      Value<int> id,
      Value<int> tmdbId,
      Value<String> mediaType,
      Value<String> status,
      Value<String> title,
      Value<String?> originalTitle,
      Value<String?> posterPath,
      Value<String?> backdropPath,
      Value<int?> releaseYear,
      Value<String?> overview,
      Value<String> genres,
      Value<String> genreIds,
      Value<String?> originalLanguage,
      Value<int?> runtime,
      Value<String> seasons,
      Value<int?> collectionId,
      Value<String?> collectionName,
      Value<String?> collectionPosterPath,
      Value<String?> director,
      Value<String> cast,
      Value<String> providers,
      Value<String> providerIds,
      Value<bool> enriched,
      Value<double?> rating,
      Value<bool> loved,
      Value<String?> notes,
      Value<int?> watchYear,
      Value<int?> watchAge,
      Value<int> rewatchCount,
      Value<String?> watchedSeasons,
      Value<String?> watchedEpisodes,
      Value<String?> releaseDate,
      Value<String?> nextEpisode,
      Value<String?> lastEpisode,
      Value<String?> showStatus,
      Value<int?> watchSoonRank,
      Value<int?> progressSeason,
      Value<int?> progressEpisode,
      Value<DateTime?> metadataRefreshedAt,
      Value<String> source,
      Value<DateTime> addedAt,
      Value<DateTime> updatedAt,
    });

class $$EntriesTableFilterComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tmdbId => $composableBuilder(
    column: $table.tmdbId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalTitle => $composableBuilder(
    column: $table.originalTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get posterPath => $composableBuilder(
    column: $table.posterPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backdropPath => $composableBuilder(
    column: $table.backdropPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get releaseYear => $composableBuilder(
    column: $table.releaseYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get overview => $composableBuilder(
    column: $table.overview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genres => $composableBuilder(
    column: $table.genres,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genreIds => $composableBuilder(
    column: $table.genreIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originalLanguage => $composableBuilder(
    column: $table.originalLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get runtime => $composableBuilder(
    column: $table.runtime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get seasons => $composableBuilder(
    column: $table.seasons,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collectionName => $composableBuilder(
    column: $table.collectionName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collectionPosterPath => $composableBuilder(
    column: $table.collectionPosterPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get director => $composableBuilder(
    column: $table.director,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cast => $composableBuilder(
    column: $table.cast,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providers => $composableBuilder(
    column: $table.providers,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerIds => $composableBuilder(
    column: $table.providerIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enriched => $composableBuilder(
    column: $table.enriched,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get loved => $composableBuilder(
    column: $table.loved,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get watchYear => $composableBuilder(
    column: $table.watchYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get watchAge => $composableBuilder(
    column: $table.watchAge,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rewatchCount => $composableBuilder(
    column: $table.rewatchCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get watchedSeasons => $composableBuilder(
    column: $table.watchedSeasons,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get watchedEpisodes => $composableBuilder(
    column: $table.watchedEpisodes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nextEpisode => $composableBuilder(
    column: $table.nextEpisode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastEpisode => $composableBuilder(
    column: $table.lastEpisode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get showStatus => $composableBuilder(
    column: $table.showStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get watchSoonRank => $composableBuilder(
    column: $table.watchSoonRank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get progressSeason => $composableBuilder(
    column: $table.progressSeason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get progressEpisode => $composableBuilder(
    column: $table.progressEpisode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get metadataRefreshedAt => $composableBuilder(
    column: $table.metadataRefreshedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tmdbId => $composableBuilder(
    column: $table.tmdbId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalTitle => $composableBuilder(
    column: $table.originalTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get posterPath => $composableBuilder(
    column: $table.posterPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backdropPath => $composableBuilder(
    column: $table.backdropPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get releaseYear => $composableBuilder(
    column: $table.releaseYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get overview => $composableBuilder(
    column: $table.overview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genres => $composableBuilder(
    column: $table.genres,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genreIds => $composableBuilder(
    column: $table.genreIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originalLanguage => $composableBuilder(
    column: $table.originalLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get runtime => $composableBuilder(
    column: $table.runtime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get seasons => $composableBuilder(
    column: $table.seasons,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collectionName => $composableBuilder(
    column: $table.collectionName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collectionPosterPath => $composableBuilder(
    column: $table.collectionPosterPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get director => $composableBuilder(
    column: $table.director,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cast => $composableBuilder(
    column: $table.cast,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providers => $composableBuilder(
    column: $table.providers,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerIds => $composableBuilder(
    column: $table.providerIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enriched => $composableBuilder(
    column: $table.enriched,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get loved => $composableBuilder(
    column: $table.loved,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get watchYear => $composableBuilder(
    column: $table.watchYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get watchAge => $composableBuilder(
    column: $table.watchAge,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rewatchCount => $composableBuilder(
    column: $table.rewatchCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get watchedSeasons => $composableBuilder(
    column: $table.watchedSeasons,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get watchedEpisodes => $composableBuilder(
    column: $table.watchedEpisodes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextEpisode => $composableBuilder(
    column: $table.nextEpisode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastEpisode => $composableBuilder(
    column: $table.lastEpisode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get showStatus => $composableBuilder(
    column: $table.showStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get watchSoonRank => $composableBuilder(
    column: $table.watchSoonRank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get progressSeason => $composableBuilder(
    column: $table.progressSeason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get progressEpisode => $composableBuilder(
    column: $table.progressEpisode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get metadataRefreshedAt => $composableBuilder(
    column: $table.metadataRefreshedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get tmdbId =>
      $composableBuilder(column: $table.tmdbId, builder: (column) => column);

  GeneratedColumn<String> get mediaType =>
      $composableBuilder(column: $table.mediaType, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get originalTitle => $composableBuilder(
    column: $table.originalTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get posterPath => $composableBuilder(
    column: $table.posterPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get backdropPath => $composableBuilder(
    column: $table.backdropPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get releaseYear => $composableBuilder(
    column: $table.releaseYear,
    builder: (column) => column,
  );

  GeneratedColumn<String> get overview =>
      $composableBuilder(column: $table.overview, builder: (column) => column);

  GeneratedColumn<String> get genres =>
      $composableBuilder(column: $table.genres, builder: (column) => column);

  GeneratedColumn<String> get genreIds =>
      $composableBuilder(column: $table.genreIds, builder: (column) => column);

  GeneratedColumn<String> get originalLanguage => $composableBuilder(
    column: $table.originalLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<int> get runtime =>
      $composableBuilder(column: $table.runtime, builder: (column) => column);

  GeneratedColumn<String> get seasons =>
      $composableBuilder(column: $table.seasons, builder: (column) => column);

  GeneratedColumn<int> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get collectionName => $composableBuilder(
    column: $table.collectionName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get collectionPosterPath => $composableBuilder(
    column: $table.collectionPosterPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get director =>
      $composableBuilder(column: $table.director, builder: (column) => column);

  GeneratedColumn<String> get cast =>
      $composableBuilder(column: $table.cast, builder: (column) => column);

  GeneratedColumn<String> get providers =>
      $composableBuilder(column: $table.providers, builder: (column) => column);

  GeneratedColumn<String> get providerIds => $composableBuilder(
    column: $table.providerIds,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enriched =>
      $composableBuilder(column: $table.enriched, builder: (column) => column);

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<bool> get loved =>
      $composableBuilder(column: $table.loved, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get watchYear =>
      $composableBuilder(column: $table.watchYear, builder: (column) => column);

  GeneratedColumn<int> get watchAge =>
      $composableBuilder(column: $table.watchAge, builder: (column) => column);

  GeneratedColumn<int> get rewatchCount => $composableBuilder(
    column: $table.rewatchCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get watchedSeasons => $composableBuilder(
    column: $table.watchedSeasons,
    builder: (column) => column,
  );

  GeneratedColumn<String> get watchedEpisodes => $composableBuilder(
    column: $table.watchedEpisodes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get releaseDate => $composableBuilder(
    column: $table.releaseDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nextEpisode => $composableBuilder(
    column: $table.nextEpisode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastEpisode => $composableBuilder(
    column: $table.lastEpisode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get showStatus => $composableBuilder(
    column: $table.showStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get watchSoonRank => $composableBuilder(
    column: $table.watchSoonRank,
    builder: (column) => column,
  );

  GeneratedColumn<int> get progressSeason => $composableBuilder(
    column: $table.progressSeason,
    builder: (column) => column,
  );

  GeneratedColumn<int> get progressEpisode => $composableBuilder(
    column: $table.progressEpisode,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get metadataRefreshedAt => $composableBuilder(
    column: $table.metadataRefreshedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$EntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EntriesTable,
          EntryRow,
          $$EntriesTableFilterComposer,
          $$EntriesTableOrderingComposer,
          $$EntriesTableAnnotationComposer,
          $$EntriesTableCreateCompanionBuilder,
          $$EntriesTableUpdateCompanionBuilder,
          (EntryRow, BaseReferences<_$AppDatabase, $EntriesTable, EntryRow>),
          EntryRow,
          PrefetchHooks Function()
        > {
  $$EntriesTableTableManager(_$AppDatabase db, $EntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> tmdbId = const Value.absent(),
                Value<String> mediaType = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> originalTitle = const Value.absent(),
                Value<String?> posterPath = const Value.absent(),
                Value<String?> backdropPath = const Value.absent(),
                Value<int?> releaseYear = const Value.absent(),
                Value<String?> overview = const Value.absent(),
                Value<String> genres = const Value.absent(),
                Value<String> genreIds = const Value.absent(),
                Value<String?> originalLanguage = const Value.absent(),
                Value<int?> runtime = const Value.absent(),
                Value<String> seasons = const Value.absent(),
                Value<int?> collectionId = const Value.absent(),
                Value<String?> collectionName = const Value.absent(),
                Value<String?> collectionPosterPath = const Value.absent(),
                Value<String?> director = const Value.absent(),
                Value<String> cast = const Value.absent(),
                Value<String> providers = const Value.absent(),
                Value<String> providerIds = const Value.absent(),
                Value<bool> enriched = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<bool> loved = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int?> watchYear = const Value.absent(),
                Value<int?> watchAge = const Value.absent(),
                Value<int> rewatchCount = const Value.absent(),
                Value<String?> watchedSeasons = const Value.absent(),
                Value<String?> watchedEpisodes = const Value.absent(),
                Value<String?> releaseDate = const Value.absent(),
                Value<String?> nextEpisode = const Value.absent(),
                Value<String?> lastEpisode = const Value.absent(),
                Value<String?> showStatus = const Value.absent(),
                Value<int?> watchSoonRank = const Value.absent(),
                Value<int?> progressSeason = const Value.absent(),
                Value<int?> progressEpisode = const Value.absent(),
                Value<DateTime?> metadataRefreshedAt = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => EntriesCompanion(
                id: id,
                tmdbId: tmdbId,
                mediaType: mediaType,
                status: status,
                title: title,
                originalTitle: originalTitle,
                posterPath: posterPath,
                backdropPath: backdropPath,
                releaseYear: releaseYear,
                overview: overview,
                genres: genres,
                genreIds: genreIds,
                originalLanguage: originalLanguage,
                runtime: runtime,
                seasons: seasons,
                collectionId: collectionId,
                collectionName: collectionName,
                collectionPosterPath: collectionPosterPath,
                director: director,
                cast: cast,
                providers: providers,
                providerIds: providerIds,
                enriched: enriched,
                rating: rating,
                loved: loved,
                notes: notes,
                watchYear: watchYear,
                watchAge: watchAge,
                rewatchCount: rewatchCount,
                watchedSeasons: watchedSeasons,
                watchedEpisodes: watchedEpisodes,
                releaseDate: releaseDate,
                nextEpisode: nextEpisode,
                lastEpisode: lastEpisode,
                showStatus: showStatus,
                watchSoonRank: watchSoonRank,
                progressSeason: progressSeason,
                progressEpisode: progressEpisode,
                metadataRefreshedAt: metadataRefreshedAt,
                source: source,
                addedAt: addedAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int tmdbId,
                required String mediaType,
                required String status,
                required String title,
                Value<String?> originalTitle = const Value.absent(),
                Value<String?> posterPath = const Value.absent(),
                Value<String?> backdropPath = const Value.absent(),
                Value<int?> releaseYear = const Value.absent(),
                Value<String?> overview = const Value.absent(),
                Value<String> genres = const Value.absent(),
                Value<String> genreIds = const Value.absent(),
                Value<String?> originalLanguage = const Value.absent(),
                Value<int?> runtime = const Value.absent(),
                Value<String> seasons = const Value.absent(),
                Value<int?> collectionId = const Value.absent(),
                Value<String?> collectionName = const Value.absent(),
                Value<String?> collectionPosterPath = const Value.absent(),
                Value<String?> director = const Value.absent(),
                Value<String> cast = const Value.absent(),
                Value<String> providers = const Value.absent(),
                Value<String> providerIds = const Value.absent(),
                Value<bool> enriched = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<bool> loved = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int?> watchYear = const Value.absent(),
                Value<int?> watchAge = const Value.absent(),
                Value<int> rewatchCount = const Value.absent(),
                Value<String?> watchedSeasons = const Value.absent(),
                Value<String?> watchedEpisodes = const Value.absent(),
                Value<String?> releaseDate = const Value.absent(),
                Value<String?> nextEpisode = const Value.absent(),
                Value<String?> lastEpisode = const Value.absent(),
                Value<String?> showStatus = const Value.absent(),
                Value<int?> watchSoonRank = const Value.absent(),
                Value<int?> progressSeason = const Value.absent(),
                Value<int?> progressEpisode = const Value.absent(),
                Value<DateTime?> metadataRefreshedAt = const Value.absent(),
                Value<String> source = const Value.absent(),
                required DateTime addedAt,
                required DateTime updatedAt,
              }) => EntriesCompanion.insert(
                id: id,
                tmdbId: tmdbId,
                mediaType: mediaType,
                status: status,
                title: title,
                originalTitle: originalTitle,
                posterPath: posterPath,
                backdropPath: backdropPath,
                releaseYear: releaseYear,
                overview: overview,
                genres: genres,
                genreIds: genreIds,
                originalLanguage: originalLanguage,
                runtime: runtime,
                seasons: seasons,
                collectionId: collectionId,
                collectionName: collectionName,
                collectionPosterPath: collectionPosterPath,
                director: director,
                cast: cast,
                providers: providers,
                providerIds: providerIds,
                enriched: enriched,
                rating: rating,
                loved: loved,
                notes: notes,
                watchYear: watchYear,
                watchAge: watchAge,
                rewatchCount: rewatchCount,
                watchedSeasons: watchedSeasons,
                watchedEpisodes: watchedEpisodes,
                releaseDate: releaseDate,
                nextEpisode: nextEpisode,
                lastEpisode: lastEpisode,
                showStatus: showStatus,
                watchSoonRank: watchSoonRank,
                progressSeason: progressSeason,
                progressEpisode: progressEpisode,
                metadataRefreshedAt: metadataRefreshedAt,
                source: source,
                addedAt: addedAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EntriesTable, EntryRow>(table),
                  BaseReferences<_$AppDatabase, $EntriesTable, EntryRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EntriesTable,
      EntryRow,
      $$EntriesTableFilterComposer,
      $$EntriesTableOrderingComposer,
      $$EntriesTableAnnotationComposer,
      $$EntriesTableCreateCompanionBuilder,
      $$EntriesTableUpdateCompanionBuilder,
      (EntryRow, BaseReferences<_$AppDatabase, $EntriesTable, EntryRow>),
      EntryRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder =
    SettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingsTableUpdateCompanionBuilder =
    SettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$SavedFiltersTableCreateCompanionBuilder =
    SavedFiltersCompanion Function({
      Value<int> id,
      required String name,
      required String filterJson,
      required DateTime createdAt,
    });
typedef $$SavedFiltersTableUpdateCompanionBuilder =
    SavedFiltersCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> filterJson,
      Value<DateTime> createdAt,
    });

class $$SavedFiltersTableFilterComposer
    extends Composer<_$AppDatabase, $SavedFiltersTable> {
  $$SavedFiltersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filterJson => $composableBuilder(
    column: $table.filterJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SavedFiltersTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedFiltersTable> {
  $$SavedFiltersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filterJson => $composableBuilder(
    column: $table.filterJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedFiltersTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedFiltersTable> {
  $$SavedFiltersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get filterJson => $composableBuilder(
    column: $table.filterJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SavedFiltersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedFiltersTable,
          SavedFilterRow,
          $$SavedFiltersTableFilterComposer,
          $$SavedFiltersTableOrderingComposer,
          $$SavedFiltersTableAnnotationComposer,
          $$SavedFiltersTableCreateCompanionBuilder,
          $$SavedFiltersTableUpdateCompanionBuilder,
          (
            SavedFilterRow,
            BaseReferences<_$AppDatabase, $SavedFiltersTable, SavedFilterRow>,
          ),
          SavedFilterRow,
          PrefetchHooks Function()
        > {
  $$SavedFiltersTableTableManager(_$AppDatabase db, $SavedFiltersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedFiltersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedFiltersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedFiltersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> filterJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SavedFiltersCompanion(
                id: id,
                name: name,
                filterJson: filterJson,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String filterJson,
                required DateTime createdAt,
              }) => SavedFiltersCompanion.insert(
                id: id,
                name: name,
                filterJson: filterJson,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedFiltersTable, SavedFilterRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SavedFiltersTable,
                    SavedFilterRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedFiltersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedFiltersTable,
      SavedFilterRow,
      $$SavedFiltersTableFilterComposer,
      $$SavedFiltersTableOrderingComposer,
      $$SavedFiltersTableAnnotationComposer,
      $$SavedFiltersTableCreateCompanionBuilder,
      $$SavedFiltersTableUpdateCompanionBuilder,
      (
        SavedFilterRow,
        BaseReferences<_$AppDatabase, $SavedFiltersTable, SavedFilterRow>,
      ),
      SavedFilterRow,
      PrefetchHooks Function()
    >;
typedef $$CustomListsTableCreateCompanionBuilder =
    CustomListsCompanion Function({
      Value<int> id,
      required String name,
      required DateTime createdAt,
      required DateTime updatedAt,
    });
typedef $$CustomListsTableUpdateCompanionBuilder =
    CustomListsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
    });

final class $$CustomListsTableReferences
    extends BaseReferences<_$AppDatabase, $CustomListsTable, CustomListRow> {
  $$CustomListsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$CustomListItemsTable, List<CustomListItemRow>>
  _customListItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.customListItems,
    aliasName: 'custom_lists__id__custom_list_items__list_id',
  );

  $$CustomListItemsTableProcessedTableManager get customListItemsRefs {
    final manager = $$CustomListItemsTableTableManager(
      $_db,
      $_db.customListItems,
    ).filter((f) => f.listId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _customListItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CustomListsTableFilterComposer
    extends Composer<_$AppDatabase, $CustomListsTable> {
  $$CustomListsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> customListItemsRefs(
    Expression<bool> Function($$CustomListItemsTableFilterComposer f) f,
  ) {
    final $$CustomListItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.customListItems,
      getReferencedColumn: (t) => t.listId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomListItemsTableFilterComposer(
            $db: $db,
            $table: $db.customListItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CustomListsTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomListsTable> {
  $$CustomListsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomListsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomListsTable> {
  $$CustomListsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> customListItemsRefs<T extends Object>(
    Expression<T> Function($$CustomListItemsTableAnnotationComposer a) f,
  ) {
    final $$CustomListItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.customListItems,
      getReferencedColumn: (t) => t.listId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomListItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.customListItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CustomListsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomListsTable,
          CustomListRow,
          $$CustomListsTableFilterComposer,
          $$CustomListsTableOrderingComposer,
          $$CustomListsTableAnnotationComposer,
          $$CustomListsTableCreateCompanionBuilder,
          $$CustomListsTableUpdateCompanionBuilder,
          (CustomListRow, $$CustomListsTableReferences),
          CustomListRow,
          PrefetchHooks Function({bool customListItemsRefs})
        > {
  $$CustomListsTableTableManager(_$AppDatabase db, $CustomListsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomListsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomListsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomListsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => CustomListsCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => CustomListsCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomListsTable, CustomListRow>(table),
                  $$CustomListsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({customListItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (customListItemsRefs) db.customListItems,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (customListItemsRefs)
                    await $_getPrefetchedDataByColumns<
                      CustomListRow,
                      $CustomListsTable,
                      CustomListItemRow,
                      $CustomListItemsTable
                    >(
                      currentTable: table,
                      referencedTable: $$CustomListsTableReferences
                          ._customListItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CustomListsTableReferences(
                            db,
                            table,
                            p0,
                          ).customListItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'list_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CustomListsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomListsTable,
      CustomListRow,
      $$CustomListsTableFilterComposer,
      $$CustomListsTableOrderingComposer,
      $$CustomListsTableAnnotationComposer,
      $$CustomListsTableCreateCompanionBuilder,
      $$CustomListsTableUpdateCompanionBuilder,
      (CustomListRow, $$CustomListsTableReferences),
      CustomListRow,
      PrefetchHooks Function({bool customListItemsRefs})
    >;
typedef $$CustomListItemsTableCreateCompanionBuilder =
    CustomListItemsCompanion Function({
      Value<int> id,
      required int listId,
      required int tmdbId,
      required String mediaType,
      required String title,
      Value<String?> posterPath,
      Value<int?> releaseYear,
      required int position,
      required DateTime addedAt,
    });
typedef $$CustomListItemsTableUpdateCompanionBuilder =
    CustomListItemsCompanion Function({
      Value<int> id,
      Value<int> listId,
      Value<int> tmdbId,
      Value<String> mediaType,
      Value<String> title,
      Value<String?> posterPath,
      Value<int?> releaseYear,
      Value<int> position,
      Value<DateTime> addedAt,
    });

final class $$CustomListItemsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $CustomListItemsTable,
          CustomListItemRow
        > {
  $$CustomListItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CustomListsTable _listIdTable(_$AppDatabase db) => db.customLists
      .createAlias('custom_list_items__list_id__custom_lists__id');

  $$CustomListsTableProcessedTableManager get listId {
    final $_column = $_itemColumn<int>('list_id')!;

    final manager = $$CustomListsTableTableManager(
      $_db,
      $_db.customLists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_listIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CustomListItemsTableFilterComposer
    extends Composer<_$AppDatabase, $CustomListItemsTable> {
  $$CustomListItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tmdbId => $composableBuilder(
    column: $table.tmdbId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get posterPath => $composableBuilder(
    column: $table.posterPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get releaseYear => $composableBuilder(
    column: $table.releaseYear,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CustomListsTableFilterComposer get listId {
    final $$CustomListsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.customLists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomListsTableFilterComposer(
            $db: $db,
            $table: $db.customLists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomListItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomListItemsTable> {
  $$CustomListItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tmdbId => $composableBuilder(
    column: $table.tmdbId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaType => $composableBuilder(
    column: $table.mediaType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get posterPath => $composableBuilder(
    column: $table.posterPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get releaseYear => $composableBuilder(
    column: $table.releaseYear,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CustomListsTableOrderingComposer get listId {
    final $$CustomListsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.customLists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomListsTableOrderingComposer(
            $db: $db,
            $table: $db.customLists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomListItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomListItemsTable> {
  $$CustomListItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get tmdbId =>
      $composableBuilder(column: $table.tmdbId, builder: (column) => column);

  GeneratedColumn<String> get mediaType =>
      $composableBuilder(column: $table.mediaType, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get posterPath => $composableBuilder(
    column: $table.posterPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get releaseYear => $composableBuilder(
    column: $table.releaseYear,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  $$CustomListsTableAnnotationComposer get listId {
    final $$CustomListsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.listId,
      referencedTable: $db.customLists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomListsTableAnnotationComposer(
            $db: $db,
            $table: $db.customLists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomListItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomListItemsTable,
          CustomListItemRow,
          $$CustomListItemsTableFilterComposer,
          $$CustomListItemsTableOrderingComposer,
          $$CustomListItemsTableAnnotationComposer,
          $$CustomListItemsTableCreateCompanionBuilder,
          $$CustomListItemsTableUpdateCompanionBuilder,
          (CustomListItemRow, $$CustomListItemsTableReferences),
          CustomListItemRow,
          PrefetchHooks Function({bool listId})
        > {
  $$CustomListItemsTableTableManager(
    _$AppDatabase db,
    $CustomListItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomListItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomListItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomListItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> listId = const Value.absent(),
                Value<int> tmdbId = const Value.absent(),
                Value<String> mediaType = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> posterPath = const Value.absent(),
                Value<int?> releaseYear = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
              }) => CustomListItemsCompanion(
                id: id,
                listId: listId,
                tmdbId: tmdbId,
                mediaType: mediaType,
                title: title,
                posterPath: posterPath,
                releaseYear: releaseYear,
                position: position,
                addedAt: addedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int listId,
                required int tmdbId,
                required String mediaType,
                required String title,
                Value<String?> posterPath = const Value.absent(),
                Value<int?> releaseYear = const Value.absent(),
                required int position,
                required DateTime addedAt,
              }) => CustomListItemsCompanion.insert(
                id: id,
                listId: listId,
                tmdbId: tmdbId,
                mediaType: mediaType,
                title: title,
                posterPath: posterPath,
                releaseYear: releaseYear,
                position: position,
                addedAt: addedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomListItemsTable, CustomListItemRow>(table),
                  $$CustomListItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({listId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (listId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.listId,
                                referencedTable:
                                    $$CustomListItemsTableReferences
                                        ._listIdTable(db),
                                referencedColumn:
                                    $$CustomListItemsTableReferences
                                        ._listIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CustomListItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomListItemsTable,
      CustomListItemRow,
      $$CustomListItemsTableFilterComposer,
      $$CustomListItemsTableOrderingComposer,
      $$CustomListItemsTableAnnotationComposer,
      $$CustomListItemsTableCreateCompanionBuilder,
      $$CustomListItemsTableUpdateCompanionBuilder,
      (CustomListItemRow, $$CustomListItemsTableReferences),
      CustomListItemRow,
      PrefetchHooks Function({bool listId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$EntriesTableTableManager get entries =>
      $$EntriesTableTableManager(_db, _db.entries);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$SavedFiltersTableTableManager get savedFilters =>
      $$SavedFiltersTableTableManager(_db, _db.savedFilters);
  $$CustomListsTableTableManager get customLists =>
      $$CustomListsTableTableManager(_db, _db.customLists);
  $$CustomListItemsTableTableManager get customListItems =>
      $$CustomListItemsTableTableManager(_db, _db.customListItems);
}
