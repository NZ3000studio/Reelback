import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../state/providers.dart';

class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final texts = context.texts;
    final onboarding =
        ref.watch(appSettingsProvider).value?.onboarding ??
        const OnboardingState();
    final watchedCount = ref
        .watch(watchedEntriesProvider)
        .maybeWhen(data: (entries) => entries.length, orElse: () => 0);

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
        ],
      ),
    );
  }
}
