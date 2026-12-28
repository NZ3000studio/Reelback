import 'package:drift/drift.dart';

import '../domain/custom_lists.dart';
import '../domain/models.dart';
import 'db/app_database.dart';

/// All reads and writes of the user's custom lists.
class CustomListRepository {
  CustomListRepository({required this.db, DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final AppDatabase db;
  final DateTime Function() _now;

  CustomList _fromListRow(CustomListRow row) {
    return CustomList(
      id: row.id,
      name: row.name,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  CustomListItem _fromItemRow(CustomListItemRow row) {
    return CustomListItem(
      id: row.id,
      listId: row.listId,
      tmdbId: row.tmdbId,
      mediaType: mediaTypeFromKey(row.mediaType),
      title: row.title,
      posterPath: row.posterPath,
      releaseYear: row.releaseYear,
      position: row.position,
      addedAt: row.addedAt,
    );
  }

  // ---------------------------------------------------------------------------
  // Lists
  // ---------------------------------------------------------------------------

  Stream<List<CustomList>> watchLists() {
    final query = db.select(db.customLists)
      ..orderBy(<OrderClauseGenerator<$CustomListsTable>>[
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return query.watch().map((rows) => rows.map(_fromListRow).toList());
  }

  Future<List<CustomList>> lists() async {
    final query = db.select(db.customLists)
      ..orderBy(<OrderClauseGenerator<$CustomListsTable>>[
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    final rows = await query.get();
    return rows.map(_fromListRow).toList();
  }

  Future<CustomList?> byId(int id) async {
    final row = await (db.select(
      db.customLists,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _fromListRow(row);
  }

  Future<CustomList> createList(String name) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'List name cannot be empty');
    }
    final now = _now();
    final id = await db
        .into(db.customLists)
        .insert(
          CustomListsCompanion.insert(
            name: cleanName,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return CustomList(id: id, name: cleanName, createdAt: now, updatedAt: now);
  }

  Future<void> renameList(int id, String name) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;
    await (db.update(db.customLists)..where((t) => t.id.equals(id))).write(
      CustomListsCompanion(name: Value(cleanName), updatedAt: Value(_now())),
    );
  }

  Future<void> deleteList(int id) async {
    await db.transaction(() async {
      await (db.delete(
        db.customListItems,
      )..where((t) => t.listId.equals(id))).go();
      await (db.delete(db.customLists)..where((t) => t.id.equals(id))).go();
    });
  }

  // ---------------------------------------------------------------------------
  // Items
  // ---------------------------------------------------------------------------

  Stream<List<CustomListItem>> watchItems() {
    final query = db.select(db.customListItems)
      ..orderBy(<OrderClauseGenerator<$CustomListItemsTable>>[
        (t) => OrderingTerm.asc(t.listId),
        (t) => OrderingTerm.asc(t.position),
        (t) => OrderingTerm.asc(t.addedAt),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return query.watch().map((rows) => rows.map(_fromItemRow).toList());
  }

  Future<List<CustomListItem>> items(int listId) async {
    final query = db.select(db.customListItems)
      ..where((t) => t.listId.equals(listId))
      ..orderBy(<OrderClauseGenerator<$CustomListItemsTable>>[
        (t) => OrderingTerm.asc(t.position),
        (t) => OrderingTerm.asc(t.addedAt),
        (t) => OrderingTerm.asc(t.id),
      ]);
    final rows = await query.get();
    return rows.map(_fromItemRow).toList();
  }

  Future<List<CustomListWithItems>> allWithItems() async {
    final lists = await this.lists();
    final result = <CustomListWithItems>[];
    for (final list in lists) {
      final id = list.id;
      final listItems = id == null ? const <CustomListItem>[] : await items(id);
      result.add(CustomListWithItems(list: list, items: listItems));
    }
    return result;
  }

  /// Adds a title to a list. Returns false when it is already in the list.
  Future<bool> addItem(
    int listId, {
    required int tmdbId,
    required MediaType mediaType,
    required String title,
    String? posterPath,
    int? releaseYear,
    DateTime? addedAt,
  }) async {
    return db.transaction(() async {
      final existing =
          await (db.select(db.customListItems)..where(
                (t) =>
                    t.listId.equals(listId) &
                    t.tmdbId.equals(tmdbId) &
                    t.mediaType.equals(mediaType.key),
              ))
              .getSingleOrNull();
      if (existing != null) return false;
      final existingItems = await items(listId);
      final nextPosition = existingItems.isEmpty
          ? 0
          : existingItems.last.position + 1;
      final now = addedAt ?? _now();
      await db
          .into(db.customListItems)
          .insert(
            CustomListItemsCompanion.insert(
              listId: listId,
              tmdbId: tmdbId,
              mediaType: mediaType.key,
              title: title,
              posterPath: Value(posterPath),
              releaseYear: Value(releaseYear),
              position: nextPosition,
              addedAt: now,
            ),
          );
      await _touchList(listId);
      return true;
    });
  }

  /// Adds an entry snapshot to a list. Returns false if it is already there.
  Future<bool> addEntry(int listId, LibraryEntry entry) {
    return addItem(
      listId,
      tmdbId: entry.tmdbId,
      mediaType: entry.mediaType,
      title: entry.title,
      posterPath: entry.posterPath,
      releaseYear: entry.releaseYear,
    );
  }

  Future<void> removeItem(int listId, int tmdbId, MediaType mediaType) async {
    await db.transaction(() async {
      await (db.delete(db.customListItems)..where(
            (t) =>
                t.listId.equals(listId) &
                t.tmdbId.equals(tmdbId) &
                t.mediaType.equals(mediaType.key),
          ))
          .go();
      await _touchList(listId);
    });
  }

  /// Persists a drag order for a list (index 0 = first).
  Future<void> reorderItems(
    int listId,
    List<({int tmdbId, MediaType mediaType})> ordered,
  ) async {
    await db.transaction(() async {
      for (var index = 0; index < ordered.length; index++) {
        final key = ordered[index];
        await (db.update(db.customListItems)..where(
              (t) =>
                  t.listId.equals(listId) &
                  t.tmdbId.equals(key.tmdbId) &
                  t.mediaType.equals(key.mediaType.key),
            ))
            .write(CustomListItemsCompanion(position: Value(index)));
      }
      await _touchList(listId);
    });
  }

  Future<void> _touchList(int listId) async {
    await (db.update(db.customLists)..where((t) => t.id.equals(listId))).write(
      CustomListsCompanion(updatedAt: Value(_now())),
    );
  }

  // ---------------------------------------------------------------------------
  // Backup / reset helpers
  // ---------------------------------------------------------------------------

  /// Removes every custom list and item.
  Future<void> clearAll() async {
    await db.transaction(() async {
      await db.delete(db.customListItems).go();
      await db.delete(db.customLists).go();
    });
  }

  /// Replaces every list with [lists], preserving names, timestamps, item
  /// order and item metadata from a backup.
  Future<void> replaceAll(List<CustomListWithItems> lists) async {
    await db.transaction(() async {
      await db.delete(db.customListItems).go();
      await db.delete(db.customLists).go();
      for (final incoming in lists) {
        final name = incoming.list.name.trim();
        if (name.isEmpty) continue;
        final listId = await db
            .into(db.customLists)
            .insert(
              CustomListsCompanion.insert(
                name: name,
                createdAt: incoming.list.createdAt,
                updatedAt: incoming.list.updatedAt,
              ),
            );
        var position = 0;
        for (final item in incoming.items) {
          await db
              .into(db.customListItems)
              .insert(
                CustomListItemsCompanion.insert(
                  listId: listId,
                  tmdbId: item.tmdbId,
                  mediaType: item.mediaType.key,
                  title: item.title,
                  posterPath: Value(item.posterPath),
                  releaseYear: Value(item.releaseYear),
                  position: position,
                  addedAt: item.addedAt,
                ),
              );
          position++;
        }
      }
    });
  }

  /// Inserts a list imported from a backup with its original timestamps.
  Future<CustomList> importList(CustomListWithItems incoming) async {
    return db.transaction(() async {
      final name = incoming.list.name.trim();
      final listId = await db
          .into(db.customLists)
          .insert(
            CustomListsCompanion.insert(
              name: name,
              createdAt: incoming.list.createdAt,
              updatedAt: incoming.list.updatedAt,
            ),
          );
      var position = 0;
      for (final item in incoming.items) {
        await db
            .into(db.customListItems)
            .insert(
              CustomListItemsCompanion.insert(
                listId: listId,
                tmdbId: item.tmdbId,
                mediaType: item.mediaType.key,
                title: item.title,
                posterPath: Value(item.posterPath),
                releaseYear: Value(item.releaseYear),
                position: position,
                addedAt: item.addedAt,
              ),
            );
        position++;
      }
      return CustomList(
        id: listId,
        name: name,
        createdAt: incoming.list.createdAt,
        updatedAt: incoming.list.updatedAt,
      );
    });
  }
}
