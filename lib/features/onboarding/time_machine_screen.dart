import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/common.dart';
import '../../data/tmdb/tmdb_client.dart';
import '../../data/tmdb/tmdb_models.dart';
import '../../domain/models.dart';
import '../../domain/profile_options.dart';
import '../../domain/time_machine.dart';
import '../../state/library_actions.dart';
import '../../state/providers.dart';

/// Movie + TV genres shown as favourite choices in the setup step. Falls back
/// to an empty list when offline.
final timeMachineGenresProvider = FutureProvider<List<TmdbGenre>>((ref) async {
  try {
    return await ref.watch(tmdbRepositoryProvider).allGenres();
  } catch (_) {
    return const <TmdbGenre>[];
  }
});

/// "Time Machine" onboarding: ask a few profile questions, then walk through
/// poster grids era by era. Every tap marks a title watched with an
/// approximate watch age/year and is persisted immediately, so the flow can be
/// skipped, closed and resumed without losing progress.
class TimeMachineScreen extends ConsumerStatefulWidget {
  const TimeMachineScreen({super.key});

  @override
  ConsumerState<TimeMachineScreen> createState() => _TimeMachineScreenState();
}

class _TimeMachineScreenState extends ConsumerState<TimeMachineScreen> {
  final TextEditingController _yearController = TextEditingController();

  bool _initialized = false;
  bool _showProfile = true;
  bool _saving = false;
  int? _birthYear;
  List<String> _languages = <String>['en'];
  final Map<int, String> _genreNamesById = <int, String>{};
  List<int> _genreIds = <int>[];
  List<int> _favoriteGenres = <int>[];
  String _country = 'US';
  String? _yearError;
  String? _languageError;

  List<TimeEra> _eras = const <TimeEra>[];
  int _eraIndex = 0;

  Map<String, List<String>> _selectedByEra = <String, List<String>>{};
  final Set<String> _lockedWatched = <String>{};
  final Map<String, LibraryEntry> _preexisting = <String, LibraryEntry>{};
  final Set<String> _busyKeys = <String>{};
  final Map<String, Future<List<TmdbTitle>>> _eraFutures =
      <String, Future<List<TmdbTitle>>>{};

  @override
  void dispose() {
    _yearController.dispose();
    super.dispose();
  }

  Future<void> _initialize(AppSettings settings) async {
    if (_initialized) return;
    final profile = settings.profile;
    final onboarding = settings.onboarding;
    final entries = await ref.read(libraryRepositoryProvider).all();
    if (!mounted) return;
    final birthYear = profile.birthYear;
    final eras = birthYear == null
        ? const <TimeEra>[]
        : buildTimeEras(birthYear);
    final showProfile = !onboarding.started || birthYear == null;
    final savedIndex = showProfile || eras.isEmpty
        ? 0
        : onboarding.eraIndex.clamp(0, eras.length - 1);
    setState(() {
      _birthYear = birthYear;
      _yearController.text = birthYear?.toString() ?? '';
      _languages = profile.languageCodes.isEmpty
          ? <String>['en']
          : List<String>.of(profile.languageCodes);
      _genreIds = List<int>.of(profile.favoriteGenreIds);
      for (var i = 0; i < profile.favoriteGenreIds.length; i++) {
        if (i < profile.favoriteGenreNames.length) {
          _genreNamesById[profile.favoriteGenreIds[i]] =
              profile.favoriteGenreNames[i];
        }
      }
      _favoriteGenres = List<int>.of(profile.favoriteGenreIds);
      _country = profile.countryCode.isEmpty ? 'US' : profile.countryCode;
      _selectedByEra = <String, List<String>>{
        for (final entry in onboarding.selectedByEra.entries)
          entry.key: List<String>.of(entry.value),
      };
      final selectedKeys = <String>{
        for (final list in onboarding.selectedByEra.values) ...list,
      };
      _preexisting
        ..clear()
        ..addEntries(entries.map((e) => MapEntry(e.key, e)));
      _lockedWatched
        ..clear()
        ..addAll(
          entries
              .where((e) => e.status == EntryStatus.watched)
              .map((e) => e.key)
              .where((key) => !selectedKeys.contains(key)),
        );
      _eras = eras;
      _eraIndex = savedIndex;
      _showProfile = showProfile;
      _initialized = true;
    });
  }

