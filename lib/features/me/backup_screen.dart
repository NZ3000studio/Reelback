import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/backup_service.dart';
import '../../data/drive/drive_client.dart';
import '../../data/drive/drive_prefs.dart';
import '../../state/drive_backup.dart';
import '../../state/providers.dart';

/// Backup: save/restore through the user's Google Drive plus local JSON
/// export and import with merge or replace.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  final TextEditingController _clientIdController = TextEditingController();
  final GlobalKey _importKey = GlobalKey();

  bool _exporting = false;
  bool _importing = false;
  bool _parsing = false;
  String? _error;
  BackupData? _pending;
  String? _pendingFileName;
  bool _pendingFromDrive = false;
  DriveBackupFile? _pendingDriveFile;
  BackupImportMode _mode = BackupImportMode.merge;
  BackupImportResult? _result;

  String? _driveOperation;
  String? _driveError;
  bool _editingClientId = false;
  bool _refreshedOnOpen = false;

  @override
  void dispose() {
    _clientIdController.dispose();
    super.dispose();
  }

  String _driveMessage(Object error) {
    if (error is DriveException) return error.message;
    if (error is FormatException) return error.message;
    return 'Something went wrong with Google Drive. Try again.';
  }

  Future<void> _runDriveOperation(
    String operation,
    Future<void> Function() body,
  ) async {
    if (_driveOperation != null) return;
    setState(() {
      _driveOperation = operation;
      _driveError = null;
    });
    try {
      await body();
    } on DriveException catch (e) {
      if (!mounted) return;
      if (e.isCanceled) {
        showAppSnackBar(context, e.message);
      } else {
        setState(() => _driveError = e.message);
      }
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => _driveError = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _driveError = _driveMessage(e));
    } finally {
      if (mounted) setState(() => _driveOperation = null);
    }
  }

  void _scheduleRemoteRefresh(DriveBackupState? drive) {
    if (_refreshedOnOpen || drive == null) return;
    if (!drive.connected || !drive.configured) return;
    _refreshedOnOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        _runDriveOperation('refresh', () async {
          await ref.read(driveBackupProvider.notifier).refreshRemoteInfo();
        }),
      );
    });
  }

  Future<void> _connect() {
    return _runDriveOperation('connect', () async {
      final notifier = ref.read(driveBackupProvider.notifier);
      final account = await notifier.connect();
      _refreshedOnOpen = true;
      var remoteCheckFailed = false;
      try {
        await notifier.refreshRemoteInfo(interactive: true);
      } on DriveException catch (e) {
        if (e.isAuthRequired) rethrow;
        remoteCheckFailed = true;
        if (mounted) setState(() => _driveError = e.message);
      }
      if (!mounted) return;
      final drive = ref.read(driveBackupProvider).value;
      final message = remoteCheckFailed
          ? 'Connected to Google Drive as ${account.email}.'
          : drive?.remoteIsNewer == true
          ? 'Connected as ${account.email}. Found an existing backup in Google Drive.'
          : 'Connected to Google Drive as ${account.email}.';
      showAppSnackBar(context, message);
    });
  }

  Future<void> _saveClientId() async {
    final id = _clientIdController.text.trim();
    if (id.isEmpty) {
      setState(
        () => _driveError = 'Paste your Google OAuth Web Client ID first.',
      );
      return;
    }
    await _runDriveOperation('client', () async {
      await ref.read(driveBackupProvider.notifier).saveClientId(id);
      if (!mounted) return;
      setState(() {
        _editingClientId = false;
        _driveError = null;
      });
      showAppSnackBar(
        context,
        'Google Drive setup saved. Tap Connect Google Drive.',
      );
    });
  }

  Future<void> _backupNow() async {
    final drive = ref.read(driveBackupProvider).value;
    if (drive == null) return;
    final entries =
        ref.read(allEntriesProvider).value ??
        (await ref.read(libraryRepositoryProvider).all());
    if (!mounted) return;
    if (drive.remoteIsNewer || entries.isEmpty) {
      final remote = drive.remoteFile;
      final String message;
      if (entries.isEmpty && remote != null) {
        message =
            'Your library is empty. Backing up now will replace the backup in Google Drive from ${DateFormat('MMM d, y').format(remote.modifiedTime.toLocal())} with an empty library.';
      } else if (entries.isEmpty) {
        message =
            'Your library is empty. Back up an empty library to Google Drive anyway?';
      } else {
        message =
            'Google Drive already has a backup from ${DateFormat('MMM d, y').format(remote!.modifiedTime.toLocal())}. Backing up now will replace it with this device’s library (${entries.length} ${entries.length == 1 ? 'title' : 'titles'}).';
      }
      final confirmed = await showConfirmDialog(
        context,
        title: 'Replace the Drive backup?',
        message: message,
        confirmLabel: 'Replace backup',
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }
    await _runDriveOperation('backup', () async {
      final notifier = ref.read(driveBackupProvider.notifier);
      await notifier.backupNow(interactive: true);
      if (!mounted) return;
      final count =
          ref.read(driveBackupProvider).value?.lastBackupTitleCount ??
          entries.length;
      showAppSnackBar(
        context,
        'Backed up $count ${count == 1 ? 'title' : 'titles'} to Google Drive.',
      );
    });
  }

  Future<void> _restoreFromDrive() {
    return _runDriveOperation('restore', () async {
      final result = await ref
          .read(driveBackupProvider.notifier)
          .restoreFromDrive();
      if (!mounted) return;
      setState(() {
        _pending = result.data;
        _pendingFileName = 'reelback-backup.json · Google Drive';
        _pendingFromDrive = true;
        _pendingDriveFile = result.file;
        _mode = BackupImportMode.merge;
        _error = null;
        _result = null;
      });
      showAppSnackBar(
        context,
        'Backup loaded from Google Drive. Review and confirm below.',
      );
      final importContext = _importKey.currentContext;
      if (importContext != null && importContext.mounted) {
        await Scrollable.ensureVisible(
          importContext,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _disconnect() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Disconnect Google Drive?',
      message:
          'Reelback will forget the Google account on this device and stop automatic backups. Your backup file stays in your Google Drive.',
      confirmLabel: 'Disconnect',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _runDriveOperation('disconnect', () async {
      await ref.read(driveBackupProvider.notifier).disconnect();
      if (!mounted) return;
      setState(() {
        _editingClientId = false;
        _refreshedOnOpen = false;
      });
      showAppSnackBar(context, 'Google Drive disconnected.');
    });
  }

  Future<void> _setAutoBackup(bool value) {
    return _runDriveOperation('auto', () async {
      await ref.read(driveBackupProvider.notifier).setAutoBackup(value);
    });
  }

  Future<void> _openCloudConsole() async {
    final uri = Uri.parse(
      'https://console.cloud.google.com/apis/library/drive.googleapis.com',
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _driveError =
            'Couldn’t open the browser. Visit console.cloud.google.com on any device.';
      });
    }
  }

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
        _pendingFromDrive = false;
        _pendingDriveFile = null;
        _mode = BackupImportMode.merge;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _pending = null;
        _pendingFileName = null;
        _pendingFromDrive = false;
        _pendingDriveFile = null;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _pending = null;
        _pendingFileName = null;
        _pendingFromDrive = false;
        _pendingDriveFile = null;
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
            'Your current library and saved filters on this device will be removed and replaced with the backup (${data.entries.length} ${data.entries.length == 1 ? 'title' : 'titles'}). Your profile and settings will also be replaced by the backup.',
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
      if (_pendingFromDrive && _pendingDriveFile != null) {
        await ref
            .read(driveBackupProvider.notifier)
            .markRestored(
              file: _pendingDriveFile!,
              titleCount: data.entries.length,
            );
      }
      await ref.read(appSettingsProvider.notifier).reload();
      if (!mounted) return;
      setState(() {
        _importing = false;
        _result = result;
        _pending = null;
        _pendingFileName = null;
        _pendingFromDrive = false;
        _pendingDriveFile = null;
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

  String _formatBytes(int? bytes) {
    if (bytes == null) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      final kb = bytes / 1024;
      return '${kb.toStringAsFixed(kb < 10 ? 1 : 0)} KB';
    }
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final entriesCount = ref.watch(allEntriesProvider).value?.length;
    final presetsCount = ref.watch(filterPresetsProvider).value?.length;
    final driveAsync = ref.watch(driveBackupProvider);
    final drive = driveAsync.value;
    _scheduleRemoteRefresh(drive);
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
                        'Your library, safe in your Drive',
                        style: texts.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'A backup holds your library, profile, settings and saved filters. Save it automatically to Google Drive or export a JSON file. Your TMDB token lives in secure storage and is never included — you’ll paste it again on a new phone.',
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
            title: 'Google Drive',
            subtitle:
                'Keep the latest backup in a Reelback folder in your Drive.',
          ),
          _buildDriveCard(
            context,
            driveAsync: driveAsync,
            drive: drive,
            tokens: tokens,
            texts: texts,
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Export a file',
            subtitle: 'Save or share a local copy of your Reelback data.',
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
          SectionHeader(
            key: _importKey,
            title: 'Restore a backup',
            subtitle:
                'Restore from Google Drive or a local .json file. Nothing changes until you confirm.',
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
                                _pendingFromDrive = false;
                                _pendingDriveFile = null;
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

  Widget _buildDriveCard(
    BuildContext context, {
    required AsyncValue<DriveBackupState> driveAsync,
    required DriveBackupState? drive,
    required ReelbackTokens tokens,
    required TextTheme texts,
  }) {
    final busy = _driveOperation != null;
    final operation = _driveOperation;

    Widget progress() => const SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(strokeWidth: 2),
    );

    return AppCard(
      key: const Key('drive-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.14),
                  borderRadius: AppRadius.rSm,
                ),
                child: Icon(
                  drive?.connected == true
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_outlined,
                  color: tokens.accent,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Backup to Google Drive', style: texts.titleMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Stored in a Reelback folder in your own Drive. Reelback can only see files it creates there — never the rest of your Drive.',
                      style: texts.bodySmall?.copyWith(color: tokens.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_driveError != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Container(
              key: const Key('drive-error'),
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: tokens.danger.withValues(alpha: 0.12),
                borderRadius: AppRadius.rSm,
                border: Border.all(color: tokens.danger.withValues(alpha: 0.4)),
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
                  Expanded(child: Text(_driveError!, style: texts.bodySmall)),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (drive == null && driveAsync.hasError)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Could not load your Google Drive settings.',
                  style: texts.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                OutlinedButton(
                  key: const Key('drive-retry'),
                  onPressed: () => ref.invalidate(driveBackupProvider),
                  child: const Text('Try again'),
                ),
              ],
            )
          else if (drive == null)
            Row(
              children: <Widget>[
                progress(),
                const SizedBox(width: AppSpacing.sm),
                Text('Checking Google Drive…', style: texts.bodySmall),
              ],
            )
          else if (!drive.configured)
            _buildDriveSetup(context, texts, busy)
          else if (!drive.connected)
            _buildDriveConnect(context, drive, texts, busy, progress)
          else
            _buildDriveConnected(
              context,
              drive,
              tokens,
              texts,
              busy,
              operation,
              progress,
            ),
        ],
      ),
    );
  }

  Widget _buildDriveSetup(BuildContext context, TextTheme texts, bool busy) {
    return Column(
      key: const Key('drive-setup'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('One-time setup', style: texts.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Google Drive needs a free OAuth client ID from your own Google Cloud project:\n'
          '1. Open Google Cloud Console, create or pick a project, and enable the Google Drive API.\n'
          '2. Configure the OAuth consent screen (External) and add your Google account as a test user.\n'
          '3. Create a Web application OAuth client ID, then paste it below.\n'
          '4. Also create an Android OAuth client ID for package com.reelback.app with SHA-1 BE:CB:AB:10:7A:33:FB:57:E5:42:D1:24:32:FD:91:99:6B:6A:25:29.',
          style: texts.bodySmall?.copyWith(color: context.tokens.muted),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          key: const Key('drive-client-id'),
          controller: _clientIdController,
          enabled: !busy,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: 'Web OAuth client ID',
            hintText: 'xxxxxxxx.apps.googleusercontent.com',
            prefixIcon: Icon(Icons.key_rounded),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'The client ID is public and is only stored on this device. No client secret is needed.',
          style: texts.bodySmall?.copyWith(color: context.tokens.muted),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('drive-client-id-save'),
            onPressed: busy ? null : _saveClientId,
            icon: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_rounded, size: 20),
            label: const Text('Save client ID'),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('drive-open-console'),
            onPressed: busy ? null : _openCloudConsole,
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Open Google Cloud Console'),
          ),
        ),
      ],
    );
  }

  Widget _buildDriveConnect(
    BuildContext context,
    DriveBackupState drive,
    TextTheme texts,
    bool busy,
    Widget Function() progress,
  ) {
    final operation = _driveOperation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          drive.needsReconnect
              ? 'Google Drive access expired. Reconnect to keep saving backups.'
              : 'Connect your Google account to save and restore backups through Drive.',
          style: texts.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('drive-connect'),
            onPressed: busy ? null : _connect,
            icon: operation == 'connect'
                ? progress()
                : const Icon(Icons.cloud_upload_rounded, size: 20),
            label: Text(
              operation == 'connect'
                  ? 'Connecting…'
                  : drive.needsReconnect
                  ? 'Reconnect Google Drive'
                  : 'Connect Google Drive',
            ),
          ),
        ),
        if (builtInGoogleClientId.trim().isEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          if (!_editingClientId)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('drive-change-client-id'),
                onPressed: busy
                    ? null
                    : () => setState(() {
                        _editingClientId = true;
                        _clientIdController.text = drive.clientId ?? '';
                      }),
                child: const Text('Change client ID'),
              ),
            )
          else ...<Widget>[
            TextField(
              key: const Key('drive-client-id-edit'),
              controller: _clientIdController,
              enabled: !busy,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Web OAuth client ID',
                prefixIcon: Icon(Icons.key_rounded),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: <Widget>[
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() => _editingClientId = false),
                  child: const Text('Cancel'),
                ),
                const Spacer(),
                FilledButton(
                  key: const Key('drive-client-id-save-edit'),
                  onPressed: busy ? null : _saveClientId,
                  child: const Text('Save client ID'),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildDriveConnected(
    BuildContext context,
    DriveBackupState drive,
    ReelbackTokens tokens,
    TextTheme texts,
    bool busy,
    String? operation,
    Widget Function() progress,
  ) {
    final account = drive.account!;
    final dateFormat = DateFormat('MMM d, y · h:mm a');
    final remote = drive.remoteFile;
    String statusText;
    if (drive.remoteIsNewer && remote != null) {
      statusText =
          'Google Drive has a backup from ${dateFormat.format(remote.modifiedTime.toLocal())}'
          '${remote.sizeBytes != null ? ' · ${_formatBytes(remote.sizeBytes)}' : ''}. '
          'Restore it below, or tap Back up now to replace it with this device’s library.';
    } else if (drive.lastBackupAt != null) {
      final count = drive.lastBackupTitleCount;
      statusText =
          'Last backed up ${dateFormat.format(drive.lastBackupAt!.toLocal())}'
          '${count != null ? ' · $count ${count == 1 ? 'title' : 'titles'}' : ''}'
          '${remote?.sizeBytes != null ? ' · ${_formatBytes(remote!.sizeBytes)}' : ''}';
    } else if (remote != null) {
      statusText =
          'Google Drive has a backup from ${dateFormat.format(remote.modifiedTime.toLocal())}';
    } else {
      statusText =
          'No backup in Google Drive yet. Tap Back up now to save your library.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tokens.accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person_rounded, color: tokens.accent),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    account.displayName?.trim().isNotEmpty == true
                        ? account.displayName!
                        : account.email,
                    style: texts.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    account.email,
                    key: const Key('drive-account-email'),
                    style: texts.bodySmall?.copyWith(color: tokens.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.check_circle_rounded, color: tokens.success, size: 20),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          key: const Key('drive-status'),
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: drive.remoteIsNewer
                ? tokens.accent.withValues(alpha: 0.1)
                : tokens.background,
            borderRadius: AppRadius.rSm,
            border: Border.all(
              color: drive.remoteIsNewer
                  ? tokens.accent.withValues(alpha: 0.4)
                  : tokens.outline,
            ),
          ),
          child: Text(statusText, style: texts.bodySmall),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('drive-backup'),
            onPressed: busy ? null : _backupNow,
            icon: operation == 'backup'
                ? progress()
                : const Icon(Icons.cloud_upload_rounded, size: 20),
            label: Text(operation == 'backup' ? 'Backing up…' : 'Back up now'),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            key: const Key('drive-restore'),
            onPressed: busy ? null : _restoreFromDrive,
            icon: operation == 'restore'
                ? progress()
                : const Icon(Icons.cloud_download_rounded, size: 20),
            label: Text(
              operation == 'restore' ? 'Loading backup…' : 'Restore from Drive',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Material(
          color: Colors.transparent,
          child: SwitchListTile(
            key: const Key('drive-auto-backup'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Auto backup'),
            subtitle: Text(
              drive.hasBaseline && !drive.remoteIsNewer
                  ? 'Back up a few seconds after your library or settings change while connected.'
                  : 'Make a backup or restore once to start automatic backups on this device.',
            ),
            value: drive.autoBackup,
            onChanged: busy ? null : _setAutoBackup,
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('drive-disconnect'),
            onPressed: busy ? null : _disconnect,
            icon: Icon(Icons.link_off_rounded, size: 18, color: tokens.danger),
            label: Text(
              'Disconnect Google Drive',
              style: TextStyle(color: tokens.danger),
            ),
          ),
        ),
      ],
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
          '${data.presets.length} saved ${data.presets.length == 1 ? 'filter' : 'filters'}',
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
              : 'Removes your current library and saved filters, then loads the backup exactly as it was. Your profile and settings are restored from the backup too.',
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
                  ? 'Library replaced with ${result.added} ${result.added == 1 ? 'title' : 'titles'}.'
                  : 'Backup merged: ${result.added} added · ${result.updated} updated · ${result.skipped} already up to date'
                        '${result.presetsAdded > 0 ? ' · ${result.presetsAdded} saved ${result.presetsAdded == 1 ? 'filter' : 'filters'} added' : ''}.',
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
