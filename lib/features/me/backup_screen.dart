import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/backup_service.dart';
import '../../state/providers.dart';

/// Backup: Android automatic backup info, plus local JSON export and restore
/// with merge or replace.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _exporting = false;
  bool _importing = false;
  bool _parsing = false;
  String? _error;
  BackupData? _pending;
  String? _pendingFileName;
  BackupImportMode _mode = BackupImportMode.merge;
  BackupImportResult? _result;

  Future<void> _export() async {
    if (_exporting || _importing) return;
    setState(() {
      _exporting = true;
      _error = null;
    });
    try {
      final service = ref.read(backupServiceProvider);
      final json = await service.exportJson();
      final data = await service.exportData();
      final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
      await ref
          .read(appFilesProvider)
          .shareText(
            fileName: 'reelback-backup-$stamp.json',
            content: json,
            mimeType: 'application/json',
            text: 'Reelback backup · ${data.entries.length} titles · $stamp',
          );
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Backup with ${data.entries.length} ${data.entries.length == 1 ? 'title' : 'titles'} is ready to save or share.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not export your backup. Try again.';
      });
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _pickBackup() async {
    if (_exporting || _importing || _parsing) return;
    setState(() {
      _parsing = true;
      _error = null;
      _result = null;
    });
    try {
      final picked = await ref
          .read(appFilesProvider)
          .pickTextFile(
            extensions: const <String>['json'],
            dialogTitle: 'Choose a Reelback backup',
          );
      if (picked == null) {
        if (mounted) setState(() => _parsing = false);
        return;
      }
      final data = ref.read(backupServiceProvider).parseJson(picked.content);
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _pending = data;
        _pendingFileName = picked.name;
        _mode = BackupImportMode.merge;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _pending = null;
        _pendingFileName = null;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _pending = null;
        _pendingFileName = null;
        _error = 'Could not read that backup file. Try again.';
      });
    }
  }

  Future<void> _import() async {
    final data = _pending;
    if (data == null || _importing) return;
    if (_mode == BackupImportMode.replace) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Replace your library?',
        message:
            'Your current library, custom lists and saved filters on this device will be removed and replaced with the backup (${data.entries.length} ${data.entries.length == 1 ? 'title' : 'titles'}). Your profile and settings will also be replaced by the backup.',
        confirmLabel: 'Replace library',
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final service = ref.read(backupServiceProvider);
      final result = await service.importData(data, mode: _mode);
      await ref.read(appSettingsProvider.notifier).reload();
      if (!mounted) return;
      setState(() {
        _importing = false;
        _result = result;
        _pending = null;
        _pendingFileName = null;
      });
      showAppSnackBar(
        context,
        _mode == BackupImportMode.replace
            ? 'Library replaced with ${result.added} ${result.added == 1 ? 'title' : 'titles'}.'
            : 'Backup merged: ${result.added} added, ${result.updated} updated.',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _importing = false;
        _error = 'Could not import that backup. Your library was not changed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final entriesCount = ref.watch(allEntriesProvider).value?.length;
    final presetsCount = ref.watch(filterPresetsProvider).value?.length;
    final pending = _pending;
    final result = _result;

    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: <Widget>[
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.accent.withValues(alpha: 0.14),
                    borderRadius: AppRadius.rSm,
                  ),
                  child: Icon(Icons.backup_rounded, color: tokens.accent),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Your library, safe in your Google account',
                        style: texts.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Android can back up Reelback automatically, or you can save a JSON file whenever you want. Your TMDB token lives in secure storage and is never included — you’ll paste it again on a new phone.',
                        style: texts.bodySmall?.copyWith(color: tokens.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Automatic Google backup',
            subtitle: 'No setup or Reelback account needed.',
          ),
          AppCard(
            key: const Key('backup-auto-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.cloud_done_outlined,
                      color: tokens.accent,
                      size: 24,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Saved by Android to your Google account',
                            style: texts.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Reelback’s library, custom lists, profile, settings and saved filters are included in Android’s app backup. Android saves it to the Google account set in Settings → Google → Backup, usually once a day while your phone is idle and on Wi-Fi.',
                            style: texts.bodySmall?.copyWith(
                              color: tokens.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: tokens.background,
                    borderRadius: AppRadius.rSm,
                    border: Border.all(color: tokens.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'If you uninstall or switch phones',
                        style: texts.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Android keeps the latest backup and restores it automatically when you reinstall Reelback or set up a new phone with the same Google account. Only the most recent backup is kept (up to 25 MB), so changes made after the last nightly backup aren’t included. Your TMDB token isn’t backed up.',
                        style: texts.bodySmall?.copyWith(color: tokens.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Export a file',
            subtitle: 'Save or share a full copy of your Reelback data.',
          ),
          AppCard(
            key: const Key('backup-export-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  <String>[
                    entriesCount == null
                        ? 'Reads your library'
                        : '$entriesCount ${entriesCount == 1 ? 'title' : 'titles'}',
                    if (presetsCount != null)
                      '$presetsCount saved ${presetsCount == 1 ? 'filter' : 'filters'}',
                    'profile & settings',
                  ].join(' · '),
                  style: texts.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('backup-export'),
                    onPressed: _exporting || _importing ? null : _export,
                    icon: _exporting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share_rounded, size: 20),
                    label: Text(
                      _exporting ? 'Preparing backup…' : 'Export backup',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Restore a backup',
            subtitle:
                'Import a saved .json file. Nothing changes until you confirm.',
          ),
          AppCard(
            key: const Key('backup-import-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (_error != null) ...<Widget>[
                  Container(
                    key: const Key('backup-error'),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: tokens.danger.withValues(alpha: 0.12),
                      borderRadius: AppRadius.rSm,
                      border: Border.all(
                        color: tokens.danger.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.error_outline_rounded,
                          color: tokens.danger,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(_error!, style: texts.bodySmall)),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (result != null) ...<Widget>[
                  _BackupResultCard(result: result),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (pending == null) ...<Widget>[
                  Text(
                    'Pick a reelback-backup .json file to preview its contents before importing.',
                    style: texts.bodySmall?.copyWith(color: tokens.muted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('backup-pick'),
                      onPressed: _parsing || _exporting || _importing
                          ? null
                          : _pickBackup,
                      icon: const Icon(Icons.folder_open_rounded, size: 20),
                      label: Text(
                        _parsing ? 'Reading backup…' : 'Choose backup file',
                      ),
                    ),
                  ),
                ] else ...<Widget>[
                  _BackupPreview(
                    data: pending,
                    fileName: _pendingFileName,
                    mode: _mode,
                    onMode: (mode) => setState(() => _mode = mode),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: <Widget>[
                      TextButton(
                        key: const Key('backup-cancel'),
                        onPressed: _importing
                            ? null
                            : () => setState(() {
                                _pending = null;
                                _pendingFileName = null;
                                _error = null;
                              }),
                        child: const Text('Cancel'),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        key: const Key('backup-import-confirm'),
                        onPressed: _importing ? null : _import,
                        icon: _importing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                _mode == BackupImportMode.replace
                                    ? Icons.swap_horiz_rounded
                                    : Icons.merge_rounded,
                                size: 20,
                              ),
                        label: Text(
                          _importing
                              ? 'Importing…'
                              : _mode == BackupImportMode.replace
                              ? 'Replace library'
                              : 'Merge into library',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Keep your backup somewhere safe — it’s the whole memory of your movie life.',
            style: texts.bodySmall?.copyWith(color: tokens.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _BackupPreview extends StatelessWidget {
  const _BackupPreview({
    required this.data,
    required this.fileName,
    required this.mode,
    required this.onMode,
  });

  final BackupData data;
  final String? fileName;
  final BackupImportMode mode;
  final ValueChanged<BackupImportMode> onMode;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final dateFormat = DateFormat('MMM d, y');
    return Column(
      key: const Key('backup-preview'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.description_outlined, color: tokens.accent, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                fileName ?? 'Reelback backup',
                style: texts.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Exported ${dateFormat.format(data.exportedAt.toLocal())} · '
          '${data.entries.length} ${data.entries.length == 1 ? 'title' : 'titles'} · '
          '${data.presets.length} saved ${data.presets.length == 1 ? 'filter' : 'filters'} · '
          '${data.lists.length} ${data.lists.length == 1 ? 'list' : 'lists'}',
          style: texts.bodySmall?.copyWith(color: tokens.muted),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('How should it be imported?', style: texts.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            ChoiceChip(
              key: const Key('backup-mode-merge'),
              label: const Text('Merge (recommended)'),
              selected: mode == BackupImportMode.merge,
              onSelected: (_) => onMode(BackupImportMode.merge),
            ),
            ChoiceChip(
              key: const Key('backup-mode-replace'),
              label: const Text('Replace'),
              selected: mode == BackupImportMode.replace,
              onSelected: (_) => onMode(BackupImportMode.replace),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          mode == BackupImportMode.merge
              ? 'Keeps what’s on this device. Adds titles from the backup, updates ones that are newer in the backup, and skips duplicates.'
              : 'Removes your current library, custom lists and saved filters, then loads the backup exactly as it was. Your profile and settings are restored from the backup too.',
          style: texts.bodySmall?.copyWith(color: tokens.muted),
        ),
      ],
    );
  }
}

class _BackupResultCard extends StatelessWidget {
  const _BackupResultCard({required this.result});

  final BackupImportResult result;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final replace = result.mode == BackupImportMode.replace;
    return Container(
      key: const Key('backup-result'),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.success.withValues(alpha: 0.12),
        borderRadius: AppRadius.rSm,
        border: Border.all(color: tokens.success.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.check_circle_rounded, color: tokens.success, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              replace
                  ? 'Library replaced with ${result.added} ${result.added == 1 ? 'title' : 'titles'}'
                        '${result.listsReplaced > 0 ? ' and ${result.listsReplaced} custom ${result.listsReplaced == 1 ? 'list' : 'lists'}' : ''}.'
                  : 'Backup merged: ${result.added} added · ${result.updated} updated · ${result.skipped} already up to date'
                        '${result.presetsAdded > 0 ? ' · ${result.presetsAdded} saved ${result.presetsAdded == 1 ? 'filter' : 'filters'} added' : ''}'
                        '${result.listsAdded > 0 ? ' · ${result.listsAdded} custom ${result.listsAdded == 1 ? 'list' : 'lists'} added' : ''}.',
              style: texts.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
