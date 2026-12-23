import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models.dart';
import '../../state/library_controller.dart';
import '../../state/providers.dart';

const Map<String, String> _languageNames = <String, String>{
  'en': 'English',
  'he': 'Hebrew',
  'ar': 'Arabic',
  'fr': 'French',
  'es': 'Spanish',
  'de': 'German',
  'it': 'Italian',
  'ja': 'Japanese',
  'ko': 'Korean',
  'zh': 'Chinese',
  'ru': 'Russian',
  'pt': 'Portuguese',
  'hi': 'Hindi',
  'nl': 'Dutch',
  'sv': 'Swedish',
  'no': 'Norwegian',
  'da': 'Danish',
  'fi': 'Finnish',
  'pl': 'Polish',
  'tr': 'Turkish',
  'cs': 'Czech',
  'hu': 'Hungarian',
  'ro': 'Romanian',
  'el': 'Greek',
  'th': 'Thai',
  'uk': 'Ukrainian',
  'fa': 'Persian',
  'id': 'Indonesian',
  'vi': 'Vietnamese',
  'tl': 'Filipino',
};

String languageName(String? code) {
  if (code == null || code.isEmpty) return 'Any language';
  return _languageNames[code.toLowerCase()] ?? code.toUpperCase();
}

String formatStarValue(double value) {
  return value == value.roundToDouble() ? '${value.toInt()}' : '$value';
}

/// Short human summary of the non-search filters, used in preset subtitles.
String filterSummary(EntryFilter f) {
  final parts = <String>[];
  if (f.mediaType != null) parts.add(f.mediaType!.pluralLabel);
  if (f.genre != null) parts.add(f.genre!);
  if (f.decade != null) parts.add('${f.decade}s');
  if (f.releaseYear != null) parts.add('Released ${f.releaseYear}');
  if (f.watchedYearFrom != null || f.watchedYearTo != null) {
    final from = f.watchedYearFrom;
    final to = f.watchedYearTo;
    if (from != null && to != null) {
      parts.add('Watched $from–$to');
    } else if (from != null) {
      parts.add('Watched since $from');
    } else if (to != null) {
      parts.add('Watched by $to');
    }
  }
  if (f.minRating != null) {
    parts.add('${formatStarValue(f.minRating!)}+ stars');
  }
  if (f.lovedOnly) parts.add('Loved');
  if (f.language != null) parts.add(languageName(f.language));
  if (f.minRuntime != null || f.maxRuntime != null) {
    final min = f.minRuntime;
    final max = f.maxRuntime;
    if (min != null && max != null) {
      parts.add('$min–$max min');
    } else if (min != null) {
      parts.add('$min+ min');
    } else if (max != null) {
      parts.add('Under $max min');
    }
  }
  if (f.actor != null) parts.add('With ${f.actor}');
  if (f.director != null) parts.add('Directed by ${f.director}');
  if (f.providerName != null) parts.add('On ${f.providerName}');
  return parts.isEmpty ? 'No filters' : parts.join(' · ');
}

/// Opens the combinable filter bottom sheet. Applying updates the shared
/// Library controller; presets can also be applied or deleted from here.
Future<void> showLibraryFilterSheet(
  BuildContext context, {
  required EntryFilter initial,
  required LibraryFacets facets,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      return FractionallySizedBox(
        heightFactor: 0.92,
        child: FilterSheet(initial: initial, facets: facets),
      );
    },
  );
}

