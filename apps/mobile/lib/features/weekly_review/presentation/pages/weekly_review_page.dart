import 'package:flutter/material.dart';

import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_info_disclosure.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../domain/weekly_review.dart';
import 'package:my_life_graph/composition/weekly_review_providers.dart';

class WeeklyReviewPage extends ConsumerStatefulWidget {
  const WeeklyReviewPage({super.key});

  @override
  ConsumerState<WeeklyReviewPage> createState() => _WeeklyReviewPageState();
}

class _WeeklyReviewPageState extends ConsumerState<WeeklyReviewPage> {
  bool _isGenerating = false;
  String? _generationError;

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(latestWeeklyReviewProvider);
    return AppPage(
      title: 'Weekly review',
      maxWidth: 760,
      compactHeader: true,
      backFallback: AppRoutes.dashboard,
      actions: [
        IconButton(
          tooltip: 'Retry weekly review',
          onPressed: _isGenerating
              ? null
              : () => ref.invalidate(latestWeeklyReviewProvider),
          icon: const Icon(AppIcons.refresh),
        ),
      ],
      children: [
        value.when(
          loading: () => const AppCard(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
          error: (_, __) => _ReviewReadError(
            onRetry: () => ref.invalidate(latestWeeklyReviewProvider),
          ),
          data: _buildFeed,
        ),
      ],
    );
  }

  Widget _buildFeed(WeeklyReviewFeed feed) {
    if (feed.origin == WeeklyReviewOrigin.localDemo) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly review unavailable',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Weekly reviews are available after you sign in with a synced account.',
            ),
          ],
        ),
      );
    }
    return switch (feed.freshness) {
      WeeklyReviewFreshness.notReady => _NotReadyReviewCard(feed: feed),
      WeeklyReviewFreshness.missing => _MissingReviewCard(
        feed: feed,
        isGenerating: _isGenerating,
        generationError: _generationError,
        onGenerate: () => _generate(feed, force: false),
      ),
      WeeklyReviewFreshness.current ||
      WeeklyReviewFreshness.stale => _CurrentReview(
        feed: feed,
        isGenerating: _isGenerating,
        generationError: _generationError,
        onRefresh: () => _generate(feed, force: true),
      ),
    };
  }

  Future<void> _generate(WeeklyReviewFeed feed, {required bool force}) async {
    if (_isGenerating) return;
    setState(() {
      _isGenerating = true;
      _generationError = null;
    });
    try {
      await ref
          .read(weeklyReviewRepositoryProvider)
          .generate(periodKey: feed.periodKey, force: force);
      ref.invalidate(latestWeeklyReviewProvider);
    } catch (_) {
      if (mounted) {
        setState(() {
          _generationError =
              'Weekly review could not be refreshed. Existing content was kept.';
        });
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }
}

class _ReviewReadError extends StatelessWidget {
  const _ReviewReadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly review unavailable',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'The review could not be loaded. Check your connection and try again.',
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(AppIcons.refresh),
            label: const Text('Retry weekly review'),
          ),
        ],
      ),
    );
  }
}

class _NotReadyReviewCard extends StatelessWidget {
  const _NotReadyReviewCard({required this.feed});

  final WeeklyReviewFeed feed;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly review not ready',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(_periodLabel(feed)),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Not enough activity last week. Keep logging tasks, habits, Focus or recovery.',
          ),
        ],
      ),
    );
  }
}

class _MissingReviewCard extends StatelessWidget {
  const _MissingReviewCard({
    required this.feed,
    required this.isGenerating,
    required this.generationError,
    required this.onGenerate,
  });

  final WeeklyReviewFeed feed;
  final bool isGenerating;
  final String? generationError;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No weekly review yet',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(_periodLabel(feed)),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Review saved activity without changing tasks, habits or your calendar.',
          ),
          if (generationError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              generationError!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: isGenerating ? null : onGenerate,
            icon: isGenerating
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(AppIcons.factCheckOutlined),
            label: Text(isGenerating ? 'Creating…' : 'Create weekly review'),
          ),
        ],
      ),
    );
  }
}

class _CurrentReview extends StatelessWidget {
  const _CurrentReview({
    required this.feed,
    required this.isGenerating,
    required this.generationError,
    required this.onRefresh,
  });

