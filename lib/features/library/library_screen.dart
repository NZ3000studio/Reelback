import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/rating.dart';
import '../../state/library_actions.dart';
import '../../state/library_controller.dart';
import '../../state/providers.dart';
import 'bulk_edit_sheet.dart';
import 'filter_sheet.dart';

/// Library tab: everything the user has watched, with poster grid / list
/// views, pinch-to-resize density, instant search, combinable filters,
/// removable active chips, saved presets, presets and multi-select bulk edit.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Map<int, Offset> _pointers = <int, Offset>{};
  double? _pinchStartDistance;
  int? _pinchStartColumns;
  int? _pinchPreview;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- Pinch density (raw pointers so scrolling keeps working) --------------

  double? _pointerDistance() {
    if (_pointers.length < 2) return null;
    final points = _pointers.values.take(2).toList(growable: false);
    return (points[0] - points[1]).distance;
  }

  int get _baseDensity =>
      _pinchPreview ?? ref.read(appSettingsProvider).value?.gridDensity ?? 3;

  void _onPointerDown(PointerDownEvent event) {
    _pointers[event.pointer] = event.position;
    if (_pointers.length == 2) {
      _pinchStartDistance = _pointerDistance();
      _pinchStartColumns = _baseDensity;
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.position;
    final start = _pinchStartDistance;
    final base = _pinchStartColumns;
    if (_pointers.length < 2 || start == null || start <= 0 || base == null) {
      return;
    }
    final distance = _pointerDistance();
    if (distance == null) return;
    final scale = distance / start;
    final columns = (base / scale).round().clamp(2, 6);
    if (columns != _pinchPreview) {
      setState(() => _pinchPreview = columns);
    }
  }

  void _onPointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.length < 2) {
      _pinchStartDistance = null;
      _pinchStartColumns = null;
      final target = _pinchPreview;
      if (target != null) {
        unawaited(_commitDensity(target));
      }
    } else if (_pointers.length == 2) {
      _pinchStartDistance = _pointerDistance();
      _pinchStartColumns = _baseDensity;
    }
  }

  Future<void> _commitDensity(int target) async {
    final current = ref.read(appSettingsProvider).value?.gridDensity ?? 3;
    if (target != current) {
      await ref.read(appSettingsProvider.notifier).setGridDensity(target);
    }
    if (mounted) {
      setState(() => _pinchPreview = null);
    }
  }

  // --- Actions ----------------------------------------------------------------

  Future<void> _openFilters(EntryFilter initial, LibraryFacets facets) {
    return showLibraryFilterSheet(context, initial: initial, facets: facets);
  }

  Future<void> _openSort() {
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) => const _SortSheet(),
    );
  }

  Future<void> _savePreset() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _SavePresetDialog(),
    );
    if (!mounted || name == null || name.isEmpty) return;
    final filter = ref
        .read(libraryControllerProvider)
        .filter
        .copyWith(query: '');
    await ref
        .read(libraryRepositoryProvider)
        .savePreset(name: name, filter: filter);
    if (!mounted) return;
    showAppSnackBar(context, 'Saved preset “$name”');
  }

  Future<void> _applyBulk(
    BulkEditResult result,
    List<LibraryEntry> entries,
  ) async {
    final actions = ref.read(libraryActionsProvider);
    final profile =
        ref.read(appSettingsProvider).value?.profile ?? const UserProfile();
    final now = DateTime.now();
    var changed = 0;
    for (final entry in entries) {
      var updated = entry.copyWith(updatedAt: now);
      var statusChanged = false;
      if (result.status != null && result.status != entry.status) {
        updated = updated.copyWith(status: result.status);
        statusChanged = true;
      }
      if (result.loved != null) {
        updated = updated.copyWith(loved: result.loved);
      }
      if (result.clearRating) {
        updated = updated.copyWith(clearRating: true);
      } else if (result.rating != null) {
        updated = updated.copyWith(rating: result.rating);
      }
      if (result.clearWatchDate) {
        updated = updated.copyWith(clearWatchDate: true);
      } else if (result.watchYear != null) {
        final year = result.watchYear!;
        final age = profile.birthYear == null
            ? null
            : year - profile.birthYear!;
        updated = updated.copyWith(
          watchYear: year,
          watchAge: age,
          clearWatchDate: false,
        );
      }
      if (statusChanged) {
        await actions.updateEntryAndLearn(updated);
      } else {
        await actions.updateEntry(updated);
      }
      changed++;
    }
    ref.read(libraryControllerProvider.notifier).clearSelection();
    if (!mounted) return;
    showAppSnackBar(
      context,
      'Updated $changed ${changed == 1 ? 'title' : 'titles'}',
    );
  }

  Future<void> _deleteSelected(List<LibraryEntry> entries) async {
    final count = entries.length;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete $count ${count == 1 ? 'title' : 'titles'}?',
      message: 'They will be removed from your library. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final actions = ref.read(libraryActionsProvider);
    for (final entry in entries) {
      await actions.deleteEntry(entry);
    }
    ref.read(libraryControllerProvider.notifier).clearSelection();
    if (!mounted) return;
    showAppSnackBar(
      context,
      'Deleted $count ${count == 1 ? 'title' : 'titles'}',
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<LibraryBrowseState>(libraryControllerProvider, (previous, next) {
      if (_searchController.text != next.filter.query) {
        final query = next.filter.query;
        _searchController.value = TextEditingValue(
          text: query,
          selection: TextSelection.collapsed(offset: query.length),
        );
      }
    });

    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final browse = ref.watch(libraryControllerProvider);
    final controller = ref.read(libraryControllerProvider.notifier);
    final presets =
        ref.watch(filterPresetsProvider).value ?? const <FilterPreset>[];
    final facets = ref.watch(libraryFacetsProvider).value;
    final queryAsync = ref.watch(libraryQueryProvider(browse.queryKey));
    final entries = queryAsync.value;
    final allEntries = ref.watch(allEntriesProvider).value;
    final totalWatched =
        allEntries
            ?.where((entry) => entry.status == EntryStatus.watched)
            .length ??
        entries?.length ??
        0;
    final effectiveDensity = (_pinchPreview ?? settings.gridDensity).clamp(
      2,
      6,
    );
    final tokens = context.tokens;

    final countLabel = entries == null
        ? 'Loading…'
        : browse.hasAnyFiltering
        ? '${entries.length} of $totalWatched ${totalWatched == 1 ? 'title' : 'titles'}'
        : '${entries.length} ${entries.length == 1 ? 'title' : 'titles'} watched';

    return Scaffold(
      appBar: _buildAppBar(
        context,
        browse,
        entries ?? const <LibraryEntry>[],
        settings,
        controller,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.xs,
              AppSpacing.page,
              AppSpacing.xs,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: SizedBox(
                    height: AppSpacing.touch,
                    child: TextField(
                      key: const Key('library-search'),
                      controller: _searchController,
                      onChanged: controller.setQuery,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search your library',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: browse.hasQuery
                            ? IconButton(
                                key: const Key('library-search-clear'),
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: controller.clearQuery,
                              )
                            : null,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Badge.count(
                  count: browse.activeFilterCount,
                  isLabelVisible: browse.hasFilters,
                  backgroundColor: tokens.accent,
                  textColor: AppColors.emberInk,
                  child: IconButton.filledTonal(
                    key: const Key('library-filter'),
                    tooltip: 'Filters',
                    onPressed: () => _openFilters(
                      browse.filter,
                      facets ?? const LibraryFacets(),
                    ),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
                const SizedBox(width: AppSpacing.xxs),
                IconButton(
                  key: const Key('library-sort'),
                  tooltip: 'Sort',
                  onPressed: _openSort,
                  icon: const Icon(Icons.swap_vert_rounded),
                ),
              ],
            ),
          ),
          if (browse.hasFilters)
            _buildActiveChipsRow(context, browse, controller),
          if (presets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: Row(
                  children: <Widget>[
                    for (final preset in presets)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: AppSpacing.sm,
                        ),
                        child: ActionChip(
                          key: Key('preset-${preset.id}'),
                          avatar: Icon(
                            Icons.bookmark_rounded,
                            size: 16,
                            color: tokens.accent,
                          ),
                          label: Text(preset.name),
                          onPressed: () =>
                              controller.applyPreset(preset.filter),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.xs,
              AppSpacing.page,
              AppSpacing.xs,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    countLabel,
                    key: const Key('library-count'),
                    style: context.texts.bodySmall?.copyWith(
                      color: tokens.muted,
                    ),
                  ),
                ),
                if (!settings.listView && (entries?.isNotEmpty ?? false))
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.pinch_rounded, size: 14, color: tokens.muted),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(
                        'Pinch to resize',
                        style: context.texts.labelSmall?.copyWith(
                          color: tokens.muted,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Expanded(
            child: _buildContent(
              context,
              queryAsync,
              entries,
              browse,
              settings,
              effectiveDensity,
              controller,
            ),
          ),
        ],
      ),
      bottomNavigationBar: browse.selecting
          ? _buildSelectionBar(
              context,
              browse,
              entries ?? const <LibraryEntry>[],
            )
          : null,
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    LibraryBrowseState browse,
    List<LibraryEntry> entries,
    AppSettings settings,
    LibraryController controller,
  ) {
    if (browse.selecting) {
      final selectable = entries
          .map((entry) => entry.id)
          .whereType<int>()
          .toList(growable: false);
      final allSelected =
          selectable.isNotEmpty &&
          selectable.every(browse.selectedIds.contains);
      return AppBar(
        leading: IconButton(
          key: const Key('library-clear-selection'),
          tooltip: 'Cancel selection',
          icon: const Icon(Icons.close_rounded),
          onPressed: controller.clearSelection,
        ),
        title: Text('${browse.selectedIds.length} selected'),
        actions: <Widget>[
          if (selectable.isNotEmpty)
            TextButton(
              key: const Key('library-select-all'),
              onPressed: () {
                if (allSelected) {
                  controller.clearSelection();
                } else {
                  controller.selectAll(selectable);
                }
              },
              child: Text(allSelected ? 'None' : 'All'),
            ),
          const SizedBox(width: AppSpacing.sm),
        ],
      );
    }
    return AppBar(
      title: const Text('Library'),
      actions: <Widget>[
        IconButton(
          key: const Key('library-view-toggle'),
          tooltip: settings.listView ? 'Show as grid' : 'Show as list',
          icon: Icon(
            settings.listView
                ? Icons.grid_view_rounded
                : Icons.view_list_rounded,
          ),
          onPressed: () => ref
              .read(appSettingsProvider.notifier)
              .setListView(!settings.listView),
        ),
        IconButton(
          key: const Key('library-add'),
          tooltip: 'Add a title',
          icon: const Icon(Icons.add_rounded),
          onPressed: () => context.push('/search'),
        ),
        const SizedBox(width: AppSpacing.xs),
      ],
    );
  }

  Widget _buildActiveChipsRow(
    BuildContext context,
    LibraryBrowseState browse,
    LibraryController controller,
  ) {
    final f = browse.filter;
    final chips = <Widget>[];

    void add(String field, String label, VoidCallback onRemove) {
      chips.add(
        InputChip(
          key: Key('active-chip-$field'),
          label: Text(label),
          onDeleted: onRemove,
          deleteIcon: const Icon(Icons.close_rounded, size: 16),
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    if (f.mediaType != null) {
      add('type', f.mediaType!.pluralLabel, controller.removeMediaType);
    }
    if (f.genre != null) {
      add('genre', f.genre!, controller.removeGenre);
    }
    if (f.decade != null) {
      add('decade', '${f.decade}s', controller.removeDecade);
    }
    if (f.releaseYear != null) {
      add(
        'release-year',
        'Released ${f.releaseYear}',
        controller.removeReleaseYear,
      );
    }
    if (f.watchedYearFrom != null || f.watchedYearTo != null) {
      final from = f.watchedYearFrom;
      final to = f.watchedYearTo;
      final label = from != null && to != null
          ? 'Watched $from–$to'
          : from != null
          ? 'Watched since $from'
          : 'Watched by $to';
      add('watched', label, controller.removeWatchedYears);
    }
    if (f.minRating != null) {
      add(
        'rating',
        '${ratingToScore(f.minRating!)}/10+',
        controller.removeRating,
      );
    }
    if (f.lovedOnly) {
      add('loved', 'Loved', controller.removeLoved);
    }
    if (f.language != null) {
      add('language', languageName(f.language), controller.removeLanguage);
    }
    if (f.minRuntime != null || f.maxRuntime != null) {
      final min = f.minRuntime;
      final max = f.maxRuntime;
      final label = min != null && max != null
          ? '$min–$max min'
          : min != null
          ? '$min+ min'
          : 'Under $max min';
      add('runtime', label, controller.removeRuntime);
    }
    if (f.actor != null) {
      add('actor', 'With ${f.actor}', controller.removeActor);
    }
    if (f.director != null) {
      add('director', 'Directed by ${f.director}', controller.removeDirector);
    }
    if (f.providerId != null) {
      add(
        'provider',
        'On ${f.providerName ?? 'streaming service'}',
        controller.removeProvider,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          ...chips,
          TextButton(
            key: const Key('library-clear-filters'),
            onPressed: controller.clearFilters,
            child: const Text('Clear all'),
          ),
          TextButton.icon(
            key: const Key('library-save-preset'),
            onPressed: _savePreset,
            icon: const Icon(Icons.bookmark_add_outlined, size: 18),
            label: const Text('Save preset'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AsyncValue<List<LibraryEntry>> queryAsync,
    List<LibraryEntry>? entries,
    LibraryBrowseState browse,
    AppSettings settings,
    int density,
    LibraryController controller,
  ) {
    if (queryAsync.hasError && entries == null) {
      return ErrorState(
        message: 'Could not read your library from this device.',
        onRetry: () => ref.invalidate(libraryQueryProvider(browse.queryKey)),
      );
    }
    if (entries == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (entries.isEmpty) {
      if (browse.hasAnyFiltering) {
        return EmptyState(
          icon: Icons.filter_alt_off_rounded,
          title: 'No titles match',
          message:
              'Try a different search or remove one of your active filters.',
          actionLabel: 'Clear filters',
          onAction: controller.clearAll,
        );
      }
      return EmptyState(
        icon: Icons.video_library_outlined,
        title: 'Your library is empty',
        message:
            'Search TMDB for something you have watched and mark it. Your ratings, notes and dates stay on this phone.',
        actionLabel: 'Add a title',
        onAction: () => context.push('/search'),
      );
    }
    if (settings.listView) {
      return ListView.separated(
        key: const Key('library-list'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        itemCount: entries.length,
        separatorBuilder: (context, index) =>
            const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final entry = entries[index];
          final selected =
              entry.id != null && browse.selectedIds.contains(entry.id);
          return _ListEntryRow(
            entry: entry,
            selecting: browse.selecting,
            selected: selected,
            onTap: () => _onEntryTap(entry, browse, controller),
            onLongPress: () => _onEntryLongPress(entry, controller),
          );
        },
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = AppSpacing.sm;
        final usable = constraints.maxWidth - AppSpacing.page * 2;
        final tileWidth = (usable - spacing * (density - 1)) / density;
        final tileHeight = tileWidth * 1.5 + 74;
        final ratio = tileWidth / tileHeight;
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerEnd,
          onPointerCancel: _onPointerEnd,
          child: GridView.builder(
            key: const Key('library-grid'),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.xs,
              AppSpacing.page,
              AppSpacing.xl,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: density,
              crossAxisSpacing: spacing,
              mainAxisSpacing: AppSpacing.md,
              childAspectRatio: ratio,
            ),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              final selected =
                  entry.id != null && browse.selectedIds.contains(entry.id);
              return _GridEntryTile(
                entry: entry,
                selecting: browse.selecting,
                selected: selected,
                onTap: () => _onEntryTap(entry, browse, controller),
                onLongPress: () => _onEntryLongPress(entry, controller),
              );
            },
          ),
        );
      },
    );
  }

  void _onEntryTap(
    LibraryEntry entry,
    LibraryBrowseState browse,
    LibraryController controller,
  ) {
    if (browse.selecting) {
      final id = entry.id;
      if (id != null) controller.toggleSelected(id);
      return;
    }
    openTitle(
      context,
      mediaType: entry.mediaType,
      tmdbId: entry.tmdbId,
      posterPath: entry.posterPath,
    );
  }

  void _onEntryLongPress(LibraryEntry entry, LibraryController controller) {
    final id = entry.id;
    if (id == null) return;
    HapticFeedback.mediumImpact();
    controller.toggleSelected(id);
  }

  Widget _buildSelectionBar(
    BuildContext context,
    LibraryBrowseState browse,
    List<LibraryEntry> entries,
  ) {
    final tokens = context.tokens;
    final selectedEntries = entries
        .where(
          (entry) => entry.id != null && browse.selectedIds.contains(entry.id),
        )
        .toList(growable: false);
    return Material(
      color: tokens.surfaceRaised,
      child: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.outline)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.page,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.tonalIcon(
                    key: const Key('selection-edit'),
                    onPressed: selectedEntries.isEmpty
                        ? null
                        : () async {
                            final result = await showBulkEditSheet(
                              context,
                              count: selectedEntries.length,
                            );
                            if (result == null || !result.hasChanges) return;
                            await _applyBulk(result, selectedEntries);
                          },
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('selection-delete'),
                    onPressed: selectedEntries.isEmpty
                        ? null
                        : () => _deleteSelected(selectedEntries),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.danger,
                      side: BorderSide(
                        color: tokens.danger.withValues(alpha: 0.6),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GridEntryTile extends StatelessWidget {
  const _GridEntryTile({
    required this.entry,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final LibraryEntry entry;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final subtitle = <String>[
      if (entry.releaseYear != null) '${entry.releaseYear}',
      entry.mediaType.label,
    ].join(' · ');
    final heroTag = 'poster-${entry.mediaType.key}-${entry.tmdbId}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('library-tile-${entry.key}'),
        borderRadius: AppRadius.rMd,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Hero(
                    tag: heroTag,
                    child: PosterImage(posterPath: entry.posterPath),
                  ),
                  if (entry.rating != null)
                    Positioned(
                      top: AppSpacing.xs,
                      right: AppSpacing.xs,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs + 1,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.68),
                          borderRadius: AppRadius.rPill,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.star_rounded,
                              size: 12,
                              color: AppColors.star,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              formatRatingScore(entry.rating!),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (entry.loved)
                    Positioned(
                      bottom: AppSpacing.xs,
                      left: AppSpacing.xs,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.favorite_rounded,
                          size: 12,
                          color: tokens.accent,
                        ),
                      ),
                    ),
                  if (selected)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.rMd,
                          border: Border.all(color: tokens.accent, width: 2.5),
                          color: tokens.accent.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                  if (selecting)
                    Positioned(
                      top: AppSpacing.xs,
                      left: AppSpacing.xs,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: selected
                              ? tokens.accent
                              : Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? tokens.accent : Colors.white70,
                            width: 1.5,
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: AppColors.emberInk,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              entry.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: texts.titleSmall,
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: texts.bodySmall?.copyWith(color: tokens.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListEntryRow extends StatelessWidget {
  const _ListEntryRow({
    required this.entry,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final LibraryEntry entry;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final metaParts = <String>[
      if (entry.releaseYear != null) '${entry.releaseYear}',
      entry.mediaType.label,
      if (entry.mediaType == MediaType.movie && entry.runtime != null)
        formatRuntime(entry.runtime)
      else if (entry.mediaType == MediaType.tv)
        entry.isWholeShowWatched
            ? 'Whole show'
            : entry.watchedEpisodes != null || entry.progressSeason != null
            ? '${entry.watchedEpisodeCount}/${entry.totalEpisodeCount} episodes'
            : '${entry.watchedSeasons?.length ?? 0} seasons',
      if (entry.watchYear != null) 'Watched ${entry.watchYear}',
    ];
    final heroTag = 'poster-${entry.mediaType.key}-${entry.tmdbId}';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: onTap,
      onLongPress: onLongPress,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 54,
            height: 81,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                Hero(
                  tag: heroTag,
                  child: PosterImage(posterPath: entry.posterPath),
                ),
                if (selected)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.rSm,
                      border: Border.all(color: tokens.accent, width: 2.5),
                    ),
                  ),
                if (selecting)
                  Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: selected
                              ? tokens.accent
                              : Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? tokens.accent : Colors.white70,
                            width: 1.5,
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: AppColors.emberInk,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: texts.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  metaParts.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: texts.bodySmall?.copyWith(color: tokens.muted),
                ),
                if (entry.rating != null || entry.loved) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: <Widget>[
                      if (entry.rating != null) ...<Widget>[
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppColors.star,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          formatRatingScore(entry.rating!),
                          style: texts.labelMedium?.copyWith(
                            color: tokens.star,
                          ),
                        ),
                      ],
                      if (entry.loved) ...<Widget>[
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          Icons.favorite_rounded,
                          size: 16,
                          color: tokens.accent,
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (selecting)
            Checkbox(value: selected, onChanged: (_) => onTap())
          else
            Icon(Icons.chevron_right_rounded, color: tokens.muted),
        ],
      ),
    );
  }
}

class _SortSheet extends ConsumerWidget {
  const _SortSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browse = ref.watch(libraryControllerProvider);
    final controller = ref.read(libraryControllerProvider.notifier);
    final tokens = context.tokens;
    final texts = context.texts;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: Text('Sort by', style: texts.titleLarge)),
                TextButton.icon(
                  key: const Key('sort-direction'),
                  onPressed: controller.toggleDirection,
                  icon: Icon(
                    browse.ascending
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 18,
                  ),
                  label: Text(browse.ascending ? 'Ascending' : 'Descending'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final sort in LibrarySort.values)
              ListTile(
                key: Key('sort-${sort.name}'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  browse.sort == sort
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: browse.sort == sort ? tokens.accent : tokens.muted,
                ),
                title: Text(sort.label),
                onTap: () {
                  controller.setSort(sort);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SavePresetDialog extends StatefulWidget {
  const _SavePresetDialog();

  @override
  State<_SavePresetDialog> createState() => _SavePresetDialogState();
}

class _SavePresetDialogState extends State<_SavePresetDialog> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) return;
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Save filter preset'),
      content: TextField(
        key: const Key('preset-name'),
        controller: _nameController,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Preset name',
          hintText: 'e.g. Sci-fi favourites',
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _submit(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('preset-save'),
          onPressed: _nameController.text.trim().isEmpty ? null : _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
