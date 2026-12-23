import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/app_files.dart';
import '../../data/import_service.dart';
import '../../data/tmdb/tmdb_client.dart';
import '../../data/tmdb/tmdb_models.dart';
import '../../domain/import_parsers.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';

/// Mutable per-row state while the user reviews matches.
class _ReviewItem {
  _ReviewItem({
    required this.row,
    required this.originalStatus,
    this.match,
    this.alternatives = const <TmdbTitle>[],
    this.confirmed = false,
  });

  final ImportRow row;
  final ImportMatchStatus originalStatus;
  TmdbTitle? match;
  List<TmdbTitle> alternatives;
  bool confirmed;

  String get key => row.dedupeKey;

  /// Auto-matched rows start confirmed; uncertain and not-found rows only
  /// count once the user confirms or picks a match.
  bool get isSelected =>
      match != null &&
      originalStatus != ImportMatchStatus.alreadyInLibrary &&
      confirmed;
}

/// Import: pick an IMDb, Letterboxd or Netflix CSV, review TMDB matches,
/// confirm anything uncertain, then add to the library without duplicates.
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  bool _matching = false;
  int _progressDone = 0;
  int _progressTotal = 0;
  bool _importing = false;
  String? _error;
  ImportFile? _retryFile;
  String? _fileName;
  List<_ReviewItem> _items = <_ReviewItem>[];
  ImportSummary? _summary;

  Future<void> _pickFile() async {
    if (_matching || _importing) return;
    setState(() => _error = null);
    PickedTextFile? picked;
    try {
      picked = await ref
          .read(appFilesProvider)
          .pickTextFile(
            extensions: const <String>['csv', 'txt'],
            dialogTitle: 'Choose a watch-history CSV',
          );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'Could not open the file picker. Check file permissions and try again.';
      });
      return;
    }
    if (picked == null || !mounted) return;

    ImportFile parsed;
    try {
      parsed = parseImportCsv(picked.content);
    } on FormatException catch (error) {
      setState(() {
        _error = error.message;
        _retryFile = null;
        _items = <_ReviewItem>[];
        _summary = null;
      });
      return;
    }
    if (parsed.rows.isEmpty) {
      setState(() {
        _error =
            'No titles were found in that file. Make sure you chose an IMDb, Letterboxd or Netflix export.';
        _retryFile = null;
        _items = <_ReviewItem>[];
        _summary = null;
      });
      return;
    }
    _fileName = picked.name;
    await _matchFile(parsed);
  }

  Future<void> _matchFile(ImportFile parsed) async {
    setState(() {
      _matching = true;
      _error = null;
      _summary = null;
      _retryFile = null;
      _items = <_ReviewItem>[];
      _progressDone = 0;
      _progressTotal = parsed.rows.length;
    });
    try {
      final preview = await ref
          .read(importServiceProvider)
          .preview(
            parsed,
            onProgress: (done, total) {
              if (!mounted) return;
              setState(() {
                _progressDone = done;
                _progressTotal = total;
              });
            },
          );
      if (!mounted) return;
      setState(() {
        _matching = false;
        _items = preview.items.map((item) {
          return _ReviewItem(
            row: item.row,
            originalStatus: item.status,
            match: item.match,
            alternatives: item.alternatives,
            confirmed: item.status == ImportMatchStatus.matched,
          );
        }).toList();
        _sortItems();
      });
    } on TmdbException catch (error) {
      if (!mounted) return;
      setState(() {
        _matching = false;
        _error = error.isNetwork
            ? 'You appear to be offline. Connect to the internet so Reelback can match your titles on TMDB, then try again.'
            : error.message;
        _retryFile = parsed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _matching = false;
        _error = 'Something went wrong while matching your file. Try again.';
        _retryFile = parsed;
      });
    }
  }

  void _sortItems() {
    int rank(_ReviewItem item) {
      if (item.originalStatus == ImportMatchStatus.needsReview &&
          !item.confirmed) {
        return 0;
      }
      if (item.originalStatus == ImportMatchStatus.notFound) return 1;
      if (item.originalStatus == ImportMatchStatus.matched) return 2;
      if (item.originalStatus == ImportMatchStatus.needsReview) return 3;
      return 4;
    }

    _items.sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      return a.row.title.compareTo(b.row.title);
    });
  }

  List<_ReviewItem> get _selections =>
      _items.where((item) => item.isSelected).toList(growable: false);

  int get _pendingReview => _items
      .where(
        (item) =>
            item.originalStatus == ImportMatchStatus.needsReview &&
            !item.confirmed,
      )
      .length;

  Future<void> _changeMatch(int index, _ReviewItem item) async {
    final chosen = await showModalBottomSheet<TmdbTitle>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _MatchPickerSheet(
        row: item.row,
        current: item.match,
        initialCandidates: <TmdbTitle>[
          if (item.match != null) item.match!,
          ...item.alternatives,
        ],
        search: (query) => ref
            .read(importServiceProvider)
            .searchAlternatives(query, type: item.row.mediaType),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      item
        ..match = chosen
        ..confirmed = true;
      _sortItems();
    });
  }

  void _confirm(int index, _ReviewItem item) {
    final match = item.match;
    if (match == null) return;
    setState(() {
      item.confirmed = true;
      _sortItems();
    });
    showAppSnackBar(context, 'Matched to ${match.title}.');
  }

  Future<void> _submit() async {
    final selected = _selections;
    if (selected.isEmpty || _importing) return;
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final region =
          ref.read(appSettingsProvider).value?.profile.countryCode ?? 'US';
      final summary = await ref
          .read(importServiceProvider)
          .importSelections(<ImportSelection>[
            for (final item in selected)
              ImportSelection(row: item.row, title: item.match!),
          ], region: region);
      if (!mounted) return;
      setState(() {
        _importing = false;
        _summary = summary;
        _items = <_ReviewItem>[];
        _retryFile = null;
      });
      triggerEnrichment(ref);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _importing = false;
        _error = 'Could not save the imported titles. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final summary = _summary;
    final selected = _selections;

    return Scaffold(
      appBar: AppBar(title: const Text('Import')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: <Widget>[
          if (summary != null)
            _ImportResult(
              summary: summary,
              onDone: () => context.pop(),
              onAnother: () => setState(() {
                _summary = null;
                _error = null;
                _items = <_ReviewItem>[];
                _fileName = null;
              }),
            )
          else ...<Widget>[
            const _ImportIntro(),
            const SizedBox(height: AppSpacing.md),
            if (_error != null) ...<Widget>[
              AppCard(
                key: const Key('import-error'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(Icons.error_outline_rounded, color: tokens.danger),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(_error!, style: texts.bodyMedium)),
                      ],
                    ),
                    if (_retryFile != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton.icon(
                        key: const Key('import-retry'),
                        onPressed: () => _matchFile(_retryFile!),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Try again'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_matching) ...<Widget>[
              AppCard(
                key: const Key('import-progress'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Matching titles on TMDB…', style: texts.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    LinearProgressIndicator(
                      value: _progressTotal == 0
                          ? null
                          : _progressDone / _progressTotal,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '$_progressDone of $_progressTotal · this can take a moment for large exports',
                      style: texts.bodySmall?.copyWith(color: tokens.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('import-pick'),
                onPressed: _matching || _importing ? null : _pickFile,
                icon: const Icon(Icons.upload_file_rounded, size: 20),
                label: Text(
                  _items.isEmpty
                      ? 'Choose CSV file'
                      : 'Choose a different file',
                ),
              ),
            ),
            if (_items.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.lg),
              _PreviewSummary(
                fileName: _fileName,
                items: _items,
                pendingReview: _pendingReview,
                selectedCount: selected.length,
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < _items.length; i++)
                _ReviewCard(
                  index: i,
                  item: _items[i],
                  onConfirm: () => _confirm(i, _items[i]),
                  onChange: () => _changeMatch(i, _items[i]),
                ),
            ],
          ],
        ],
      ),
      bottomNavigationBar: _items.isEmpty || summary != null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: tokens.background,
                  border: Border(top: BorderSide(color: tokens.outline)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (_pendingReview > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Text(
                          '$_pendingReview ${_pendingReview == 1 ? 'match needs' : 'matches need'} your confirmation before they can be imported.',
                          key: const Key('import-pending-note'),
                          style: texts.bodySmall?.copyWith(color: tokens.muted),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('import-submit'),
                        onPressed: selected.isEmpty || _importing
                            ? null
                            : _submit,
                        icon: _importing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.download_done_rounded, size: 20),
                        label: Text(
                          _importing
                              ? 'Importing…'
                              : selected.isEmpty
                              ? 'Nothing selected yet'
                              : 'Import ${selected.length} ${selected.length == 1 ? 'title' : 'titles'}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _ImportIntro extends StatelessWidget {
  const _ImportIntro();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.14),
                  borderRadius: AppRadius.rSm,
                ),
                child: Icon(Icons.file_upload_outlined, color: tokens.accent),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Bring your watch history home',
                  style: texts.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Reelback reads a CSV export, matches each title on TMDB, and shows you every match before anything is added. Existing titles in your library are never duplicated.',
            style: texts.bodyMedium?.copyWith(color: tokens.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final source in ImportSource.values)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    margin: const EdgeInsets.only(top: 5),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: tokens.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${source.label} · ${source.formatHint}',
                          style: texts.titleSmall,
                        ),
                        Text(
                          source.description,
                          style: texts.bodySmall?.copyWith(color: tokens.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Text(
            'Nothing is saved to your library until you confirm.',
            style: texts.labelSmall?.copyWith(color: tokens.accent),
          ),
        ],
      ),
    );
  }
}

class _PreviewSummary extends StatelessWidget {
  const _PreviewSummary({
    required this.fileName,
    required this.items,
    required this.pendingReview,
    required this.selectedCount,
  });

  final String? fileName;
  final List<_ReviewItem> items;
  final int pendingReview;
  final int selectedCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final matched = items
        .where((item) => item.originalStatus == ImportMatchStatus.matched)
        .length;
    final inLibrary = items
        .where(
          (item) => item.originalStatus == ImportMatchStatus.alreadyInLibrary,
        )
        .length;
    return AppCard(
      key: const Key('import-summary'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.fact_check_outlined, color: tokens.accent, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  fileName == null
                      ? '${items.length} titles found'
                      : '${items.length} titles from $fileName',
                  style: texts.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              _SummaryPill(
                label: '$matched auto-matched',
                tone: tokens.success,
              ),
              if (pendingReview > 0)
                _SummaryPill(
                  label: '$pendingReview to confirm',
                  tone: tokens.accent,
                ),
              if (inLibrary > 0)
                _SummaryPill(
                  label: '$inLibrary already in library',
                  tone: tokens.muted,
                ),
              if (selectedCount > 0)
                _SummaryPill(
                  label: '$selectedCount ready to import',
                  tone: tokens.accent,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.label, required this.tone});

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.14),
        borderRadius: AppRadius.rPill,
      ),
      child: Text(
        label,
        style: context.texts.labelSmall?.copyWith(
          color: tone,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.index,
    required this.item,
    required this.onConfirm,
    required this.onChange,
  });

  final int index;
  final _ReviewItem item;
  final VoidCallback onConfirm;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final match = item.match;
    final row = item.row;
    final alreadyInLibrary =
        item.originalStatus == ImportMatchStatus.alreadyInLibrary;

    final String statusText;
    final Color statusColor;
    final IconData statusIcon;
    if (alreadyInLibrary) {
      statusText = 'Already in your library — skipped';
      statusColor = tokens.muted;
      statusIcon = Icons.library_add_check_rounded;
    } else if (item.originalStatus == ImportMatchStatus.notFound) {
      statusText = 'Not found on TMDB — search to add it';
      statusColor = tokens.muted;
      statusIcon = Icons.search_off_rounded;
    } else if (item.originalStatus == ImportMatchStatus.needsReview &&
        !item.confirmed) {
      statusText = 'Uncertain match — confirm or change';
      statusColor = tokens.accent;
      statusIcon = Icons.help_outline_rounded;
    } else if (item.originalStatus == ImportMatchStatus.needsReview &&
        item.confirmed) {
      statusText = 'Confirmed by you';
      statusColor = tokens.success;
      statusIcon = Icons.check_circle_rounded;
    } else if (item.confirmed) {
      statusText = 'Auto-matched — ready to import';
      statusColor = tokens.success;
      statusIcon = Icons.check_circle_rounded;
    } else {
      statusText = 'Not selected';
      statusColor = tokens.muted;
      statusIcon = Icons.radio_button_unchecked_rounded;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        key: Key('import-item-$index'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(statusIcon, size: 18, color: statusColor),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    statusText,
                    key: Key('import-status-$index'),
                    style: texts.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.background,
                    borderRadius: AppRadius.rPill,
                    border: Border.all(color: tokens.outline),
                  ),
                  child: Text(
                    row.mediaType == MediaType.tv ? 'TV' : 'Movie',
                    style: texts.labelSmall?.copyWith(color: tokens.muted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              <String>[
                row.rawTitle,
                if (row.year != null) '${row.year}',
              ].join(' · '),
              style: texts.titleSmall,
            ),
            if (match != null && !alreadyInLibrary) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: tokens.background.withValues(alpha: 0.55),
                  borderRadius: AppRadius.rSm,
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 42,
                      child: AspectRatio(
                        aspectRatio: 2 / 3,
                        child: PosterImage(posterPath: match.posterPath),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            match.title,
                            style: texts.titleSmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            <String>[
                              if (match.releaseYear != null)
                                '${match.releaseYear}',
                              match.mediaType == MediaType.tv ? 'TV' : 'Movie',
                              if (match.originalTitle != null &&
                                  normalizeTitle(match.originalTitle!) !=
                                      normalizeTitle(match.title))
                                match.originalTitle!,
                            ].join(' · '),
                            style: texts.bodySmall?.copyWith(
                              color: tokens.muted,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (item.confirmed &&
                        item.originalStatus !=
                            ImportMatchStatus.alreadyInLibrary)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.xs,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: tokens.success,
                          size: 20,
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (!alreadyInLibrary) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: <Widget>[
                  if (item.originalStatus == ImportMatchStatus.needsReview &&
                      !item.confirmed &&
                      match != null)
                    FilledButton.tonalIcon(
                      key: Key('import-confirm-$index'),
                      onPressed: onConfirm,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Confirm match'),
                    ),
                  if (item.originalStatus == ImportMatchStatus.notFound)
                    OutlinedButton.icon(
                      key: Key('import-change-$index'),
                      onPressed: onChange,
                      icon: const Icon(Icons.search_rounded, size: 18),
                      label: const Text('Search TMDB'),
                    )
                  else
                    OutlinedButton.icon(
                      key: Key('import-change-$index'),
                      onPressed: onChange,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('Change match'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImportResult extends StatelessWidget {
  const _ImportResult({
    required this.summary,
    required this.onDone,
    required this.onAnother,
  });

  final ImportSummary summary;
  final VoidCallback onDone;
  final VoidCallback onAnother;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final skipped = summary.skippedExisting + summary.skippedDuplicates;
    return AppCard(
      key: const Key('import-result'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: tokens.success.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, color: tokens.success, size: 30),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            summary.added == 1
                ? 'Imported 1 title'
                : 'Imported ${summary.added} titles',
            key: const Key('import-result-title'),
            style: texts.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'They’re in your library as watched, and Reelback is fetching their details from TMDB in the background.',
            style: texts.bodyMedium?.copyWith(color: tokens.muted),
          ),
          if (skipped > 0) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(
              <String>[
                if (summary.skippedExisting > 0)
                  '${summary.skippedExisting} already in your library',
                if (summary.skippedDuplicates > 0)
                  '${summary.skippedDuplicates} ${summary.skippedDuplicates == 1 ? 'duplicate' : 'duplicates'} skipped',
              ].join(' · '),
              style: texts.bodySmall?.copyWith(color: tokens.muted),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('import-done'),
              onPressed: onDone,
              child: const Text('Done'),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const Key('import-another'),
              onPressed: onAnother,
              child: const Text('Import another file'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchPickerSheet extends StatefulWidget {
  const _MatchPickerSheet({
    required this.row,
    required this.current,
    required this.initialCandidates,
    required this.search,
  });

  final ImportRow row;
  final TmdbTitle? current;
  final List<TmdbTitle> initialCandidates;
  final Future<List<TmdbTitle>> Function(String query) search;

  @override
  State<_MatchPickerSheet> createState() => _MatchPickerSheetState();
}

class _MatchPickerSheetState extends State<_MatchPickerSheet> {
  late List<TmdbTitle> _candidates;
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final seen = <String>{};
    _candidates = <TmdbTitle>[
      for (final title in widget.initialCandidates)
        if (title.id > 0 && seen.add(title.key)) title,
    ];
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty || _searching) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final results = await widget.search(query);
      if (!mounted) return;
      setState(() {
        _searching = false;
        _candidates = results;
      });
    } on TmdbException catch (error) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _error = error.isNetwork
            ? 'You appear to be offline. Check your connection and try again.'
            : error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _error = 'Could not search TMDB. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final row = widget.row;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SizedBox(
        key: const Key('import-picker'),
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Choose the right title', style: texts.titleLarge),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'From your file: ${row.rawTitle}${row.year == null ? '' : ' (${row.year})'}',
              style: texts.bodySmall?.copyWith(color: tokens.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('import-search-field'),
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _runSearch(),
                    decoration: const InputDecoration(
                      hintText: 'Search TMDB in English…',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  key: const Key('import-search-button'),
                  tooltip: 'Search',
                  onPressed: _searching ? null : _runSearch,
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_searching) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  _error!,
                  style: texts.bodySmall?.copyWith(color: tokens.danger),
                ),
              ),
            Expanded(
              child: _candidates.isEmpty
                  ? Center(
                      child: Text(
                        'No matches. Try a different search.',
                        style: texts.bodyMedium?.copyWith(color: tokens.muted),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _candidates.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.xs),
                      itemBuilder: (context, index) {
                        final title = _candidates[index];
                        final selected =
                            widget.current != null &&
                            widget.current!.key == title.key;
                        return Material(
                          color: selected
                              ? tokens.accent.withValues(alpha: 0.12)
                              : tokens.background.withValues(alpha: 0.4),
                          borderRadius: AppRadius.rSm,
                          child: InkWell(
                            key: Key('import-candidate-${title.key}'),
                            borderRadius: AppRadius.rSm,
                            onTap: () => Navigator.of(context).pop(title),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              child: Row(
                                children: <Widget>[
                                  SizedBox(
                                    width: 42,
                                    child: AspectRatio(
                                      aspectRatio: 2 / 3,
                                      child: PosterImage(
                                        posterPath: title.posterPath,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          title.title,
                                          style: texts.titleSmall,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: AppSpacing.xxs),
                                        Text(
                                          <String>[
                                            if (title.releaseYear != null)
                                              '${title.releaseYear}',
                                            title.mediaType == MediaType.tv
                                                ? 'TV'
                                                : 'Movie',
                                            if (title.originalTitle != null &&
                                                normalizeTitle(
                                                      title.originalTitle!,
                                                    ) !=
                                                    normalizeTitle(title.title))
                                              title.originalTitle!,
                                          ].join(' · '),
                                          style: texts.bodySmall?.copyWith(
                                            color: tokens.muted,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: tokens.accent,
                                      size: 20,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