class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({super.key, required this.initial, required this.facets});

  final EntryFilter initial;
  final LibraryFacets facets;

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  late EntryFilter _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  void _set(EntryFilter next) => setState(() => _draft = next);

  void _apply() {
    ref.read(libraryControllerProvider.notifier).setFilter(_draft);
    Navigator.of(context).pop();
  }

  void _reset() {
    setState(() {
      _draft = EntryFilter(query: widget.initial.query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final facets = widget.facets;
    final presets =
        ref.watch(filterPresetsProvider).value ?? const <FilterPreset>[];

    return Material(
      color: tokens.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.sm,
              0,
            ),
            child: Row(
              children: <Widget>[
                Expanded(child: Text('Filters', style: texts.titleLarge)),
                IconButton(
                  key: const Key('filter-close'),
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Section(
                    title: 'Type',
                    child: Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: <Widget>[
                        ChoiceChip(
                          key: const Key('filter-type-all'),
                          label: const Text('All'),
                          selected: _draft.mediaType == null,
                          onSelected: (_) =>
                              _set(_draft.copyWith(clearMediaType: true)),
                        ),
                        ChoiceChip(
                          key: const Key('filter-type-movie'),
                          label: const Text('Movies'),
                          selected: _draft.mediaType == MediaType.movie,
                          onSelected: (_) =>
                              _set(_draft.copyWith(mediaType: MediaType.movie)),
                        ),
                        ChoiceChip(
                          key: const Key('filter-type-tv'),
                          label: const Text('TV Shows'),
                          selected: _draft.mediaType == MediaType.tv,
                          onSelected: (_) =>
                              _set(_draft.copyWith(mediaType: MediaType.tv)),
                        ),
                      ],
                    ),
                  ),
                  _Section(
                    title: 'Genre',
                    child: facets.genres.isEmpty
                        ? _muted('No genres in your library yet')
                        : Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: facets.genres
                                .map(
                                  (genre) => ChoiceChip(
                                    key: Key('filter-genre-$genre'),
                                    label: Text(genre),
                                    selected: _draft.genre == genre,
                                    onSelected: (selected) => _set(
                                      selected
                                          ? _draft.copyWith(genre: genre)
                                          : _draft.copyWith(clearGenre: true),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  _Section(
                    title: 'Decade',
                    child: facets.decades.isEmpty
                        ? _muted('No release decades in your library yet')
                        : Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: facets.decades
                                .map(
                                  (decade) => ChoiceChip(
                                    key: Key('filter-decade-$decade'),
                                    label: Text('${decade}s'),
                                    selected: _draft.decade == decade,
                                    onSelected: (selected) => _set(
                                      selected
                                          ? _draft.copyWith(decade: decade)
                                          : _draft.copyWith(clearDecade: true),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                  _Section(
                    title: 'Release year',
                    child: _dropdown<int>(
                      key: const Key('filter-release-year'),
                      value: _draft.releaseYear ?? 0,
                      items: <int>[0, ...facets.releaseYears],
                      label: (year) => year == 0 ? 'Any year' : '$year',
                      onChanged: (value) => _set(
                        value == null || value == 0
                            ? _draft.copyWith(clearReleaseYear: true)
                            : _draft.copyWith(releaseYear: value),
                      ),
                    ),
                  ),
                  _Section(
                    title: 'When you watched it',
                    child: facets.watchedYears.isEmpty
                        ? _muted('Add watch dates on titles to filter by year')
                        : Row(
                            children: <Widget>[
                              Expanded(
                                child: _dropdown<int>(
                                  key: const Key('filter-watched-from'),
                                  value: _draft.watchedYearFrom ?? 0,
                                  items: <int>[0, ...facets.watchedYears],
                                  label: (year) =>
                                      year == 0 ? 'From: any' : 'From $year',
                                  onChanged: (value) => _set(
                                    value == null || value == 0
                                        ? _draft.copyWith(
                                            clearWatchedYearFrom: true,
                                          )
                                        : _draft.copyWith(
                                            watchedYearFrom: value,
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _dropdown<int>(
                                  key: const Key('filter-watched-to'),
                                  value: _draft.watchedYearTo ?? 0,
                                  items: <int>[0, ...facets.watchedYears],
                                  label: (year) =>
                                      year == 0 ? 'To: any' : 'To $year',
                                  onChanged: (value) => _set(
                                    value == null || value == 0
                                        ? _draft.copyWith(
                                            clearWatchedYearTo: true,
                                          )
                                        : _draft.copyWith(watchedYearTo: value),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  _Section(
                    title: 'My rating',
                    child: Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: _ratingOptions.map((option) {
                        final label = option == null
                            ? 'Any'
                            : '${formatStarValue(option)}+ stars';
                        return ChoiceChip(
                          key: Key(
                            'filter-rating-${option == null ? 'any' : formatStarValue(option)}',
                          ),
                          label: Text(label),
                          selected: _draft.minRating == option,
                          onSelected: (_) => _set(
                            option == null
                                ? _draft.copyWith(clearMinRating: true)
                                : _draft.copyWith(minRating: option),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  _Section(
                    title: 'Loved',
                    child: FilterChip(
                      key: const Key('filter-loved'),
                      label: const Text('Loved only'),
                      avatar: Icon(
                        Icons.favorite_rounded,
                        size: 16,
                        color: _draft.lovedOnly ? tokens.accent : tokens.muted,
                      ),
                      selected: _draft.lovedOnly,
                      onSelected: (selected) =>
                          _set(_draft.copyWith(lovedOnly: selected)),
                    ),
                  ),
                  _Section(
                    title: 'Language',
                    child: _dropdown<String>(
                      key: const Key('filter-language'),
                      value: _draft.language ?? '',
                      items: <String>['', ...facets.languages],
                      label: languageName,
                      onChanged: (value) => _set(
                        value == null || value.isEmpty
                            ? _draft.copyWith(clearLanguage: true)
                            : _draft.copyWith(language: value),
                      ),
                    ),
                  ),
                  _Section(
                    title: 'Runtime',
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _dropdown<int>(
                            key: const Key('filter-min-runtime'),
                            value: _draft.minRuntime ?? 0,
                            items: const <int>[
                              0,
                              30,
                              60,
                              90,
                              120,
                              150,
                              180,
                              240,
                            ],
                            label: (min) => min == 0 ? 'Min: any' : '$min+ min',
                            onChanged: (value) => _set(
                              value == null || value == 0
                                  ? _draft.copyWith(clearMinRuntime: true)
                                  : _draft.copyWith(minRuntime: value),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _dropdown<int>(
                            key: const Key('filter-max-runtime'),
                            value: _draft.maxRuntime ?? 0,
                            items: const <int>[
                              0,
                              30,
                              60,
                              90,
                              120,
                              150,
                              180,
                              240,
                            ],
                            label: (max) =>
                                max == 0 ? 'Max: any' : 'Under $max min',
                            onChanged: (value) => _set(
                              value == null || value == 0
                                  ? _draft.copyWith(clearMaxRuntime: true)
                                  : _draft.copyWith(maxRuntime: value),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Section(
                    title: 'Actor',
                    child: facets.actors.isEmpty
                        ? _muted('No cast info yet')
                        : _dropdown<String>(
                            key: const Key('filter-actor'),
                            value: _draft.actor ?? '',
                            items: <String>['', ...facets.actors],
                            label: (name) => name.isEmpty ? 'Any actor' : name,
                            onChanged: (value) => _set(
                              value == null || value.isEmpty
                                  ? _draft.copyWith(clearActor: true)
                                  : _draft.copyWith(actor: value),
                            ),
                          ),
                  ),
                  _Section(
                    title: 'Director',
                    child: facets.directors.isEmpty
                        ? _muted('No director info yet')
                        : _dropdown<String>(
                            key: const Key('filter-director'),
                            value: _draft.director ?? '',
                            items: <String>['', ...facets.directors],
                            label: (name) =>
                                name.isEmpty ? 'Any director' : name,
                            onChanged: (value) => _set(
                              value == null || value.isEmpty
                                  ? _draft.copyWith(clearDirector: true)
                                  : _draft.copyWith(director: value),
                            ),
                          ),
                  ),
                  _Section(
                    title: 'Streaming service',
                    child: facets.providers.isEmpty
                        ? _muted('No streaming info yet')
                        : _dropdown<int>(
                            key: const Key('filter-provider'),
                            value: _draft.providerId ?? 0,
                            items: <int>[
                              0,
                              ...facets.providers.map((p) => p.id),
                            ],
                            label: (id) {
                              if (id == 0) return 'Any service';
                              for (final provider in facets.providers) {
                                if (provider.id == id) return provider.name;
                              }
                              return _draft.providerName ?? 'Service';
                            },
                            onChanged: (value) {
                              if (value == null || value == 0) {
                                _set(_draft.copyWith(clearProvider: true));
                                return;
                              }
                              String? name;
                              for (final provider in facets.providers) {
                                if (provider.id == value) name = provider.name;
                              }
                              _set(
                                _draft.copyWith(
                                  providerId: value,
                                  providerName: name,
                                ),
                              );
                            },
                          ),
                  ),
                  if (presets.isNotEmpty) ...<Widget>[
                    _Section(
                      title: 'Saved presets',
                      child: Column(
                        children: presets
                            .map(
                              (preset) => ListTile(
                                key: Key('preset-row-${preset.id}'),
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                leading: Icon(
                                  Icons.bookmark_rounded,
                                  color: tokens.accent,
                                ),
                                title: Text(preset.name),
                                subtitle: Text(
                                  filterSummary(preset.filter),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () {
                                  ref
                                      .read(libraryControllerProvider.notifier)
                                      .applyPreset(preset.filter);
                                  Navigator.of(context).pop();
                                },
                                trailing: IconButton(
                                  key: Key('preset-delete-${preset.id}'),
                                  tooltip: 'Delete preset',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                  ),
                                  onPressed: preset.id == null
                                      ? null
                                      : () => ref
                                            .read(libraryRepositoryProvider)
                                            .deletePreset(preset.id!),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.outline)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  TextButton(
                    key: const Key('filter-reset'),
                    onPressed: _reset,
                    child: const Text('Reset'),
                  ),
                  const Spacer(),
                  FilledButton(
                    key: const Key('filter-apply'),
                    onPressed: _apply,
                    child: const Text('Apply filters'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _muted(String message) {
    return Text(
      message,
      style: context.texts.bodySmall?.copyWith(color: context.tokens.muted),
    );
  }

  Widget _dropdown<T>({
    required Key key,
    required T value,
    required List<T> items,
    required String Function(T) label,
    required ValueChanged<T?> onChanged,
  }) {
    final tokens = context.tokens;
    return InputDecorator(
      decoration: const InputDecoration(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          key: key,
          value: items.contains(value) ? value : items.first,
          isExpanded: true,
          dropdownColor: tokens.surfaceRaised,
          borderRadius: AppRadius.rMd,
          items: items
              .map(
                (item) => DropdownMenuItem<T>(
                  value: item,
                  child: Text(
                    label(item),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

const List<double?> _ratingOptions = <double?>[null, 3, 3.5, 4, 4.5, 5];

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: context.texts.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}
