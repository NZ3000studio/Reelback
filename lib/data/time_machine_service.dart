import '../domain/models.dart';
import '../domain/time_machine.dart';
import 'tmdb/tmdb_models.dart';
import 'tmdb/tmdb_repository.dart';

/// Fetches the best-known movies and TV shows released during one life era.
///
/// Lists are served through [TmdbRepository]'s SQLite cache, so revisiting an
/// era is instant and offline-friendly.
class TimeMachineService {
  TimeMachineService({required this.tmdb});

  final TmdbRepository tmdb;

  Future<List<TmdbTitle>> eraTitles(
    TimeEra era, {
    List<int> favoriteGenreIds = const <int>[],
    int limit = 60,
    bool forceRefresh = false,
  }) async {
    final errors = <Object>[];

    Future<void> collect(
      List<TmdbTitle> target,
      MediaType type,
      Map<String, dynamic> extra,
    ) async {
      try {
        final page = await tmdb.discover(
          type,
          forceRefresh: forceRefresh,
          query: <String, dynamic>{..._dateRange(era, type), ...extra},
        );
        target.addAll(page.results);
      } catch (error) {
        errors.add(error);
      }
    }

    final generalMovies = <TmdbTitle>[];
    final generalTv = <TmdbTitle>[];
    final genreMovies = <TmdbTitle>[];
    final genreTv = <TmdbTitle>[];

    final tasks = <Future<void>>[
      collect(generalMovies, MediaType.movie, <String, dynamic>{
        'sort_by': 'vote_count.desc',
        'vote_count.gte': 50,
      }),
      collect(generalTv, MediaType.tv, <String, dynamic>{
        'sort_by': 'vote_count.desc',
        'vote_count.gte': 30,
      }),
    ];

    final genres = favoriteGenreIds.take(3).toList();
    if (genres.isNotEmpty) {
      final withGenres = genres.join('|');
      tasks
        ..add(
          collect(genreMovies, MediaType.movie, <String, dynamic>{
            'with_genres': withGenres,
            'sort_by': 'popularity.desc',
            'vote_count.gte': 40,
          }),
        )
        ..add(
          collect(genreTv, MediaType.tv, <String, dynamic>{
            'with_genres': withGenres,
            'sort_by': 'popularity.desc',
            'vote_count.gte': 20,
          }),
        );
    }

    await Future.wait(tasks);

    final seen = <String>{};
    final merged = <TmdbTitle>[];

    void addAll(Iterable<TmdbTitle> titles, {int? cap}) {
      var added = 0;
      for (final title in titles) {
        if (merged.length >= limit) return;
        if (cap != null && added >= cap) return;
        if (!_inEra(title, era)) continue;
        if (!seen.add(title.key)) continue;
        merged.add(title);
        added++;
      }
    }

    // Most-voted movies and shows first, then popular picks from favourite
    // genres to keep the grid personal.
    addAll(generalMovies, cap: 20);
    addAll(generalTv, cap: 20);
    addAll(genreMovies, cap: 20);
    addAll(genreTv, cap: 20);

    if (merged.isEmpty && errors.isNotEmpty) {
      throw errors.first;
    }
    return merged;
  }

  Map<String, dynamic> _dateRange(TimeEra era, MediaType type) {
    final from = '${era.startYear}-01-01';
    final to = '${era.endYear}-12-31';
    return type == MediaType.movie
        ? <String, dynamic>{
            'primary_release_date.gte': from,
            'primary_release_date.lte': to,
          }
        : <String, dynamic>{
            'first_air_date.gte': from,
            'first_air_date.lte': to,
          };
  }

  bool _inEra(TmdbTitle title, TimeEra era) {
    if (title.id <= 0 || title.adult || title.title.trim().isEmpty) {
      return false;
    }
    final year = title.releaseYear;
    if (year == null) return false;
    return year >= era.startYear && year <= era.endYear;
  }
}