  // ---------------------------------------------------------------------------
  // Profile step
  // ---------------------------------------------------------------------------

  void _toggleLanguage(String code) {
    setState(() {
      if (_languages.contains(code)) {
        _languages.remove(code);
      } else {
        _languages.add(code);
      }
      if (_languages.isNotEmpty) _languageError = null;
    });
  }

  void _toggleGenre(TmdbGenre genre) {
    setState(() {
      if (_genreIds.contains(genre.id)) {
        _genreIds.remove(genre.id);
      } else {
        _genreIds.add(genre.id);
        _genreNamesById[genre.id] = genre.name;
      }
    });
  }

  Future<void> _continueFromProfile() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final currentYear = DateTime.now().year;
    final year = int.tryParse(_yearController.text.trim());
    final yearError = year == null || year < 1900 || year > currentYear
        ? 'Enter a birth year between 1900 and $currentYear.'
        : null;
    final languageError = _languages.isEmpty
        ? 'Pick at least one language.'
        : null;
    setState(() {
      _yearError = yearError;
      _languageError = languageError;
    });
    if (yearError != null || languageError != null || year == null) return;

    setState(() => _saving = true);
    final genreNames = _genreIds
        .map((id) => _genreNamesById[id])
        .whereType<String>()
        .toList();
    final profile = UserProfile(
      birthYear: year,
      languageCodes: List<String>.of(_languages),
      countryCode: _country,
      favoriteGenreIds: List<int>.of(_genreIds),
      favoriteGenreNames: genreNames,
    );
    final notifier = ref.read(appSettingsProvider.notifier);
    await notifier.setProfile(profile);
    final onboarding =
        ref.read(appSettingsProvider).value?.onboarding ??
        const OnboardingState();
    final eras = buildTimeEras(year);
    final savedIndex = onboarding.eraIndex.clamp(0, eras.length - 1);
    await notifier.setOnboarding(
      onboarding.copyWith(started: true, eraIndex: savedIndex),
    );
    if (!mounted) return;
    setState(() {
      _birthYear = year;
      _eras = eras;
      _eraIndex = onboarding.started ? savedIndex : 0;
      _favoriteGenres = List<int>.of(_genreIds);
      _eraFutures.clear();
      _showProfile = false;
      _saving = false;
    });
  }

  // ---------------------------------------------------------------------------
  // Era step
  // ---------------------------------------------------------------------------

  TimeEra get _era => _eras[_eraIndex];

  Set<String> _selectedFor(TimeEra era) =>
      (_selectedByEra[era.key] ?? const <String>[]).toSet();

  bool _isSelected(TimeEra era, String key) =>
      _lockedWatched.contains(key) ||
      (_selectedByEra[era.key]?.contains(key) ?? false);

  int get _rememberedCount {
    final keys = <String>{..._lockedWatched};
    for (final list in _selectedByEra.values) {
      keys.addAll(list);
    }
    return keys.length;
  }

  Map<String, List<String>> _copySelection() => <String, List<String>>{
    for (final entry in _selectedByEra.entries)
      entry.key: List<String>.of(entry.value),
  };

  OnboardingState _onboardingWithSelection() {
    final base =
        ref.read(appSettingsProvider).value?.onboarding ??
        const OnboardingState();
    return base.copyWith(
      started: true,
      eraIndex: _eraIndex,
      selectedByEra: _copySelection(),
    );
  }

  Future<void> _persistSelection() {
    return ref
        .read(appSettingsProvider.notifier)
        .setOnboarding(_onboardingWithSelection());
  }

  Future<List<TmdbTitle>> _futureForEra(TimeEra era) {
    final cacheKey = '${era.key}|${_favoriteGenres.join(',')}';
    return _eraFutures.putIfAbsent(
      cacheKey,
      () => ref
          .read(timeMachineServiceProvider)
          .eraTitles(era, favoriteGenreIds: _favoriteGenres),
    );
  }

  void _retryEra(TimeEra era) {
    setState(() {
      _eraFutures.remove('${era.key}|${_favoriteGenres.join(',')}');
    });
  }

  Future<void> _goToEra(int index) async {
    if (index < 0 || index >= _eras.length || index == _eraIndex) return;
    setState(() => _eraIndex = index);
    await _persistSelection();
  }

  Future<void> _nextOrFinish() async {
    if (_saving) return;
    if (_eraIndex >= _eras.length - 1) {
      await _finish();
      return;
    }
    await _goToEra(_eraIndex + 1);
  }

  Future<void> _toggleTitle(TimeEra era, TmdbTitle title) async {
    if (_saving) return;
    final key = title.key;
    if (_busyKeys.contains(key)) return;
    if (_lockedWatched.contains(key)) {
      showAppSnackBar(context, '“${title.title}” is already in your library.');
      return;
    }

    final selected = _selectedFor(era);
    final wasSelected = selected.contains(key);
    _busyKeys.add(key);

    // Optimistic UI: the poster and counter react on the same frame.
    setState(() {
      final next = Set<String>.of(selected);
      if (wasSelected) {
        next.remove(key);
      } else {
        next.add(key);
      }
      _selectedByEra = <String, List<String>>{
        ..._selectedByEra,
        era.key: next.toList(),
      };
    });

    final actions = ref.read(libraryActionsProvider);
    try {
      if (!wasSelected) {
        await actions.markWatchedFromSummary(
          title,
          watchYear: era.watchYear,
          watchAge: era.midpointAge,
        );
      } else {
        final previous = _preexisting[key];
        if (previous == null || previous.source == 'onboarding') {
          await actions.restore(
            null,
            tmdbId: title.id,
            mediaType: title.mediaType,
          );
        } else {
          await actions.restore(
            previous,
            tmdbId: title.id,
            mediaType: title.mediaType,
          );
          if (previous.status == EntryStatus.watched && mounted) {
            setState(() => _lockedWatched.add(key));
          }
        }
      }
      await _persistSelection();
    } catch (_) {
      if (!mounted) {
        _busyKeys.remove(key);
        return;
      }
      // Roll the optimistic toggle back.
      setState(() {
        final next = Set<String>.of(_selectedFor(era));
        if (wasSelected) {
          next.add(key);
        } else {
          next.remove(key);
        }
        _selectedByEra = <String, List<String>>{
          ..._selectedByEra,
          era.key: next.toList(),
        };
        _busyKeys.remove(key);
      });
      showAppSnackBar(context, 'Couldn’t save that title. Try again.');
      return;
    }

    _busyKeys.remove(key);
    if (mounted) setState(() {});
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final onboarding =
        ref.read(appSettingsProvider).value?.onboarding ??
        const OnboardingState();
    await ref
        .read(appSettingsProvider.notifier)
        .setOnboarding(
          onboarding.copyWith(
            started: true,
            completed: true,
            skipped: false,
            eraIndex: _eraIndex,
            selectedByEra: _copySelection(),
          ),
        );
    unawaited(triggerEnrichment(ref));
    if (!mounted) return;
    context.go('/for-you');
  }

  Future<void> _skip() async {
    if (_saving) return;
    setState(() => _saving = true);
    final onboarding =
        ref.read(appSettingsProvider).value?.onboarding ??
        const OnboardingState();
    await ref
        .read(appSettingsProvider.notifier)
        .setOnboarding(
          onboarding.copyWith(
            skipped: true,
            completed: false,
            eraIndex: _eraIndex,
            selectedByEra: _copySelection(),
          ),
        );
    unawaited(triggerEnrichment(ref));
    if (!mounted) return;
    context.go('/for-you');
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(appSettingsProvider);
    if (!_initialized) {
      final settings = settingsAsync.value;
      if (settings != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _initialize(settings);
        });
      }
      return Scaffold(
        body: ReelbackAmbient(
          child: Center(
            child: settingsAsync.hasError
                ? ErrorState(
                    title: 'Couldn’t open your settings',
                    message: 'Restart Reelback and try again.',
                    onRetry: () => ref.invalidate(appSettingsProvider),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    }
    return _showProfile ? _buildProfile(context) : _buildEras(context);
  }

  Widget _buildProfile(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final genresAsync = ref.watch(timeMachineGenresProvider);
    return Scaffold(
      body: ReelbackAmbient(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  0,
                ),
                child: Row(
                  children: <Widget>[
                    const ReelbackMark(size: 34, glow: false),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text('Time Machine', style: texts.titleLarge),
                    ),
                    TextButton(
                      key: const Key('tm-skip'),
                      onPressed: _saving ? null : _skip,
                      child: const Text('Skip for now'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const Key('tm-profile'),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.md,
                    AppSpacing.page,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'Let’s set the dial',
                        style: texts.headlineMedium?.copyWith(
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Tell us when you were born and what you love. '
                        'We’ll rebuild your movie memory era by era.',
                        style: texts.bodyMedium?.copyWith(color: tokens.muted),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TextField(
                        key: const Key('tm-year'),
                        controller: _yearController,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) {
                          if (_yearError != null) {
                            setState(() => _yearError = null);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Birth year',
                          hintText: 'e.g. 1994',
                          prefixIcon: const Icon(Icons.cake_outlined),
                          counterText: '',
                          errorText: _yearError,
                          errorMaxLines: 2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _SectionTitle(
                        title: 'Languages you watch',
                        subtitle:
                            'Pick every language you’re comfortable with.',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: languageOptions.map((option) {
                          final selected = _languages.contains(option.code);
                          return FilterChip(
                            key: Key('tm-lang-${option.code}'),
                            label: Text(option.name),
                            selected: selected,
                            onSelected: (_) => _toggleLanguage(option.code),
                          );
                        }).toList(),
                      ),
                      if (_languageError != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _languageError!,
                          key: const Key('tm-language-error'),
                          style: texts.bodySmall?.copyWith(
                            color: tokens.danger,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      _SectionTitle(
                        title: 'Favourite genres',
                        subtitle:
                            'Optional — used to suggest titles you’ll love.',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      genresAsync.when(
                        data: (genres) {
                          if (genres.isEmpty) {
                            return Text(
                              'Genres aren’t available right now. You can '
                              'continue without picking any.',
                              key: const Key('tm-genres-unavailable'),
                              style: texts.bodySmall?.copyWith(
                                color: tokens.muted,
                              ),
                            );
                          }
                          return Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: genres.map((genre) {
                              final selected = _genreIds.contains(genre.id);
                              return FilterChip(
                                key: Key('tm-genre-${genre.id}'),
                                label: Text(genre.name),
                                selected: selected,
                                onSelected: (_) => _toggleGenre(genre),
                              );
                            }).toList(),
                          );
                        },
                        loading: () => const Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          ),
                        ),
                        error: (_, _) => Text(
                          'Genres aren’t available right now. You can continue '
                          'without picking any.',
                          style: texts.bodySmall?.copyWith(color: tokens.muted),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _SectionTitle(
                        title: 'Country',
                        subtitle: 'Where you usually watch.',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DropdownButtonFormField<String>(
                        key: const Key('tm-country'),
                        initialValue: _country,
                        isExpanded: true,
                        menuMaxHeight: 360,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.public_rounded),
                        ),
                        items: countryOptions
                            .map(
                              (option) => DropdownMenuItem<String>(
                                value: option.code,
                                child: Text(
                                  option.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _country = value);
                        },
                      ),
                      if (_birthYear != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Ages and eras are built from your birth year. '
                          'You can change this later.',
                          style: texts.bodySmall?.copyWith(color: tokens.muted),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton.icon(
                        key: const Key('tm-profile-continue'),
                        onPressed: _saving ? null : _continueFromProfile,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        icon: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                ),
                              )
                            : const Icon(Icons.history_rounded),
                        label: const Text('Start the Time Machine'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEras(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final era = _era;
    final last = _eraIndex >= _eras.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
                0,
              ),
              child: Row(
                children: <Widget>[
                  IconButton(
                    key: const Key('tm-edit-profile'),
                    tooltip: 'Edit profile',
                    onPressed: _saving
                        ? null
                        : () => setState(() => _showProfile = true),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const ReelbackMark(size: 28, glow: false),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text('Time Machine', style: texts.titleLarge),
                  ),
                  TextButton(
                    key: const Key('tm-skip'),
                    onPressed: _saving ? null : _skip,
                    child: const Text('Done for now'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                itemCount: _eras.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final item = _eras[index];
                  return ChoiceChip(
                    key: Key('tm-era-chip-$index'),
                    label: Text(item.label),
                    selected: index == _eraIndex,
                    onSelected: _saving ? null : (_) => _goToEra(index),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.xs,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          era.label,
                          key: const Key('tm-era-title'),
                          style: texts.headlineMedium?.copyWith(
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          era.subtitle,
                          style: texts.bodyMedium?.copyWith(
                            color: tokens.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    key: const Key('tm-counter'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + AppSpacing.xxs,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.accent.withValues(alpha: 0.14),
                      borderRadius: AppRadius.rPill,
                      border: Border.all(
                        color: tokens.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: tokens.accent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '$_rememberedCount remembered',
                          style: texts.labelMedium?.copyWith(
                            color: tokens.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xs,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'Tap everything you’ve seen. Titles released ${era.yearRange} '
                  'were saved to ${era.label}.',
                  style: texts.bodySmall?.copyWith(color: tokens.muted),
                ),
              ),
            ),
            Expanded(child: _buildEraGrid(era)),
            _buildEraFooter(last),
          ],
        ),
      ),
    );
  }

  Widget _buildEraGrid(TimeEra era) {
    final future = _futureForEra(era);
    return FutureBuilder<List<TmdbTitle>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(key: Key('tm-loading')),
          );
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = error is TmdbException
              ? error.message
              : 'Check your connection and try again.';
          return ErrorState(
            key: const Key('tm-error'),
            title: 'Couldn’t load this era',
            message: message,
            onRetry: () => _retryEra(era),
          );
        }
        final titles = snapshot.data ?? const <TmdbTitle>[];
        if (titles.isEmpty) {
          return const EmptyState(
            key: Key('tm-empty'),
            icon: Icons.movie_filter_outlined,
            title: 'No titles found',
            message: 'Try another era or come back when you’re online.',
            compact: true,
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            const spacing = AppSpacing.sm;
            const columns = 3;
            final tileWidth =
                (constraints.maxWidth -
                    AppSpacing.page * 2 -
                    spacing * (columns - 1)) /
                columns;
            return GridView.builder(
              key: const Key('tm-grid'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xs,
                AppSpacing.page,
                AppSpacing.lg,
              ),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: spacing,
                mainAxisSpacing: AppSpacing.md,
                mainAxisExtent: tileWidth * 1.5 + 66,
              ),
              itemCount: titles.length,
              itemBuilder: (context, index) {
                final title = titles[index];
                final selected = _isSelected(era, title.key);
                final year = title.releaseYear;
                final kind = title.mediaType == MediaType.tv ? 'TV' : 'Movie';
                return PosterTile(
                  key: Key('tm-tile-${title.key}'),
                  posterPath: title.posterPath,
                  title: title.title,
                  subtitle: year == null ? kind : '$year · $kind',
                  selected: selected,
                  onTap: () => _toggleTitle(era, title),
                  badge: selected
                      ? Container(
                          key: Key('tm-check-${title.key}'),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: context.tokens.accent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: context.tokens.background,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: context.tokens.onAccent,
                          ),
                        )
                      : null,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEraFooter(bool last) {
    final tokens = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.background,
        border: Border(top: BorderSide(color: tokens.outline)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            if (_eraIndex > 0) ...<Widget>[
              OutlinedButton(
                key: const Key('tm-prev'),
                onPressed: _saving ? null : () => _goToEra(_eraIndex - 1),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 52),
                ),
                child: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: FilledButton(
                key: const Key('tm-next'),
                onPressed: _saving ? null : _nextOrFinish,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : Text(last ? 'Finish' : 'Next era'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: context.texts.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle!,
            style: context.texts.bodySmall?.copyWith(color: tokens.muted),
          ),
        ],
      ],
    );
  }
}
