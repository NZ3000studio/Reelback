import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import 'providers.dart';

/// Key for the reactive filtered library query. Two keys are equal when they
/// produce the same SQL query, so the stream is only re-subscribed when the
/// filter, sort or direction actually changes.
class LibraryQueryKey {
  const LibraryQueryKey({
    required this.filter,
    required this.sort,
    required this.ascending,
  });

  final EntryFilter filter;
  final LibrarySort sort;
  final bool ascending;

  String get _encodedFilter => jsonEncode(filter.toJson());

  @override
  bool operator ==(Object other) {
    return other is LibraryQueryKey &&
        other.sort == sort &&
        other.ascending == ascending &&
        other._encodedFilter == _encodedFilter;
  }

  @override
  int get hashCode => Object.hash(_encodedFilter, sort, ascending);
}

/// Live watched entries for the Library, filtered and sorted in SQL.
final libraryQueryProvider =
    StreamProvider.family<List<LibraryEntry>, LibraryQueryKey>((ref, key) {
      return ref
          .watch(libraryRepositoryProvider)
          .watchQuery(
            key.filter,
            sort: key.sort,
            ascending: key.ascending,
            onlyWatched: true,
          );
    });

/// Persistent Library tab state: search text, combinable filters, sort and
/// the current multi-select set.
class LibraryBrowseState {
  const LibraryBrowseState({
    this.filter = const EntryFilter(),
    this.sort = LibrarySort.dateAdded,
    this.ascending = false,
    this.selectedIds = const <int>{},
  });

  final EntryFilter filter;
  final LibrarySort sort;
  final bool ascending;
  final Set<int> selectedIds;

  bool get selecting => selectedIds.isNotEmpty;
  bool get hasQuery => filter.query.trim().isNotEmpty;

  /// Number of active filter fields (the search text is shown separately).
  int get activeFilterCount {
    final f = filter;
    var count = 0;
    if (f.mediaType != null) count++;
    if (f.genre != null) count++;
    if (f.decade != null) count++;
    if (f.releaseYear != null) count++;
    if (f.watchedYearFrom != null || f.watchedYearTo != null) count++;
    if (f.minRating != null) count++;
    if (f.lovedOnly) count++;
    if (f.language != null) count++;
    if (f.minRuntime != null || f.maxRuntime != null) count++;
    if (f.actor != null) count++;
    if (f.director != null) count++;
    if (f.providerId != null) count++;
    return count;
  }

  bool get hasFilters => activeFilterCount > 0;
  bool get hasAnyFiltering => hasQuery || hasFilters;

  LibraryQueryKey get queryKey =>
      LibraryQueryKey(filter: filter, sort: sort, ascending: ascending);

  LibraryBrowseState copyWith({
    EntryFilter? filter,
    LibrarySort? sort,
    bool? ascending,
    Set<int>? selectedIds,
  }) {
    return LibraryBrowseState(
      filter: filter ?? this.filter,
      sort: sort ?? this.sort,
      ascending: ascending ?? this.ascending,
      selectedIds: selectedIds ?? this.selectedIds,
    );
  }
}

final libraryControllerProvider =
    NotifierProvider<LibraryController, LibraryBrowseState>(
      LibraryController.new,
    );

class LibraryController extends Notifier<LibraryBrowseState> {
  @override
  LibraryBrowseState build() => const LibraryBrowseState();

  void setQuery(String query) {
    if (state.filter.query == query) return;
    state = state.copyWith(
      filter: state.filter.copyWith(query: query),
      selectedIds: const <int>{},
    );
  }

  void setFilter(EntryFilter filter) {
    state = state.copyWith(filter: filter, selectedIds: const <int>{});
  }

  void applyPreset(EntryFilter filter) {
    state = state.copyWith(
      filter: filter.copyWith(query: ''),
      selectedIds: const <int>{},
    );
  }

  /// Removes every filter and the search text.
  void clearAll() {
    state = state.copyWith(
      filter: const EntryFilter(),
      selectedIds: const <int>{},
    );
  }

  void clearFilters() {
    final query = state.filter.query;
    state = state.copyWith(
      filter: EntryFilter(query: query),
      selectedIds: const <int>{},
    );
  }

  void clearQuery() {
    state = state.copyWith(
      filter: state.filter.copyWith(query: ''),
      selectedIds: const <int>{},
    );
  }

  void removeMediaType() =>
      _updateFilter((f) => f.copyWith(clearMediaType: true));
  void removeGenre() => _updateFilter((f) => f.copyWith(clearGenre: true));
  void removeDecade() => _updateFilter((f) => f.copyWith(clearDecade: true));
  void removeReleaseYear() =>
      _updateFilter((f) => f.copyWith(clearReleaseYear: true));
  void removeWatchedYears() => _updateFilter(
    (f) => f.copyWith(clearWatchedYearFrom: true, clearWatchedYearTo: true),
  );
  void removeRating() => _updateFilter((f) => f.copyWith(clearMinRating: true));
  void removeLoved() => _updateFilter((f) => f.copyWith(lovedOnly: false));
  void removeLanguage() =>
      _updateFilter((f) => f.copyWith(clearLanguage: true));
  void removeRuntime() => _updateFilter(
    (f) => f.copyWith(clearMinRuntime: true, clearMaxRuntime: true),
  );
  void removeActor() => _updateFilter((f) => f.copyWith(clearActor: true));
  void removeDirector() =>
      _updateFilter((f) => f.copyWith(clearDirector: true));
  void removeProvider() =>
      _updateFilter((f) => f.copyWith(clearProvider: true));

  void _updateFilter(EntryFilter Function(EntryFilter) transform) {
    state = state.copyWith(
      filter: transform(state.filter),
      selectedIds: const <int>{},
    );
  }

  void setSort(LibrarySort sort, {bool? ascending}) {
    final direction =
        ascending ??
        (sort == state.sort ? state.ascending : sort.defaultsToAscending);
    state = state.copyWith(sort: sort, ascending: direction);
  }

  void toggleDirection() {
    state = state.copyWith(ascending: !state.ascending);
  }

  // --- Multi-select ---------------------------------------------------------

  void toggleSelected(int id) {
    final next = <int>{...state.selectedIds};
    if (!next.add(id)) next.remove(id);
    state = state.copyWith(selectedIds: next);
  }

  void selectAll(Iterable<int> ids) {
    state = state.copyWith(selectedIds: ids.toSet());
  }

  void clearSelection() {
    if (state.selectedIds.isEmpty) return;
    state = state.copyWith(selectedIds: const <int>{});
  }
}
