import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/custom_lists.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';

/// Minimal title information needed to add a title to custom lists.
class ListTitleDraft {
  const ListTitleDraft({
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    this.posterPath,
    this.releaseYear,
  });

  final int tmdbId;
  final MediaType mediaType;
  final String title;
  final String? posterPath;
  final int? releaseYear;

  String get key => '${mediaType.key}:$tmdbId';
}

/// Prompts for a list name. Returns the trimmed name or null when cancelled.
Future<String?> showListNameDialog(
  BuildContext context, {
  required String title,
  String initial = '',
  String confirmLabel = 'Save',
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _ListNameDialog(
      title: title,
      initial: initial,
      confirmLabel: confirmLabel,
    ),
  );
}

class _ListNameDialog extends StatefulWidget {
  const _ListNameDialog({
    required this.title,
    required this.initial,
    required this.confirmLabel,
  });

  final String title;
  final String initial;
  final String confirmLabel;

  @override
  State<_ListNameDialog> createState() => _ListNameDialogState();
}

class _ListNameDialogState extends State<_ListNameDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Give your list a name.');
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('list-name-field'),
        controller: _controller,
        autofocus: true,
        maxLength: 60,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: 'e.g. Halloween, Top 100',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('list-name-save'),
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Bottom sheet listing every custom list with a checkbox, so a title page can
/// add or remove one title from lists without leaving the page.
Future<void> showListsPickerForTitle(
  BuildContext context,
  ListTitleDraft title,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.72,
      child: _ListsPickerSheet(title: title),
    ),
  );
}

class _ListsPickerSheet extends ConsumerWidget {
  const _ListsPickerSheet({required this.title});

  final ListTitleDraft title;

  Future<void> _createList(BuildContext context, WidgetRef ref) async {
    final name = await showListNameDialog(
      context,
      title: 'New list',
      confirmLabel: 'Create',
    );
    if (name == null) return;
    final repo = ref.read(customListRepositoryProvider);
    final created = await repo.createList(name);
    final id = created.id;
    if (id == null) return;
    await repo.addItem(
      id,
      tmdbId: title.tmdbId,
      mediaType: title.mediaType,
      title: title.title,
      posterPath: title.posterPath,
      releaseYear: title.releaseYear,
    );
  }

  Future<void> _toggle(WidgetRef ref, int listId, bool contains) async {
    final repo = ref.read(customListRepositoryProvider);
    if (contains) {
      await repo.removeItem(listId, title.tmdbId, title.mediaType);
    } else {
      await repo.addItem(
        listId,
        tmdbId: title.tmdbId,
        mediaType: title.mediaType,
        title: title.title,
        posterPath: title.posterPath,
        releaseYear: title.releaseYear,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final texts = context.texts;
    final summaries = ref.watch(customListSummariesProvider);
    final items =
        ref.watch(customListItemsProvider).value ?? const <CustomListItem>[];
    final memberKeys = <String>{
      for (final item in items)
        if (item.tmdbId == title.tmdbId && item.mediaType == title.mediaType)
          '${item.listId}:${item.key}',
    };

    return Column(
      key: const Key('title-lists-sheet'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Add to list', style: texts.titleLarge),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      title.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: texts.bodySmall?.copyWith(color: tokens.muted),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                key: const Key('list-picker-new'),
                onPressed: () => _createList(context, ref),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New list'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: summaries.isEmpty
              ? EmptyState(
                  icon: Icons.playlist_add_rounded,
                  title: 'No lists yet',
                  message:
                      'Make a list for a mood, a season or a marathon — then keep adding titles to it from any title page.',
                  actionLabel: 'Create a list',
                  onAction: () => _createList(context, ref),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  itemCount: summaries.length,
                  itemBuilder: (context, index) {
                    final summary = summaries[index];
                    final listId = summary.list.id;
                    if (listId == null) return const SizedBox.shrink();
                    final contains = memberKeys.contains(
                      '$listId:${title.key}',
                    );
                    return CheckboxListTile(
                      key: Key('list-picker-toggle-$listId'),
                      value: contains,
                      controlAffinity: ListTileControlAffinity.trailing,
                      title: Text(summary.list.name),
                      subtitle: Text(
                        '${summary.total} ${summary.total == 1 ? 'title' : 'titles'} · ${summary.progressLabel}',
                      ),
                      onChanged: (_) => _toggle(ref, listId, contains),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Bottom sheet to pick titles from the library and add them to a list.
Future<void> showAddLibraryEntriesSheet(
  BuildContext context, {
  required int listId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.82,
      child: _AddLibraryEntriesSheet(listId: listId),
    ),
  );
}

class _AddLibraryEntriesSheet extends ConsumerStatefulWidget {
  const _AddLibraryEntriesSheet({required this.listId});

  final int listId;

  @override
  ConsumerState<_AddLibraryEntriesSheet> createState() =>
      _AddLibraryEntriesSheetState();
}

class _AddLibraryEntriesSheetState
    extends ConsumerState<_AddLibraryEntriesSheet> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final entries =
        ref.watch(allEntriesProvider).value ?? const <LibraryEntry>[];
    final items =
        ref.watch(customListItemsProvider).value ?? const <CustomListItem>[];
    final existingKeys = <String>{
      for (final item in items)
        if (item.listId == widget.listId) item.key,
    };
    final query = _query.trim().toLowerCase();
    final available =
        entries
            .where((entry) => !existingKeys.contains(entry.key))
            .where(
              (entry) =>
                  query.isEmpty || entry.title.toLowerCase().contains(query),
            )
            .toList()
          ..sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );

    return Column(
      key: const Key('list-add-sheet'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: Row(
            children: <Widget>[
              Expanded(child: Text('Add titles', style: texts.titleLarge)),
              TextButton(
                key: const Key('list-add-done'),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: TextField(
            key: const Key('list-add-search'),
            controller: _search,
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Search your library',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Divider(height: 1),
        Expanded(
          child: entries.isEmpty
              ? EmptyState(
                  icon: Icons.video_library_outlined,
                  title: 'Your library is empty',
                  message:
                      'Mark or want a few titles first, then come back to fill this list.',
                )
              : available.isEmpty
              ? EmptyState(
                  icon: Icons.check_circle_outline_rounded,
                  title: query.isEmpty
                      ? 'Everything is already in this list'
                      : 'No matches in your library',
                  message: query.isEmpty
                      ? 'Use Add titles again whenever your library grows.'
                      : 'Try a different title.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  itemCount: available.length,
                  itemBuilder: (context, index) {
                    final entry = available[index];
                    final subtitleParts = <String>[
                      if (entry.releaseYear != null) '${entry.releaseYear}',
                      entry.status.shortLabel,
                    ];
                    return ListTile(
                      key: Key('list-add-entry-${entry.key}'),
                      leading: SizedBox(
                        width: 40,
                        child: AspectRatio(
                          aspectRatio: 2 / 3,
                          child: PosterImage(posterPath: entry.posterPath),
                        ),
                      ),
                      title: Text(
                        entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        subtitleParts.join(' · '),
                        style: texts.bodySmall?.copyWith(color: tokens.muted),
                      ),
                      trailing: Icon(
                        Icons.add_circle_outline_rounded,
                        color: tokens.accent,
                      ),
                      onTap: () => ref
                          .read(customListRepositoryProvider)
                          .addEntry(widget.listId, entry),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
