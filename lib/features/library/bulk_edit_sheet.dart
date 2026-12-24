import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/models.dart';
import '../../domain/rating.dart';

/// Fields staged in the bulk edit sheet. `null` means "leave unchanged".
class BulkEditResult {
  const BulkEditResult({
    this.status,
    this.loved,
    this.rating,
    this.clearRating = false,
    this.watchYear,
    this.clearWatchDate = false,
  });

  final EntryStatus? status;
  final bool? loved;
  final double? rating;
  final bool clearRating;
  final int? watchYear;
  final bool clearWatchDate;

  bool get hasChanges =>
      status != null ||
      loved != null ||
      rating != null ||
      clearRating ||
      watchYear != null ||
      clearWatchDate;
}

Future<BulkEditResult?> showBulkEditSheet(
  BuildContext context, {
  required int count,
}) {
  return showModalBottomSheet<BulkEditResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.86,
      child: BulkEditSheet(count: count),
    ),
  );
}

class BulkEditSheet extends StatefulWidget {
  const BulkEditSheet({super.key, required this.count});

  final int count;

  @override
  State<BulkEditSheet> createState() => _BulkEditSheetState();
}

class _BulkEditSheetState extends State<BulkEditSheet> {
  EntryStatus? _status;
  bool? _loved;
  double _ratingChoice = -1;
  int _watchYearChoice = -1;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final currentYear = DateTime.now().year;
    final years = <int>[for (var y = currentYear; y >= 1960; y--) y];

    return Material(
      color: tokens.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.sm,
              0,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Edit ${widget.count} ${widget.count == 1 ? 'title' : 'titles'}',
                    style: texts.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.lg,
              ),
              children: <Widget>[
                _SectionTitle('Status'),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    ChoiceChip(
                      key: const Key('bulk-status-keep'),
                      label: const Text('Keep'),
                      selected: _status == null,
                      onSelected: (_) => setState(() => _status = null),
                    ),
                    for (final status in EntryStatus.values)
                      ChoiceChip(
                        key: Key('bulk-status-${status.key}'),
                        label: Text(status.label),
                        selected: _status == status,
                        onSelected: (_) => setState(() => _status = status),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                _SectionTitle('Loved'),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    ChoiceChip(
                      key: const Key('bulk-loved-keep'),
                      label: const Text('Keep'),
                      selected: _loved == null,
                      onSelected: (_) => setState(() => _loved = null),
                    ),
                    ChoiceChip(
                      key: const Key('bulk-loved-yes'),
                      label: const Text('Loved'),
                      selected: _loved == true,
                      onSelected: (_) => setState(() => _loved = true),
                    ),
                    ChoiceChip(
                      key: const Key('bulk-loved-no'),
                      label: const Text('Not loved'),
                      selected: _loved == false,
                      onSelected: (_) => setState(() => _loved = false),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                _SectionTitle('My rating'),
                _dropdown<double>(
                  key: const Key('bulk-rating'),
                  value: _ratingChoice,
                  items: const <double>[
                    -1,
                    0,
                    0.5,
                    1,
                    1.5,
                    2,
                    2.5,
                    3,
                    3.5,
                    4,
                    4.5,
                    5,
                  ],
                  label: (value) {
                    if (value < 0) return 'Keep rating';
                    if (value == 0) return 'Clear rating';
                    return '${ratingToScore(value)}/10';
                  },
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _ratingChoice = value);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                _SectionTitle('When you watched it'),
                _dropdown<int>(
                  key: const Key('bulk-watch-year'),
                  value: _watchYearChoice,
                  items: <int>[-1, 0, ...years],
                  label: (value) {
                    if (value < 0) return 'Keep watch date';
                    if (value == 0) return 'Clear watch date';
                    return 'Watched in $value';
                  },
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _watchYearChoice = value);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Only the fields you change are applied to the selected titles.',
                  style: texts.bodySmall?.copyWith(color: tokens.muted),
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.outline)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton(
                    key: const Key('bulk-apply'),
                    onPressed: () {
                      Navigator.of(context).pop(
                        BulkEditResult(
                          status: _status,
                          loved: _loved,
                          rating: _ratingChoice > 0 ? _ratingChoice : null,
                          clearRating: _ratingChoice == 0,
                          watchYear: _watchYearChoice > 0
                              ? _watchYearChoice
                              : null,
                          clearWatchDate: _watchYearChoice == 0,
                        ),
                      );
                    },
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdown<T>({
    required Key key,
    required T value,
    required List<T> items,
    required String Function(T) label,
    required ValueChanged<T?> onChanged,
  }) {
    final tokens = context.tokens;
    return InputDecorator(
      decoration: const InputDecoration(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          key: key,
          value: value,
          isExpanded: true,
          dropdownColor: tokens.surfaceRaised,
          borderRadius: AppRadius.rMd,
          items: items
              .map(
                (item) =>
                    DropdownMenuItem<T>(value: item, child: Text(label(item))),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        label,
        style: context.texts.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
