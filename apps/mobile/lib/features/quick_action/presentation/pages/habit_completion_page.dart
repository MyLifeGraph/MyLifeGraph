import 'package:flutter/material.dart';

import 'package:my_life_graph/core/constants/app_radii.dart';

import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../composition/projection_refresh_providers.dart';
import '../../../../composition/habit_action_providers.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_page.dart';
import 'package:my_life_graph/composition/profile_local_date_providers.dart';
import '../../domain/habit_v1.dart';
import 'habit_list_state.dart';

class HabitCompletionPage extends ConsumerStatefulWidget {
  const HabitCompletionPage({super.key});

  @override
  ConsumerState<HabitCompletionPage> createState() =>
      _HabitCompletionPageState();
}

class _HabitCompletionPageState extends HabitListState<HabitCompletionPage> {
  _HabitCompletionPageState() : super(HabitListKind.today);

  final Set<String> _savingHabitIds = {};

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(profileLocalDateSourceProvider).today();
    return AppPage(
      title: 'Today\'s habits',
      compactHeader: true,
      maxWidth: 720,
      backFallback: AppRoutes.quickAction,
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed:
              isLoading || _savingHabitIds.isNotEmpty ? null : loadHabits,
          icon: const Icon(AppIcons.refresh),
        ),
        IconButton(
          tooltip: 'Manage habits',
          onPressed: () => context.push(AppRoutes.habitManagement),
          icon: const Icon(AppIcons.tune),
        ),
      ],
      children: [
        if (isLoading || hasLoadError)
          buildLoadStatus(saving: _savingHabitIds.isNotEmpty)
        else if (habits.isEmpty)
          const AppCard(
            child: Row(
              children: [
                Icon(AppIcons.checkCircleOutline),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text('No active habit is scheduled for today.'),
                ),
              ],
            ),
          )
        else
          ...habits.map(
            (habit) => HabitOutcomeTile(
              habit: habit,
              today: today,
              isSaving: _savingHabitIds.contains(habit.id),
              onComplete: () => _setOutcome(
                habit,
                HabitOutcome.completed,
              ),
              onSkip: () => _setOutcome(habit, HabitOutcome.skipped),
              onUndo: () => _setOutcome(habit, null),
            ),
          ),
      ],
    );
  }

  Future<void> _setOutcome(HabitV1 habit, HabitOutcome? outcome) async {
    final targetDate = ref.read(profileLocalDateSourceProvider).today();
    final config = ref.read(appConfigProvider);
    final source = ref.read(habitCompletionPageDataSourceProvider);
    if (config.useMockData || source == null) {
      showMessage('Synced habits are unavailable. Nothing was changed.');
      return;
    }
    if (_savingHabitIds.contains(habit.id)) {
      return;
    }

    final projectionRefresh = ref.read(projectionRefreshCoordinatorProvider);
    setState(() => _savingHabitIds.add(habit.id));
    try {
      if (outcome == null) {
        await source.undoTodayOutcome(habitId: habit.id, targetDate: targetDate);
      } else {
        await source.setTodayOutcome(
          habitId: habit.id,
          outcome: outcome,
          targetDate: targetDate,
        );
      }
      await projectionRefresh.habitOutcomeChanged(
        targetDate: habitDateKey(targetDate),
      );
      if (!mounted) return;
      await loadHabits();
      if (mounted) {
        showMessage(switch (outcome) {
          HabitOutcome.completed => 'Habit completed.',
          HabitOutcome.skipped => 'Habit intentionally skipped.',
          null => 'Habit outcome undone.',
        });
      }
    } catch (_) {
      if (mounted) {
        showMessage(outcome == null
            ? 'Could not undo the habit outcome.'
            : 'Could not save the habit outcome.');
      }
    } finally {
      if (mounted) {
        setState(() => _savingHabitIds.remove(habit.id));
      }
    }
  }
}

class HabitOutcomeTile extends StatelessWidget {
  const HabitOutcomeTile({
    super.key,
    required this.habit,
    required this.today,
    required this.isSaving,
    required this.onComplete,
    required this.onSkip,
    required this.onUndo,
  });

  final HabitV1 habit;
  final DateTime today;
  final bool isSaving;
  final VoidCallback onComplete;
  final VoidCallback onSkip;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final outcome = habit.outcomeOn(today);
    final progress = habit.progressAt(today);
    final completed = outcome == HabitOutcome.completed;
    final skipped = outcome == HabitOutcome.skipped;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isSaving)
                  const SizedBox.square(
                    dimension: 48,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else
                  _habitAction(
                    label: completed
                        ? 'Completed today'
                        : skipped
                            ? 'Skipped today'
                            : 'Complete habit ${habit.title}',
                    onPressed: outcome == null ? onComplete : null,
                    icon: Icon(
                      completed ? AppIcons.checkCircle
                          : skipped ? AppIcons.fastForwardOutlined
                          : AppIcons.radioButtonUnchecked,
                      color: outcome == null
                          ? null
                          : completed
                          ? context.visualTokens.success
                          : context.visualTokens.textSecondary,
                    ),
                  ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (habit.description != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          habit.description!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        [
                          habit.cadence.label,
                          if (habit.isSetupManaged) 'Managed in Setup',
                          if (completed) 'Completed today',
                          if (skipped) 'Skipped today',
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.visualTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _habitAction(
                  label: outcome == null
                      ? 'Skip habit ${habit.title}'
                      : 'Undo habit ${habit.title}',
                  onPressed: isSaving ? null : outcome == null ? onSkip : onUndo,
                  icon: Icon(outcome == null ? AppIcons.fastForwardOutlined : AppIcons.undo),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: progress.ratio,
                minHeight: 4,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  Semantics(
                    label: '${progress.label} completed opportunities',
                    excludeSemantics: true,
                    child: Text(
                      '${progress.label} completed',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  if (progress.skipped > 0)
                    Text(
                      '${progress.skipped} skipped',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  if (progress.missed > 0)
                    Text(
                      '${progress.missed} missed',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  Text(
                    'Streak ${progress.streak}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ),
      ),
    );
  }
}

Widget _habitAction({
  required String label,
  required VoidCallback? onPressed,
  required Widget icon,
}) => Semantics(
  label: label,
  button: true,
  onTap: onPressed,
  child: ExcludeSemantics(
    child: IconButton(tooltip: label, onPressed: onPressed, icon: icon),
  ),
);
