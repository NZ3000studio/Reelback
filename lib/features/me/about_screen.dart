import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/common.dart';

const String tmdbAttribution =
    'This product uses the TMDB API but is not endorsed or certified by TMDB.';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _openLink(BuildContext context, String url) async {
    try {
      final opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        showAppSnackBar(context, 'Could not open the link.');
      }
    } catch (_) {
      if (context.mounted) {
        showAppSnackBar(context, 'Could not open the link.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final texts = context.texts;
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: <Widget>[
          Center(
            child: Column(
              children: <Widget>[
                const ReelbackMark(size: 72),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Reelback',
                  style: texts.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Every movie and show you’ve ever watched, in one place.',
                  style: texts.bodyMedium?.copyWith(color: tokens.muted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Version 1.0.0',
                  style: texts.labelSmall?.copyWith(color: tokens.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            key: const Key('about-tmdb'),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: AppRadius.rSm,
                      child: Image.asset(
                        'assets/brand/tmdb_logo.png',
                        width: 52,
                        height: 52,
                        semanticLabel: 'TMDB logo',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Metadata from TMDB', style: texts.titleMedium),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Titles, posters, casts, years and collections are fetched from The Movie Database.',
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
                  tmdbAttribution,
                  key: const Key('about-tmdb-attribution'),
                  style: texts.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    OutlinedButton.icon(
                      key: const Key('about-open-tmdb'),
                      onPressed: () =>
                          _openLink(context, 'https://www.themoviedb.org/'),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('themoviedb.org'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('about-open-tmdb-api'),
                      onPressed: () => _openLink(
                        context,
                        'https://developer.themoviedb.org/',
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('TMDB API'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            key: const Key('about-justwatch'),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.live_tv_rounded, color: tokens.accent),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text('Where to watch', style: texts.titleMedium),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Streaming availability data provided by JustWatch. Provider line-ups vary by country and change over time.',
                  key: const Key('about-justwatch-credit'),
                  style: texts.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  key: const Key('about-open-justwatch'),
                  onPressed: () =>
                      _openLink(context, 'https://www.justwatch.com/'),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('justwatch.com'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            key: const Key('about-privacy'),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.lock_rounded, color: tokens.accent),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Your data stays yours',
                        style: texts.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Your library, ratings, notes and watch dates live on this device. If you connect Google Drive, Reelback saves a backup file in your own Drive using access limited to files the app creates. There is no Reelback account, no analytics, and your TMDB token is kept in Android secure storage and is never included in backups.',
                  style: texts.bodyMedium?.copyWith(color: tokens.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Made with Flutter. Reelback is an independent app and is not affiliated with TMDB or JustWatch.',
            style: texts.bodySmall?.copyWith(color: tokens.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
