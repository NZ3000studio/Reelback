import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/custom_lists.dart';
import '../../state/providers.dart';
import 'list_sheets.dart';

/// All custom lists ("Halloween", "Top 100", …) with progress at a glance.
class ListsScreen extends ConsumerWidget {
  const ListsScreen({super.key});

  Future<void> _createList(BuildContext context, WidgetRef ref) async {
    final name = await showListNameDialog(
      context,
      title: 'New list',
      confirmLabel: 'Create',
    );
    if (name == null) return;
    await ref.read(customListRepositoryProvider).createList(name);
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    CustomList list,
  ) async {
    final id = list.id;
    if (id == null) return;
    final name = await showListNameDialog(
      context,
      title: 'Rename list',
      initial: list.name,
      confirmLabel: 'Save',
    );
    if (name == null) return;
    await ref.read(customListRepositoryProvider).renameList(id, name);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    CustomListSummary summary,
  ) async {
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
    if (!confirmed || !context.mounted) return;
    await ref.read(customListRepositoryProvider).deleteList(id);
    if (!context.mounted) return;
    showAppSnackBar(context, 'Deleted “${summary.list.name}”');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final listsAsync = ref.watch(customListsProvider);
    final summaries = ref.watch(customListSummariesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Lists'),
        actions: <Widget>[
          IconButton(
            key: const Key('lists-create'),
            tooltip: 'New list',
            onPressed: () => _createList(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: listsAsync.hasError
          ? ErrorState(
              message: 'Could not read your lists from this device.',
              onRetry: () => ref.invalidate(customListsProvider),
            )
          : listsAsync.isLoading && summaries.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : summaries.isEmpty
          ? EmptyState(
              icon: Icons.playlist_play_rounded,
              title: 'Make your first list',
              message:
                  'Group titles however you like — a Halloween marathon, a Top 100, or films to watch with someone special. You can add titles from any title page.',
              actionLabel: 'New list',
              onAction: () => _createList(context, ref),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.xl,
              ),
              children: <Widget>[
                SectionHeader(
                  title: 'Your lists',
                  subtitle:
                      '${summaries.length} ${summaries.length == 1 ? 'list' : 'lists'} · drag titles inside a list to reorder',
                ),
                for (final summary in summaries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _ListCard(
                      summary: summary,
                      onTap: () => context.push('/lists/${summary.list.id}'),
                      onRename: () => _rename(context, ref, summary.list),
                      onDelete: () => _delete(context, ref, summary),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  key: const Key('lists-create-bottom'),
                  onPressed: () => _createList(context, ref),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AppSpacing.touch),
                  ),
                  icon: Icon(Icons.add_rounded, color: tokens.accent),
                  label: const Text('New list'),
                ),
              ],
            ),
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard({
    required this.summary,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  final CustomListSummary summary;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final firstPoster = summary.coverPosterPaths.isEmpty
        ? null
        : summary.coverPosterPaths.first;
    final id = summary.list.id ?? 0;
    return AppCard(
      key: Key('list-card-$id'),
      onTap: onTap,
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.md,
        top: AppSpacing.sm,
        bottom: AppSpacing.sm,
        end: AppSpacing.xxs,
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 54,
            height: 78,
            child: ClipRRect(
              borderRadius: AppRadius.rSm,
              child: firstPoster == null
                  ? ColoredBox(
                      color: tokens.accent.withValues(alpha: 0.14),
                      child: Icon(
                        Icons.playlist_play_rounded,
                        color: tokens.accent,
                        size: 28,
                      ),
                    )
                  : PosterImage(posterPath: firstPoster),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  summary.list.name,
                  style: texts.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${summary.total} ${summary.total == 1 ? 'title' : 'titles'} · ${summary.progressLabel}',
                  style: texts.bodySmall?.copyWith(color: tokens.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: AppRadius.rPill,
                  child: LinearProgressIndicator(
                    key: Key('list-progress-$id'),
                    value: summary.progress,
                    minHeight: 6,
                    backgroundColor: tokens.outline,
                    valueColor: AlwaysStoppedAnimation<Color>(tokens.accent),
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            key: Key('list-menu-$id'),
            tooltip: 'List options',
            onSelected: (value) {
              if (value == 'rename') onRename();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (context) => const <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'rename', child: Text('Rename')),
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('Delete list'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