  final WeeklyReviewFeed feed;
  final bool isGenerating;
  final String? generationError;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final review = feed.review!;
    final stale = feed.freshness == WeeklyReviewFreshness.stale;
    return Column(
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  Text(
                    'Last week',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  AppStatusPill(
                    label: stale ? 'Needs update' : 'Up to date',
                    tone: stale
                        ? AppStatusTone.attention
                        : AppStatusTone.success,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _periodLabel(feed),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.visualTokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(review.narrative),
              AppInfoDisclosure(
                topic: 'How this review is created',
                description:
                    'The review summarizes saved activity with fixed rules. It never changes tasks, habits, or calendar items.',
                keyPrefix: 'weekly-review-info',
                headerBuilder: (context, info) => Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_qualityLabel(review.dataQuality)} data quality',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: context.visualTokens.textSecondary,
                            ),
                      ),
                    ),
                    info,
                  ],
                ),
              ),
              if (stale) ...[
                const SizedBox(height: AppSpacing.md),
                const AppStatePanel(
                  title: 'Review needs an update',
                  message:
                      'Activity changed. Update it to see the current weekly facts.',
                  tone: AppStatusTone.attention,
                  icon: AppIcons.updateOutlined,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _WeeklyFactsCard(
          facts: review.facts,
          isGenerating: isGenerating,
          generationError: generationError,
          onRefresh: onRefresh,
        ),
      ],
    );
  }
}

class _WeeklyFactsCard extends StatelessWidget {
  const _WeeklyFactsCard({
    required this.facts,
    required this.isGenerating,
    required this.generationError,
    required this.onRefresh,
  });

  final WeeklyReviewFacts facts;

  final bool isGenerating;
  final String? generationError;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FactTile(
            icon: AppIcons.taskAltOutlined,
            label: 'Tasks completed',
            value: '${facts.tasks.completed}',
          ),
          _FactTile(
            icon: AppIcons.eventRepeatOutlined,
            label: 'Carried over',
            value: [
              '${facts.tasks.carried}',
              if (facts.tasks.overdueCarried > 0)
                '${facts.tasks.overdueCarried} overdue',
            ].join(' · '),
          ),
          _FactTile(
            icon: AppIcons.timerOutlined,
            label: 'Focus',
            value:
                '${facts.focus.completedSessions} completed · ${facts.focus.actualMinutes} min',
          ),
          _FactTile(
            icon: AppIcons.selfImprovementOutlined,
            label: 'Recovery days',
            value: facts.recovery.observedDays == 0
                ? 'No data'
                : '${facts.recovery.recoveryDays}/${facts.recovery.observedDays} observed',
          ),
          const Divider(height: AppSpacing.md),
          _HabitBreakdown(habits: facts.habits),
          if (generationError != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              generationError!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const Divider(height: AppSpacing.md),
          TextButton.icon(
            onPressed: isGenerating ? null : onRefresh,
            icon: isGenerating
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(AppIcons.refresh),
            label: Text(isGenerating ? 'Updating…' : 'Update weekly review'),
          ),
        ],
      ),
    );
  }
}

class _HabitBreakdown extends StatelessWidget {
  const _HabitBreakdown({required this.habits});
  final WeeklyHabitFacts habits;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final statuses = [
      if (habits.recoveryOpen > 0)
        '${habits.recoveryOpen} open on recovery days',
      if (habits.unknown > 0) '${habits.unknown} unknown',
    ];
    return ExpansionTile(
      key: const ValueKey('weekly-habits'),
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      leading: AppMenuIcon(
        AppIcons.repeatOutlined,
        color: context.visualTokens.brand,
      ),
      title: Text('Habits', style: text.titleMedium),
      subtitle: Text(
        [
          '${habits.completed} completed · ${habits.scheduledOpportunities} scheduled',
          if (statuses.isNotEmpty) statuses.join(' · '),
        ].join('\n'),
        style: text.bodySmall?.copyWith(
          color: context.visualTokens.textSecondary,
        ),
      ),
      children: [
        _FactTile(label: 'Completed', value: '${habits.completed}'),
        _FactTile(label: 'Skipped', value: '${habits.skipped}'),
        _FactTile(label: 'Missed', value: '${habits.missed}'),
        _FactTile(
          label: 'Open on recovery days',
          value: '${habits.recoveryOpen}',
        ),
        _FactTile(label: 'Unknown', value: '${habits.unknown}'),
        _FactTile(
          label: 'Habit settings',
          value:
              '${habits.stableDefinitions} unchanged · ${habits.changedDefinitions} changed',
        ),
      ],
    );
  }
}

class _FactTile extends StatelessWidget {
  const _FactTile({this.icon, required this.label, required this.value});

  final IconData? icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          if (icon != null) ...[
            AppMenuIcon(icon!, color: context.visualTokens.brand),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.visualTokens.textSecondary,
                  ),
                ),
                Text(value, style: theme.textTheme.titleSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _periodLabel(WeeklyReviewFeed feed) =>
    '${DateFormat.MMMd().format(feed.startsOn)}–'
    '${DateFormat.yMMMd().format(feed.endsOn)} · ${feed.timezone}';

String _qualityLabel(WeeklyReviewDataQuality quality) => switch (quality) {
  WeeklyReviewDataQuality.insufficient => 'Insufficient',
  WeeklyReviewDataQuality.partial => 'Partial',
  WeeklyReviewDataQuality.sufficient => 'Sufficient',
};
