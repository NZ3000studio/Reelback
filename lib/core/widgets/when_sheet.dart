import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../theme/app_theme.dart';

/// Result of the "When did you watch it?" picker.
class WhenResult {
  const WhenResult({this.year, this.age, this.clear = false});

  final int? year;
  final int? age;
  final bool clear;
}

/// Human label for an entry's watch date, e.g. "In 2005 · you were 14".
String watchWhenLabel(LibraryEntry entry, UserProfile profile) {
  final year = entry.watchYear;
  final age =
      entry.watchAge ??
      (year != null && profile.birthYear != null
          ? year - profile.birthYear!
          : null);
  if (year != null && age != null) return 'In $year · you were $age';
  if (year != null) return 'In $year';
  if (age != null) return 'When you were $age';
  return 'No idea yet';
}

/// Opens the shared "when?" bottom sheet. Returns null when dismissed.
Future<WhenResult?> showWhenPicker(
  BuildContext context, {
  required LibraryEntry entry,
  required UserProfile profile,
}) {
  return showModalBottomSheet<WhenResult>(
    context: context,
    isScrollControlled: true,
    builder: (context) => WhenSheet(entry: entry, profile: profile),
  );
}

/// Applies a picker result to an entry (clears the date or sets year/age).
LibraryEntry applyWhenResult(LibraryEntry entry, WhenResult result) {
  if (result.clear) return entry.copyWith(clearWatchDate: true);
  return entry.copyWith(
    watchYear: result.year,
    watchAge: result.age,
    clearWatchDate: false,
  );
}

class WhenSheet extends StatefulWidget {
  const WhenSheet({super.key, required this.entry, required this.profile});

  final LibraryEntry entry;
  final UserProfile profile;

  @override
  State<WhenSheet> createState() => _WhenSheetState();
}

class _WhenSheetState extends State<WhenSheet> {
  int? _year;
  int? _age;

  @override
  void initState() {
    super.initState();
    _year = widget.entry.watchYear;
    _age = widget.entry.watchAge;
    if (_year == null && _age != null && widget.profile.birthYear != null) {
      _year = widget.profile.birthYear! + _age!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().year;
    final birthYear = widget.profile.birthYear;
    final tokens = context.tokens;
    final texts = context.texts;
    final minYear = birthYear != null && birthYear < now ? birthYear : 1910;
    final years = <int>[
      for (var y = now; y >= minYear; y--) y,
      if (_year != null && (_year! > now || _year! < minYear)) _year!,
    ]..sort((a, b) => b.compareTo(a));
    final maxAge = birthYear == null ? 0 : (now - birthYear).clamp(0, 120);
    final ages = <int>[for (var a = 0; a <= maxAge; a++) a];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.page + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('When did you watch it?', style: texts.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pick a year, your age, or leave it as “no idea”.',
              style: texts.bodySmall?.copyWith(color: tokens.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: const Key('when-year'),
                    initialValue: _year,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Year'),
                    items: years
                        .map(
                          (year) => DropdownMenuItem<int>(
                            value: year,
                            child: Text('$year'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _year = value;
                        if (value != null && birthYear != null) {
                          final computed = value - birthYear;
                          _age = computed < 0 ? null : computed;
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: const Key('when-age'),
                    initialValue: _age != null && ages.contains(_age)
                        ? _age
                        : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'My age',
                      helperText: birthYear == null
                          ? 'Add birth year in Settings'
                          : null,
                    ),
                    items: ages
                        .map(
                          (age) => DropdownMenuItem<int>(
                            value: age,
                            child: Text('$age'),
                          ),
                        )
                        .toList(),
                    onChanged: birthYear == null
                        ? null
                        : (value) {
                            setState(() {
                              _age = value;
                              if (value != null) _year = birthYear + value;
                            });
                          },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                TextButton(
                  key: const Key('when-clear'),
                  onPressed: () =>
                      Navigator.of(context).pop(const WhenResult(clear: true)),
                  child: const Text('No idea'),
                ),
                const Spacer(),
                FilledButton(
                  key: const Key('when-save'),
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(WhenResult(year: _year, age: _age)),
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
