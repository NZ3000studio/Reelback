import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/profile_options.dart';
import '../../state/providers.dart';

/// Settings: profile, theme, grid density, metadata refresh, onboarding,
/// clearing the library and replacing the TMDB token.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _yearController = TextEditingController();
  bool _initialized = false;
  Set<String> _languages = <String>{'en'};
  String _country = 'US';
  Set<int> _genreIds = <int>{};
  List<String> _genreNames = <String>[];
  String? _yearError;
  String? _languageError;

  bool _refreshing = false;
  int _refreshed = 0;
  int _refreshTotal = 0;

  @override
  void dispose() {
    _yearController.dispose();
    super.dispose();
  }

  void _initializeFrom(UserProfile profile) {
    if (_initialized) return;
    _initialized = true;
    _yearController.text = profile.birthYear?.toString() ?? '';
    _languages = profile.languageCodes.toSet();
    _country = profile.countryCode;
    _genreIds = profile.favoriteGenreIds.toSet();
    _genreNames = profile.favoriteGenreNames.toList();
  }

  void _toggleLanguage(String code) {
    setState(() {
      if (!_languages.add(code)) _languages.remove(code);
      _languageError = null;
    });
  }

  Future<void> _saveProfile(Map<int, String> genreMap) async {
    final rawYear = _yearController.text.trim();
    final year = int.tryParse(rawYear);
    final currentYear = DateTime.now().year;
    String? yearError;
    if (rawYear.isEmpty) {
      yearError = 'Enter your birth year.';
    } else if (year == null || year < 1900 || year > currentYear) {
      yearError = 'Enter a birth year between 1900 and $currentYear.';
    }
    final languageError = _languages.isEmpty
        ? 'Pick at least one language.'
        : null;
    setState(() {
      _yearError = yearError;
      _languageError = languageError;
    });
    if (yearError != null || languageError != null) return;

    final names = genreMap.isEmpty
        ? _genreNames
        : <String>[
            for (final id in _genreIds)
              if (genreMap[id] != null) genreMap[id]!,
          ];
    final profile = UserProfile(
      birthYear: year,
      languageCodes: _languages.toList()..sort(),
      countryCode: _country,
      favoriteGenreIds: _genreIds.toList()..sort(),
      favoriteGenreNames: names,
    );
    await ref.read(appSettingsProvider.notifier).setProfile(profile);
    if (!mounted) return;
    setState(() => _genreNames = names);
    showAppSnackBar(context, 'Profile saved.');
  }

  Future<void> _refreshMetadata() async {
    if (_refreshing) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Refresh metadata?',
      message:
          'Reelback will fetch fresh details, posters and ratings from TMDB for your watched and watchlisted titles. This can take a moment on a large library.',
      confirmLabel: 'Refresh',
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _refreshing = true;
      _refreshed = 0;
      _refreshTotal = 0;
    });
    try {
      final region =
          ref.read(appSettingsProvider).value?.profile.countryCode ?? 'US';
      final count = await ref
          .read(enrichmentServiceProvider)
          .refreshAll(
            region: region,
            onProgress: (done, total) {
              if (!mounted) return;
              setState(() {
                _refreshed = done;
                _refreshTotal = total;
              });
            },
          );
      if (!mounted) return;
      showAppSnackBar(
        context,
        count == 0
            ? 'Nothing needed refreshing.'
            : 'Refreshed $count ${count == 1 ? 'title' : 'titles'}.',
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Couldn’t refresh metadata. Check your connection and try again.',
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _setNotifications(bool enabled) async {
    final ok = await setAirDateNotificationsEnabled(ref, enabled);
    if (!mounted) return;
    if (!ok) {
      showAppSnackBar(
        context,
        'Notifications are blocked. Allow them for Reelback in Android Settings → Apps → Reelback → Notifications.',
      );
      return;
    }
    showAppSnackBar(
      context,
      enabled
          ? 'Air-date reminders on · one at 9:00 AM on each episode or release date.'
          : 'Air-date reminders off.',
    );
  }

  Future<void> _clearLibrary() async {
    final total =
        ref.read(allEntriesProvider).value?.length ??
        (await ref.read(libraryRepositoryProvider).all()).length;
    if (!mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Clear your library?',
      message:
          'This removes $total ${total == 1 ? 'title' : 'titles'}, your custom lists and saved filters from this device. Your profile, theme and settings stay. This can’t be undone.',
      confirmLabel: 'Clear library',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(libraryRepositoryProvider).clearAll();
    if (!mounted) return;
    showAppSnackBar(context, 'Library cleared.');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    final settingsAsync = ref.watch(appSettingsProvider);
    final settings = settingsAsync.value;
    if (settings != null) _initializeFrom(settings.profile);
    final genreMap = ref.watch(genreMapProvider).value ?? const <int, String>{};
    final themeMode = ref.watch(themeModeProvider);
    final density = settings?.gridDensity ?? 3;
    final listView = settings?.listView ?? false;
    final entriesCount = ref.watch(allEntriesProvider).value?.length;

    if (settings == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: settingsAsync.hasError
            ? ErrorState(
                message: 'Could not load your settings.',
                onRetry: () => ref.invalidate(appSettingsProvider),
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }

    final genreIds = genreMap.keys.toList()
      ..sort((a, b) => genreMap[a]!.compareTo(genreMap[b]!));

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: <Widget>[
          const _SettingsSectionTitle(
            title: 'Profile',
            subtitle: 'Used for ages, eras and suggestions.',
          ),
          AppCard(
            key: const Key('settings-profile'),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  key: const Key('settings-birth-year'),
                  controller: _yearController,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: InputDecoration(
                    labelText: 'Birth year',
                    prefixIcon: const Icon(Icons.cake_outlined),
                    counterText: '',
                    errorText: _yearError,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Languages you watch in', style: texts.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final option in languageOptions)
                      FilterChip(
                        key: Key('settings-lang-${option.code}'),
                        label: Text(option.name),
                        selected: _languages.contains(option.code),
                        onSelected: (_) => _toggleLanguage(option.code),
                      ),
                  ],
                ),
                if (_languageError != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _languageError!,
                    key: const Key('settings-language-error'),
                    style: texts.bodySmall?.copyWith(color: tokens.danger),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text('Favourite genres', style: texts.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                if (genreMap.isEmpty)
                  Text(
                    _genreNames.isNotEmpty
                        ? 'Saved genres: ${_genreNames.join(', ')}. Connect to the internet to change them.'
                        : 'Genres load when you’re online — connect once to pick favourites.',
                    key: const Key('settings-genres-unavailable'),
                    style: texts.bodySmall?.copyWith(color: tokens.muted),
                  )
                else
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      for (final id in genreIds)
                        FilterChip(
                          key: Key('settings-genre-$id'),
                          label: Text(genreMap[id]!),
                          selected: _genreIds.contains(id),
                          onSelected: (_) => setState(() {
                            if (!_genreIds.add(id)) _genreIds.remove(id);
                          }),
                        ),
                    ],
                  ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  key: const Key('settings-country'),
                  initialValue: _country,
                  isExpanded: true,
                  menuMaxHeight: 360,
                  decoration: const InputDecoration(
                    labelText: 'Country for streaming',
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
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('settings-save-profile'),
                    onPressed: () => _saveProfile(genreMap),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text('Save profile'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const _SettingsSectionTitle(
            title: 'Look',
            subtitle: 'Theme and how your library is laid out.',
          ),
          AppCard(
            key: const Key('settings-theme-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Theme', style: texts.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                for (final mode in AppThemeMode.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: Key('settings-theme-${mode.storageKey}'),
                        borderRadius: AppRadius.rSm,
                        onTap: () => ref
                            .read(appSettingsProvider.notifier)
                            .setThemeMode(mode),
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: AppSpacing.touch,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.rSm,
                            border: Border.all(
                              color: themeMode == mode
                                  ? tokens.accent
                                  : tokens.outline,
                            ),
                            color: themeMode == mode
                                ? tokens.accent.withValues(alpha: 0.1)
                                : Colors.transparent,
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                switch (mode) {
                                  AppThemeMode.dark => Icons.dark_mode_rounded,
                                  AppThemeMode.black => Icons.contrast_rounded,
                                  AppThemeMode.light =>
                                    Icons.light_mode_rounded,
                                },
                                size: 20,
                                color: themeMode == mode
                                    ? tokens.accent
                                    : tokens.muted,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  mode.label,
                                  style: texts.bodyMedium,
                                ),
                              ),
                              if (themeMode == mode)
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 20,
                                  color: tokens.accent,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            key: const Key('settings-density-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Library grid density',
                        style: texts.titleSmall,
                      ),
                    ),
                    Text(
                      '$density columns',
                      key: const Key('settings-density-label'),
                      style: texts.labelMedium?.copyWith(color: tokens.accent),
                    ),
                  ],
                ),
                Slider(
                  key: const Key('settings-grid-density'),
                  value: density.clamp(2, 6).toDouble(),
                  min: 2,
                  max: 6,
                  divisions: 4,
                  label: '$density columns',
                  onChanged: (value) => ref
                      .read(appSettingsProvider.notifier)
                      .setGridDensity(value.round()),
                ),
                SwitchListTile(
                  key: const Key('settings-list-view'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('List view in Library'),
                  subtitle: const Text(
                    'Show titles as a compact list instead of a poster grid.',
                  ),
                  value: listView,
                  onChanged: (value) =>
                      ref.read(appSettingsProvider.notifier).setListView(value),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const _SettingsSectionTitle(
            title: 'Notifications',
            subtitle: 'Know when something you follow arrives.',
          ),
          AppCard(
            key: const Key('settings-notifications-card'),
            child: SwitchListTile(
              key: const Key('settings-air-notifications'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                settings.airDateNotifications
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_none_rounded,
                color: settings.airDateNotifications
                    ? tokens.accent
                    : tokens.muted,
              ),
              title: const Text('Air-date reminders'),
              subtitle: const Text(
                'One local notification at 9:00 AM on a tracked show’s next episode date or a watchlisted title’s release date.',
              ),
              value: settings.airDateNotifications,
              onChanged: _setNotifications,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const _SettingsSectionTitle(
            title: 'Library & data',
            subtitle: 'Refresh, replay or start over.',
          ),
          AppCard(
            child: Column(
              children: <Widget>[
                ListTile(
                  key: const Key('settings-refresh-metadata'),
                  contentPadding: EdgeInsets.zero,
                  leading: _refreshing
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded),
                  title: const Text('Refresh metadata'),
                  subtitle: Text(
                    _refreshing
                        ? 'Refreshing ${_refreshTotal == 0 ? '…' : '$_refreshed of $_refreshTotal'}'
                        : 'Re-fetch titles, posters and ratings from TMDB.',
                  ),
                  enabled: !_refreshing,
                  onTap: _refreshMetadata,
                ),
                if (_refreshing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: LinearProgressIndicator(
                      value: _refreshTotal == 0
                          ? null
                          : _refreshed / _refreshTotal,
                    ),
                  ),
                const Divider(),
                ListTile(
                  key: const Key('settings-rerun-onboarding'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history_rounded),
                  title: const Text('Reopen Time Machine'),
                  subtitle: const Text(
                    'Walk through your movie memory era by era again.',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/onboarding/time-machine'),
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings-replace-token'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.key_rounded),
                  title: const Text('Replace TMDB token'),
                  subtitle: const Text(
                    'Use a different Read Access Token. Stored securely on this device.',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/me/token'),
                ),
                const Divider(),
                ListTile(
                  key: const Key('settings-clear-library'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: tokens.danger,
                  ),
                  title: Text(
                    'Clear library',
                    style: texts.titleMedium?.copyWith(color: tokens.danger),
                  ),
                  subtitle: Text(
                    entriesCount == null
                        ? 'Remove every title and saved filter from this device.'
                        : 'Remove all $entriesCount titles and saved filters from this device.',
                  ),
                  onTap: _clearLibrary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Reelback · made for your own movie memory',
            style: texts.labelSmall?.copyWith(color: tokens.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionTitle extends StatelessWidget {
  const _SettingsSectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: texts.titleLarge),
          const SizedBox(height: AppSpacing.xxs),
          Text(subtitle, style: texts.bodySmall?.copyWith(color: tokens.muted)),
        ],
      ),
    );
  }
}
