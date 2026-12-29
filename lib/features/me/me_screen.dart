import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../domain/profile_options.dart';
import '../../state/providers.dart';

class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final texts = context.texts;
    final settings = ref.watch(appSettingsProvider).value;
    final profile = settings?.profile ?? const UserProfile();
    final onboarding = settings?.onboarding ?? const OnboardingState();
    final watchedCount = ref
        .watch(watchedEntriesProvider)
        .maybeWhen(data: (entries) => entries.length, orElse: () => 0);
    final wantCount = ref
        .watch(watchlistEntriesProvider)
        .maybeWhen(data: (entries) => entries.length, orElse: () => 0);
    final totalHours = ref.watch(tasteDnaProvider).totalHours;

    final String actionLabel;
    final String statusText;
    if (onboarding.completed) {
      actionLabel = 'Open Time Machine';
      statusText = 'You’ve remembered $watchedCount titles so far.';
    } else if (onboarding.started) {
      actionLabel = 'Continue';
      statusText =
          'You’ve remembered $watchedCount titles so far. Pick up where you left off.';
    } else {
      actionLabel = 'Start';
      statusText =
          'Rebuild your movie memory era by era — childhood, teens, twenties and beyond.';
    }

    final languages = profile.languageCodes.isEmpty
        ? 'Not set'
        : profile.languageCodes.map(languageDisplayName).join(', ');
    final genres = profile.favoriteGenreNames.isEmpty
        ? 'None picked yet'
        : profile.favoriteGenreNames.join(', ');

    return Scaffold(
      appBar: AppBar(title: const Text('Me')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: <Widget>[
          AppCard(
            key: const Key('me-profile'),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: tokens.accent.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_rounded,
                        color: tokens.accent,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Your movie memory', style: texts.titleLarge),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            profile.birthYear == null
                                ? 'Add your birth year to see ages on your timeline.'
                                : 'Born ${profile.birthYear} · ${profile.currentAge ?? 0} years young',
                            key: const Key('me-profile-birth'),
                            style: texts.bodySmall?.copyWith(
                              color: tokens.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      key: const Key('me-edit-profile'),
                      onPressed: () => context.push('/me/settings'),
                      child: const Text('Edit'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _ProfileStat(
                        value: '$watchedCount',
                        label: watchedCount == 1 ? 'watched' : 'watched',
                      ),
                    ),
                    Expanded(
                      child: _ProfileStat(
                        value: '$wantCount',
                        label: 'on watchlist',
                      ),
                    ),
                    Expanded(
                      child: _ProfileStat(
                        value: formatHours(totalHours),
                        label: 'watched time',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Divider(color: tokens.outline),
                const SizedBox(height: AppSpacing.sm),
                _ProfileLine(label: 'Languages', value: languages),
                _ProfileLine(
                  label: 'Country',
                  value: countryDisplayName(profile.countryCode),
                ),
                _ProfileLine(label: 'Favourite genres', value: genres),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            key: const Key('me-time-machine-card'),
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
                      child: Icon(Icons.history_rounded, color: tokens.accent),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Time Machine', style: texts.titleLarge),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            onboarding.needsAttention &&
                                    !onboarding.started &&
                                    !onboarding.skipped
                                ? 'Not started yet'
                                : 'Era by era',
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
                Text(
                  statusText,
                  style: texts.bodyMedium?.copyWith(color: tokens.muted),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  key: const Key('me-time-machine'),
                  onPressed: () => context.push('/onboarding/time-machine'),
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(actionLabel),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Your movie memory',
            subtitle: 'Turn your library into stories and picks.',
          ),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.98,
            children: <Widget>[
              _FeatureCard(
                key: const Key('me-recommendations'),
                icon: Icons.recommend_rounded,
                title: 'Recommended for you',
                subtitle: 'Because you loved… rows',
                onTap: () => context.push('/recommendations'),
              ),
              _FeatureCard(
                key: const Key('me-life'),
                icon: Icons.timeline_rounded,
                title: 'My Life in Movies',
                subtitle: 'Your timeline by age and year',
                onTap: () => context.push('/me/life'),
              ),
              _FeatureCard(
                key: const Key('me-taste'),
                icon: Icons.biotech_rounded,
                title: 'Taste DNA',
                subtitle: 'Hours, genres, actors & decades',
                onTap: () => context.push('/me/taste'),
              ),
              _FeatureCard(
                key: const Key('me-unfinished'),
                icon: Icons.task_alt_rounded,
                title: 'Unfinished Business',
                subtitle: 'Missing sequels & seasons',
                onTap: () => context.push('/me/unfinished'),
              ),
              _FeatureCard(
                key: const Key('me-lists'),
                icon: Icons.playlist_play_rounded,
                title: 'My Lists',
                subtitle: 'Custom lists & progress',
                onTap: () => context.push('/lists'),
              ),
              _FeatureCard(
                key: const Key('me-watchlist'),
                icon: Icons.nightlight_round_rounded,
                title: 'Tonight’s Pick',
                subtitle: 'Pick from your watchlist',
                onTap: () => context.go('/watchlist'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Your data',
            subtitle: 'Bring history in, or take it with you.',
          ),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: <Widget>[
                ListTile(
                  key: const Key('me-import'),
                  leading: const Icon(Icons.file_upload_outlined),
                  title: const Text('Import watch history'),
                  subtitle: const Text('IMDb, Letterboxd or Netflix CSV'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/me/import'),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const Key('me-backup'),
                  leading: const Icon(Icons.backup_rounded),
                  title: const Text('Backup & restore'),
                  subtitle: const Text(
                    'Automatic Android backup or a JSON file',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/me/backup'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: <Widget>[
                ListTile(
                  key: const Key('me-settings'),
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Settings'),
                  subtitle: const Text('Profile, theme, layout, token'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/me/settings'),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const Key('me-about'),
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('About'),
                  subtitle: const Text('TMDB and JustWatch credits'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/me/about'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          style: texts.titleLarge?.copyWith(color: tokens.accent),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          label,
          style: texts.labelSmall?.copyWith(color: tokens.muted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ProfileLine extends StatelessWidget {
  const _ProfileLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: texts.bodySmall?.copyWith(color: tokens.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: texts.bodyMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tokens.accent.withValues(alpha: 0.14),
              borderRadius: AppRadius.rSm,
            ),
            child: Icon(icon, color: tokens.accent, size: 21),
          ),
          const Spacer(),
          Text(
            title,
            style: texts.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: texts.bodySmall?.copyWith(color: tokens.muted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Icon(Icons.arrow_forward_rounded, size: 16, color: tokens.accent),
        ],
      ),
    );
  }
}
