import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/tmdb/tmdb_client.dart';
import '../../data/tmdb/tmdb_models.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';

/// Manual TMDB search. Used to add titles to the library and mark them watched
/// straight away. Results are debounced, paginated and cached by the
/// repository for 24 hours.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;

  MediaType? _type;
  String _query = '';
  List<TmdbTitle> _results = const <TmdbTitle>[];
  int _page = 0;
  int _totalPages = 1;
  int _totalResults = 0;
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _runSearch(value);
    });
  }

  void _onSubmitted(String value) {
    _debounce?.cancel();
    _runSearch(value);
  }

  void _setType(MediaType? type) {
    if (_type == type) return;
    setState(() => _type = type);
    if (_query.trim().isNotEmpty) _runSearch(_query);
  }

  Future<void> _runSearch(String raw) async {
    final query = raw.trim();
    final requestId = ++_requestId;
    if (query.isEmpty) {
      setState(() {
        _query = '';
        _results = const <TmdbTitle>[];
        _page = 0;
        _totalPages = 1;
        _totalResults = 0;
        _loading = false;
        _loadingMore = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _query = query;
      _loading = true;
      _loadingMore = false;
      _error = null;
    });
    try {
      final page = await ref
          .read(tmdbRepositoryProvider)
          .search(query, type: _type, page: 1);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _results = page.results;
        _page = page.page;
        _totalPages = page.totalPages;
        _totalResults = page.totalResults;
        _loading = false;
      });
    } on TmdbException catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error.message;
        _loading = false;
        _results = const <TmdbTitle>[];
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = 'Search failed. Please try again.';
        _loading = false;
        _results = const <TmdbTitle>[];
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _page >= _totalPages) return;
    final requestId = _requestId;
    setState(() => _loadingMore = true);
    try {
      final next = await ref
          .read(tmdbRepositoryProvider)
          .search(_query, type: _type, page: _page + 1);
      if (!mounted || requestId != _requestId) return;
      final seen = _results.map((t) => t.key).toSet();
      setState(() {
        _results = <TmdbTitle>[
          ..._results,
          ...next.results.where((t) => seen.add(t.key)),
        ];
        _page = next.page;
        _totalPages = next.totalPages;
        _loadingMore = false;
      });
    } on TmdbException catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _loadingMore = false);
      showAppSnackBar(context, error.message);
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _loadingMore = false);
      showAppSnackBar(context, 'Could not load more results.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add a title'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: TextField(
              key: const Key('search-field'),
              controller: _controller,
              textInputAction: TextInputAction.search,
              onChanged: _onQueryChanged,
              onSubmitted: _onSubmitted,
              decoration: InputDecoration(
                hintText: 'Search movies and TV shows',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _controller.clear();
                          _debounce?.cancel();
                          _runSearch('');
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xs,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  _TypePill(
                    label: 'All',
                    selected: _type == null,
                    onTap: () => _setType(null),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _TypePill(
                    label: 'Movies',
                    selected: _type == MediaType.movie,
                    onTap: () => _setType(MediaType.movie),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _TypePill(
                    label: 'TV Shows',
                    selected: _type == MediaType.tv,
                    onTap: () => _setType(MediaType.tv),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;

    if (_query.isEmpty) {
      return EmptyState(
        icon: Icons.travel_explore_rounded,
        title: 'Find something you watched',
        message:
            'Search TMDB for any movie or TV show, open it and mark it as watched. It lands in your Library right away.',
      );
    }
    if (_loading) {
      return ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.page),
        itemCount: 5,
        separatorBuilder: (context, index) =>
            const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) => Row(
          children: <Widget>[
            const SkeletonBox(
              width: 64,
              height: 96,
              borderRadius: AppRadius.rMd,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const <Widget>[
                  SkeletonBox(width: 180, height: 18),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(width: 100, height: 12),
                  SizedBox(height: AppSpacing.sm),
                  SkeletonBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      );
    }
    if (_error != null) {
      return ErrorState(message: _error!, onRetry: () => _runSearch(_query));
    }
    if (_results.isEmpty) {
      return EmptyState(
        compact: true,
        icon: Icons.search_off_rounded,
        title: 'No matches for “$_query”',
        message:
            'Check the spelling, or try the original title. You can also switch between Movies and TV Shows.',
      );
    }

    return ListView.separated(
      key: const Key('search-results'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      itemCount: _results.length + 1,
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index == _results.length) {
          final done = _page >= _totalPages;
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Column(
              children: <Widget>[
                Text(
                  '$_totalResults ${_totalResults == 1 ? 'result' : 'results'}'
                  '${done ? '' : ' · showing ${_results.length}'}',
                  style: texts.bodySmall?.copyWith(color: tokens.muted),
                ),
                if (!done) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    key: const Key('search-load-more'),
                    onPressed: _loadingMore ? null : _loadMore,
                    child: _loadingMore
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Load more'),
                  ),
                ],
              ],
            ),
          );
        }
        final title = _results[index];
        return _SearchResultTile(
          title: title,
          onTap: () => openTitle(
            context,
            mediaType: title.mediaType,
            tmdbId: title.id,
            posterPath: title.posterPath,
          ),
        );
      },
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      labelStyle: context.texts.labelLarge?.copyWith(
        color: selected
            ? context.scheme.onPrimaryContainer
            : context.scheme.onSurface,
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({required this.title, required this.onTap});

  final TmdbTitle title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final year = title.releaseYear;
    final meta = <String>[
      if (year != null) '$year',
      title.mediaType.label,
      if (title.voteCount >= 10) title.voteAverage.toStringAsFixed(1),
    ].join(' · ');
    final overview = title.overview?.trim() ?? '';
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 62,
            height: 93,
            child: Hero(
              tag: 'poster-${title.mediaType.key}-${title.id}',
              child: PosterImage(posterPath: title.posterPath),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: texts.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  meta,
                  style: texts.bodySmall?.copyWith(color: tokens.muted),
                ),
                if (overview.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    overview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: texts.bodySmall?.copyWith(
                      color: context.scheme.onSurface.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Icon(Icons.chevron_right_rounded, color: tokens.muted),
          ),
        ],
      ),
    );
  }
}
