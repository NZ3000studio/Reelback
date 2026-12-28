import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/custom_lists.dart';
import '../../state/providers.dart';
import 'list_sheets.dart';

/// One custom list: progress header, add-from-library sheet, drag reordering,
/// removal and title navigation.
class CustomListDetailScreen extends ConsumerStatefulWidget {
  const CustomListDetailScreen({super.key, required this.listId});

  final int listId;

  @override
  ConsumerState<CustomListDetailScreen> createState() =>
      _CustomListDetailScreenState();
}

class _CustomListDetailScreenState
    extends ConsumerState<CustomListDetailScreen> {
  /// Keeps the dragged order on screen until the database stream catches up.
  List<String>? _localOrder;

  List<CustomListItem> _orderedItems(CustomListSummary summary) {
    final order = _localOrder;
    if (order == null) return summary.items;
    final remaining = <String, CustomListItem>{
      for (final item in summary.items) item.key: item,
    };
    final ordered = <CustomListItem>[];
    for (final key in order) {
      final item = remaining.remove(key);
      if (item != null) ordered.add(item);
    }
    for (final item in summary.items) {
      if (remaining.containsKey(item.key)) ordered.add(item);
    }
    return ordered;
  }

  Future<void> _rename(CustomListSummary summary) async {
    final id = summary.list.id;
    if (id == null) return;
    final name = await showListNameDialog(
      context,
      title: 'Rename list',
      initial: summary.list.name,
      confirmLabel: 'Save',
    );
    if (name == null) return;
    await ref.read(customListRepositoryProvider).renameList(id, name);
  }

  Future<void> _delete(CustomListSummary summary) async {
    final id = summary.list.id;
    if (id == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete “${summary.list.name}”?',
      message:
          'This removes the list and its ${summary.total} ${summary.total == 1 ? 'title' : 'titles'} from Reelback. Your library and watchlist are not touched.',
      confirmLabel: 'Delete list',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(customListRepositoryProvider).deleteList(id);
    if (!mounted) return;
    showAppSnackBar(context, 'Deleted “${summary.list.name}”');
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/lists');
    }
  }

  Future<void> _removeItem(CustomListItem item) async {
    await ref
        .read(customListRepositoryProvider)
        .removeItem(widget.listId, item.tmdbId, item.mediaType);
    if (!mounted) return;
    setState(() {
      final order = _localOrder;
      if (order == null) return;
      _localOrder = order.where((key) => key != item.key).toList();
    });
    showAppSnackBar(context, 'Removed “${item.displayTitle}” from the list');
  }

  void _onReorder(List<CustomListItem> current, int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    final next = List<CustomListItem>.of(current);
    final moved = next.removeAt(oldIndex);
    next.insert(newIndex, moved);
    setState(() {
      _localOrder = next.map((item) => item.key).toList(growable: false);
    });
    ref
        .read(customListRepositoryProvider)
        .reorderItems(
          widget.listId,
          next
              .map((item) => (tmdbId: item.tmdbId, mediaType: item.mediaType))
              .toList(growable: false),
        );
  }

  @override
  Widget build(BuildContext context) {
    final listsAsync = ref.watch(customListsProvider);
    final summary = ref.watch(customListDetailProvider(widget.listId));

    if (summary == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('List')),
        body: listsAsync.isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(
                icon: Icons.playlist_remove_rounded,
                title: 'This list is gone',
                message:
                    'It may have been deleted on this device or replaced by a backup import.',
                actionLabel: 'Back to My Lists',
                onAction: () => context.go('/lists'),
              ),
      );
    }

    final tokens = context.tokens;
    final texts = context.texts;
    final items = _orderedItems(summary);
    final listName = summary.list.name;

    return Scaffold(
      appBar: AppBar(
        title: Text(listName, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: <Widget>[
          IconButton(
            key: const Key('list-detail-rename'),
            tooltip: 'Rename list',
            onPressed: () => _rename(summary),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            key: const Key('list-detail-delete'),
            tooltip: 'Delete list',
            onPressed: () => _delete(summary),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.md,
            ),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          summary.progressLabel,
                          key: const Key('list-detail-progress-label'),
                          style: texts.titleMedium,
                        ),
                      ),
                      Text(
                        '${summary.total} ${summary.total == 1 ? 'title' : 'titles'}',
                        style: texts.bodySmall?.copyWith(color: tokens.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: AppRadius.rPill,
                    child: LinearProgressIndicator(
                      value: summary.progress,
                      minHeight: 8,
                      backgroundColor: tokens.outline,
                      valueColor: AlwaysStoppedAnimation<Color>(tokens.accent),
                    ),
                  ),
                  if (items.length > 1) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.drag_handle_rounded,
                          size: 16,
                          color: tokens.muted,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Drag the handle to reorder your list.',
                            style: texts.bodySmall?.copyWith(
                              color: tokens.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('list-detail-add'),
                      onPressed: () => showAddLibraryEntriesSheet(
                        context,
                        listId: widget.listId,
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.touch),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add titles'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.movie_filter_outlined,
                    title: 'This list is empty',
                    message:
                        'Tap Add titles to pull something from your library, or use Add to list on any title page.',
                  )
                : ReorderableListView.builder(
                    key: const Key('list-detail-reorder'),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      AppSpacing.xl,
                    ),
                    buildDefaultDragHandles: false,
                    itemCount: items.length,
                    onReorderItem: (oldIndex, newIndex) =>
                        _onReorder(items, oldIndex, newIndex),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Padding(
                        key: ValueKey<String>('list-item-${item.key}'),
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _CustomListItemTile(
                          item: item,
                          index: index,
                          onRemove: () => _removeItem(item),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CustomListItemTile extends StatelessWidget {
  const _CustomListItemTile({
    required this.item,
    required this.index,
    required this.onRemove,
  });

  final CustomListItem item;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final year = item.displayReleaseYear;
    final subtitleParts = <String>[if (year != null) '$year', item.statusLabel];
    return AppCard(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.xs,
        top: AppSpacing.xs,
        bottom: AppSpacing.xs,
        end: AppSpacing.xs,
      ),
      onTap: () => openTitle(
        context,
        mediaType: item.mediaType,
        tmdbId: item.tmdbId,
        posterPath: item.displayPosterPath,
      ),
      child: Row(
        children: <Widget>[
          ReorderableDragStartListener(
            index: index,
            child: SizedBox(
              width: AppSpacing.touch,
              height: AppSpacing.touch,
              child: Icon(
                Icons.drag_handle_rounded,
                key: Key('list-item-drag-${item.key}'),
                color: tokens.muted,
              ),
            ),
          ),
          SizedBox(
            width: 44,
            height: 66,
            child: PosterImage(posterPath: item.displayPosterPath),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.displayTitle,
                  style: texts.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitleParts.join(' · '),
                  style: texts.bodySmall?.copyWith(
                    color: item.isWatched ? tokens.success : tokens.muted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('list-item-remove-${item.key}'),
            tooltip: 'Remove from list',
            onPressed: onRemove,
            icon: Icon(Icons.close_rounded, color: tokens.muted),
          ),
        ],
      ),
    );
  }
}
