import 'models.dart';

/// A user-created collection of titles, separate from the watchlist.
class CustomList {
  const CustomList({
    this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  CustomList copyWith({
    int? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CustomList(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// One title inside a custom list. [title], [posterPath] and [releaseYear]
/// are a snapshot so the list still works if the title is edited or removed
/// from the library; [entry] is the live library entry when available.
class CustomListItem {
  const CustomListItem({
    this.id,
    required this.listId,
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    this.posterPath,
    this.releaseYear,
    required this.position,
    required this.addedAt,
    this.entry,
  });

  final int? id;
  final int listId;
  final int tmdbId;
  final MediaType mediaType;
  final String title;
  final String? posterPath;
  final int? releaseYear;
  final int position;
  final DateTime addedAt;
  final LibraryEntry? entry;

  String get key => '${mediaType.key}:$tmdbId';

  String get displayTitle => entry?.title ?? title;

  String? get displayPosterPath => entry?.posterPath ?? posterPath;

  int? get displayReleaseYear => entry?.releaseYear ?? releaseYear;

  bool get isWatched => entry?.status == EntryStatus.watched;

  /// 0..1 completion for this item. TV shows count partially watched
  /// episodes, so a half-watched season contributes half progress.
  double get progress => customListItemProgress(entry);

  String get statusLabel {
    final current = entry;
    if (current == null) return 'Not in your library';
    if (current.mediaType == MediaType.tv &&
        current.status == EntryStatus.watched) {
      if (current.isWholeShowWatched) return 'Watched';
      if (current.totalEpisodeCount > 0) {
        return '${current.watchedEpisodeCount} of ${current.totalEpisodeCount} episodes';
      }
      return 'Watched';
    }
    return current.status.shortLabel;
  }

  CustomListItem copyWith({
    int? id,
    int? listId,
    int? tmdbId,
    MediaType? mediaType,
    String? title,
    String? posterPath,
    int? releaseYear,
    int? position,
    DateTime? addedAt,
    LibraryEntry? entry,
  }) {
    return CustomListItem(
      id: id ?? this.id,
      listId: listId ?? this.listId,
      tmdbId: tmdbId ?? this.tmdbId,
      mediaType: mediaType ?? this.mediaType,
      title: title ?? this.title,
      posterPath: posterPath ?? this.posterPath,
      releaseYear: releaseYear ?? this.releaseYear,
      position: position ?? this.position,
      addedAt: addedAt ?? this.addedAt,
      entry: entry ?? this.entry,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'tmdbId': tmdbId,
    'mediaType': mediaType.key,
    'title': title,
    'posterPath': posterPath,
    'releaseYear': releaseYear,
    'position': position,
    'addedAt': addedAt.toUtc().toIso8601String(),
  };

  /// Parses a list item from a backup. Returns null when the item is too
  /// malformed to be useful.
  static CustomListItem? fromBackupJson(
    Map<String, dynamic> json, {
    required int position,
    required DateTime fallbackTime,
  }) {
    int? intValue(Object? raw) {
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw.trim());
      return null;
    }

    final tmdbId = intValue(json['tmdbId']) ?? 0;
    final title = json['title']?.toString().trim() ?? '';
    if (tmdbId <= 0 || title.isEmpty) return null;
    final rawPosition = intValue(json['position']);
    return CustomListItem(
      listId: 0,
      tmdbId: tmdbId,
      mediaType: mediaTypeFromKey(json['mediaType']?.toString()),
      title: title,
      posterPath: json['posterPath']?.toString(),
      releaseYear: intValue(json['releaseYear']),
      position: rawPosition == null || rawPosition < 0 ? position : rawPosition,
      addedAt:
          DateTime.tryParse(json['addedAt']?.toString() ?? '') ?? fallbackTime,
    );
  }
}

/// A list together with its ordered items.
class CustomListWithItems {
  const CustomListWithItems({required this.list, required this.items});

  final CustomList list;
  final List<CustomListItem> items;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': list.name,
    'createdAt': list.createdAt.toUtc().toIso8601String(),
    'updatedAt': list.updatedAt.toUtc().toIso8601String(),
    'items': items.map((item) => item.toJson()).toList(),
  };

  /// Parses one list from a backup, tolerating missing or malformed items.
  static CustomListWithItems? fromBackupJson(
    Map<String, dynamic> json, {
    required DateTime fallbackTime,
  }) {
    final name = json['name']?.toString().trim() ?? '';
    if (name.isEmpty) return null;
    final createdAt =
        DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? fallbackTime;
    final updatedAt =
        DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? createdAt;
    final items = <CustomListItem>[];
    final seen = <String>{};
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is! Map) continue;
        final item = CustomListItem.fromBackupJson(
          Map<String, dynamic>.from(raw),
          position: items.length,
          fallbackTime: createdAt,
        );
        if (item == null || !seen.add(item.key)) continue;
        items.add(item);
      }
    }
    items.sort((a, b) {
      final byPosition = a.position.compareTo(b.position);
      if (byPosition != 0) return byPosition;
      return a.title.compareTo(b.title);
    });
    // Normalise positions after sorting/removing malformed entries.
    final ordered = <CustomListItem>[
      for (var i = 0; i < items.length; i++) items[i].copyWith(position: i),
    ];
    return CustomListWithItems(
      list: CustomList(name: name, createdAt: createdAt, updatedAt: updatedAt),
      items: ordered,
    );
  }
}

/// 0..1 completion of one library entry inside a list.
double customListItemProgress(LibraryEntry? entry) {
  if (entry == null || entry.status != EntryStatus.watched) return 0;
  if (entry.mediaType == MediaType.movie) return 1;
  if (entry.isWholeShowWatched) return 1;
  final total = entry.totalEpisodeCount;
  if (total <= 0) return 1;
  return (entry.watchedEpisodeCount / total).clamp(0.0, 1.0);
}

/// Live list summary with progress computed from the user's library.
class CustomListSummary {
  const CustomListSummary({required this.list, required this.items});

  final CustomList list;
  final List<CustomListItem> items;

  int get total => items.length;

  int get completedCount =>
      items.where((item) => item.progress >= 1 - 1e-9).length;

  int get startedCount => items.where((item) => item.progress > 0).length;

  double get progress {
    if (items.isEmpty) return 0;
    final sum = items.fold<double>(0, (total, item) => total + item.progress);
    return (sum / items.length).clamp(0.0, 1.0);
  }

  int get percent => (progress * 100).round();

  bool get hasPartialItems =>
      items.any((item) => item.progress > 0 && item.progress < 1);

  String get progressLabel {
    if (items.isEmpty) return 'No titles yet';
    if (completedCount == total) return 'All $total watched';
    if (hasPartialItems) {
      return '$completedCount of $total watched · $percent%';
    }
    return '$completedCount of $total watched';
  }

  List<String?> get coverPosterPaths => items
      .take(4)
      .map((item) => item.displayPosterPath)
      .toList(growable: false);
}

/// Joins raw list items with live library entries and groups them per list.
List<CustomListSummary> buildCustomListSummaries({
  required List<CustomList> lists,
  required List<CustomListItem> items,
  required Iterable<LibraryEntry> entries,
}) {
  final entriesByKey = <String, LibraryEntry>{
    for (final entry in entries) entry.key: entry,
  };
  final itemsByList = <int, List<CustomListItem>>{};
  for (final item in items) {
    final listId = item.listId;
    final resolved = entriesByKey.containsKey(item.key)
        ? item.copyWith(entry: entriesByKey[item.key])
        : item;
    itemsByList.putIfAbsent(listId, () => <CustomListItem>[]).add(resolved);
  }
  final summaries = <CustomListSummary>[];
  for (final list in lists) {
    final id = list.id;
    final listItems = id == null
        ? const <CustomListItem>[]
        : _sortedItems(itemsByList[id] ?? const <CustomListItem>[]);
    summaries.add(CustomListSummary(list: list, items: listItems));
  }
  return summaries;
}

List<CustomListItem> _sortedItems(List<CustomListItem> items) {
  final sorted = List<CustomListItem>.of(items);
  sorted.sort((a, b) {
    final byPosition = a.position.compareTo(b.position);
    if (byPosition != 0) return byPosition;
    final byAdded = a.addedAt.compareTo(b.addedAt);
    if (byAdded != 0) return byAdded;
    return (a.id ?? 0).compareTo(b.id ?? 0);
  });
  return sorted;
}
