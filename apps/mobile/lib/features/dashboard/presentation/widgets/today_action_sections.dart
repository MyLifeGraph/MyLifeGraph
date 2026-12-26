import 'package:flutter/material.dart';
import '../../../../core/feedback/app_haptics.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/theme/app_liquid_glass.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../quick_action/domain/habit_v1.dart';
import '../../application/today_command_controller.dart';
import '../../domain/entities/dashboard_snapshot.dart';
import 'dashboard_section_widgets.dart';

class TodayTaskVisibility {
  const TodayTaskVisibility({
    required this.showAll,
    required this.showCompleted,
    required this.showCancelled,
  });

  final bool showAll;
  final bool showCompleted;
  final bool showCancelled;
}

class TodayTaskActions {
  const TodayTaskActions({
    required this.onOpenPlanner,
    required this.onComplete,
    required this.onRestore,
    required this.onStartFocus,
    required this.onToggleAll,
    required this.onToggleCompleted,
    required this.onToggleCancelled,
  });

  final VoidCallback onOpenPlanner;
  final ValueChanged<PlanItem> onComplete;
  final ValueChanged<PlanItem> onRestore;
  final ValueChanged<PlanItem> onStartFocus;
  final VoidCallback onToggleAll;
  final VoidCallback onToggleCompleted;
  final VoidCallback onToggleCancelled;
}

class TodayHabitActions {
  const TodayHabitActions({required this.onSetOutcome, required this.onUndo});

  final void Function(TodayHabit habit, HabitOutcome outcome) onSetOutcome;
  final ValueChanged<TodayHabit> onUndo;
}

/// Owns the complete Today Task projection, including the optional history
/// expansion. The immutable state and action objects keep its parent boundary
/// small without hiding command execution in the widget.
class TodayTaskSections extends StatefulWidget {
  const TodayTaskSections({
    super.key,
    required this.snapshot,
    required this.commands,
    required this.canExecute,
    required this.visibility,
    required this.actions,
  });

  final DashboardSnapshot snapshot;
  final TodayCommandState commands;
  final bool canExecute;
  final TodayTaskVisibility visibility;
  final TodayTaskActions actions;

  @override
  State<TodayTaskSections> createState() => _TodayTaskSectionsState();
}

class _TodayTaskSectionsState extends State<TodayTaskSections> {
  bool _dated = true;
  bool _undated = true;
  DashboardSnapshot get snapshot => widget.snapshot;
  TodayCommandState get commands => widget.commands;
  bool get canExecute => widget.canExecute;
  TodayTaskVisibility get visibility => widget.visibility;
  TodayTaskActions get actions => widget.actions;

  @override
  Widget build(BuildContext context) {
    // The current overview has its own server-selected task list. Legacy
    // snapshots still need the unfiltered open tasks even with history closed.
    final history = visibility.showAll || !snapshot.isTodayOverview
        ? _TaskGroups(snapshot.allTasks, commands)
        : null;
    final selectedTasks = snapshot.isTodayOverview
        ? snapshot.todayTasks
        : history!.active;

    final glass = AppLiquidGlass.violetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TodayTasksSection(
          tasks: selectedTasks,
          allTasks: glass
              ? TextButton.icon(
                  key: const ValueKey('dashboard-expansion-control-All tasks'),
                  onPressed: actions.onToggleAll,
                  label: const Text('All tasks'),
                  iconAlignment: IconAlignment.end,
                  icon: Icon(
                    visibility.showAll
                        ? AppIcons.expandLess
                        : AppIcons.expandMore,
                    size: 16,
                  ),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                )
              : null,
          sourceState: snapshot.sourceStates?.tasks,
          canExecute: canExecute,
          updatingTaskIds: commands.updatingTaskIds,
          completedTaskIds: commands.completedTaskIds,
          restoredTaskIds: commands.restoredTaskIds,
          onAdd: actions.onOpenPlanner,
          onComplete: actions.onComplete,
          onRestore: actions.onRestore,
          onStartFocus: actions.onStartFocus,
        ),
        if (glass) ...[
          if (visibility.showAll)
            Padding(
              key: const ValueKey('today-all-tasks'),
              padding: MediaQuery.sizeOf(context).width < 600
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Column(
                children: [
                  if (canExecute)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: actions.onOpenPlanner,
                        icon: const Icon(
                          AppIcons.calendarMonthOutlined,
                          size: 18,
                        ),
                        label: const Text('Open Planner'),
                      ),
                    ),
                  _buildHistory(history!),
                ],
              ),
            ),
        ] else ...[
          const SizedBox(height: AppSpacing.md),
          DashboardInlineExpansionCard(
            key: const ValueKey('today-all-tasks'),
            title: 'All tasks',
            trailing: canExecute
                ? IconButton(
                    onPressed: actions.onOpenPlanner,
                    tooltip: 'Open Planner',
                    icon: const Icon(AppIcons.calendarMonthOutlined, size: 18),
                  )
                : null,
            expanded: visibility.showAll,
            onToggle: actions.onToggleAll,
            child: visibility.showAll
                ? _buildHistory(history!)
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }

  Widget _buildHistory(_TaskGroups history) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            FilterChip(
              label: const Text('Dated'),
              avatar: const Icon(AppIcons.calendarMonthOutlined, size: 18),
              selected: _dated,
              onSelected: (value) => setState(() => _dated = value),
            ),
            FilterChip(
              label: const Text('Undated'),
              avatar: const Icon(AppIcons.taskOutlined, size: 18),
              selected: _undated,
              onSelected: (value) => setState(() => _undated = value),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _TasksSection(
          activeTasks: _filtered(history.active),
          completedTasks: _filtered(history.completed),
          cancelledTasks: _filtered(history.cancelled),
          canExecute: canExecute,
          updatingTaskIds: commands.updatingTaskIds,
          showCompletedTasks: visibility.showCompleted,
          showCancelledTasks: visibility.showCancelled,
          onComplete: actions.onComplete,
          onRestore: actions.onRestore,
          onStartFocus: actions.onStartFocus,
          onToggleCompleted: actions.onToggleCompleted,
          onToggleCancelled: actions.onToggleCancelled,
        ),
      ],
    );
  }

  List<PlanItem> _filtered(List<PlanItem> tasks) {
    if (_dated && _undated) return tasks;
    if (!_dated && !_undated) return const [];
    return tasks
        .where((task) => task.deadline != null ? _dated : _undated)
        .toList();
  }
}

class _TaskGroups {
  _TaskGroups(List<PlanItem> tasks, TodayCommandState commands) {
    for (final item in tasks) {
      final deleted = commands.deletedTaskIds.contains(item.id);
      final restored = commands.restoredTaskIds.contains(item.id);
      final done =
          commands.completedTaskIds.contains(item.id) ||
          (item.isCompleted && !restored);
      final cancelledNow = deleted || (item.status == 'cancelled' && !restored);
      if (!done && !cancelledNow) active.add(item);
      if (done && !deleted) completed.add(item);
      if (cancelledNow) cancelled.add(item);
    }
  }

  final active = <PlanItem>[];
  final completed = <PlanItem>[];
  final cancelled = <PlanItem>[];
}

class TodayHabitSection extends StatelessWidget {
  const TodayHabitSection({
    super.key,
    required this.snapshot,
    required this.commands,
    required this.canExecute,
    required this.actions,
  });

  final DashboardSnapshot snapshot;
  final TodayCommandState commands;
  final bool canExecute;
  final TodayHabitActions actions;

  @override
  Widget build(BuildContext context) {
    final habits = snapshot.todayHabits;
    final sourceState = snapshot.sourceStates?.habits;
    final glass = AppLiquidGlass.violetOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: glass ? AppSpacing.md : 0),
          child: DashboardSectionTitle(
            title: 'Habits for today',
            caption: glass ? null : 'Repeating habits due today',
            subtitle: 'Repeating activities for today.',
            icon: glass ? null : AppIcons.repeat,
            tapForInfo: glass,
          ),
        ),
        if (!glass) const SizedBox(height: AppSpacing.md),
        if (sourceState?.status == TodaySourceStatus.unavailable)
          DashboardSectionErrorCard(
            title: 'Habits unavailable',
            message: sourceState?.message ?? 'Habits could not be loaded.',
          )
        else if (habits.isEmpty)
          const DashboardEmptySectionCard(
            icon: AppIcons.checkCircleOutline,
            message: 'No repeating habits due today.',
          )
        else
          _ActivityList(
            children: [
              for (final habit in habits)
                _HabitCard(
                  habit: habit,
                  updating: commands.updatingHabitIds.contains(habit.id),
                  outcomeOverride:
                      commands.habitOutcomeOverrides.containsKey(habit.id)
                      ? commands.habitOutcomeOverrides[habit.id]
                      : habit.outcome,
                  canExecute: canExecute,
                  onSetOutcome: actions.onSetOutcome,
                  onUndo: actions.onUndo,
                ),
            ],
          ),
      ],
    );
  }
}

class _TodayTasksSection extends StatelessWidget {
  const _TodayTasksSection({
    required this.tasks,
    this.allTasks,
    required this.sourceState,
    required this.canExecute,
    required this.updatingTaskIds,
    required this.completedTaskIds,
    required this.restoredTaskIds,
    required this.onAdd,
    required this.onComplete,
    required this.onRestore,
    required this.onStartFocus,
  });

  final Widget? allTasks;
  final List<PlanItem> tasks;
  final TodaySourceState? sourceState;
  final bool canExecute;
  final Set<String> updatingTaskIds;
  final Set<String> completedTaskIds;
  final Set<String> restoredTaskIds;
  final VoidCallback onAdd;
  final ValueChanged<PlanItem> onComplete;
  final ValueChanged<PlanItem> onRestore;
  final ValueChanged<PlanItem> onStartFocus;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: allTasks == null ? 0 : AppSpacing.md,
          ),
          child: DashboardSectionTitle(
            title: 'Today & overdue',
            subtitle: 'Due, overdue, in progress or completed today.',
            icon: allTasks == null ? AppIcons.taskAltOutlined : null,
            compactTrailing: true,
            tapForInfo: allTasks != null,
            trailing:
                allTasks ??
                (canExecute
                    ? IconButton(
                        onPressed: onAdd,
                        tooltip: 'Open Planner',
                        icon: const Icon(
                          AppIcons.calendarMonthOutlined,
                          size: 18,
                        ),
                      )
                    : null),
          ),
        ),
        if (allTasks == null) const SizedBox(height: AppSpacing.md),
        if (sourceState?.status == TodaySourceStatus.unavailable)
          DashboardSectionErrorCard(
            title: 'Tasks unavailable',
            message: sourceState?.message ?? 'Tasks could not be loaded.',
          )
        else if (tasks.isEmpty)
          const DashboardEmptySectionCard(
            icon: AppIcons.taskAltOutlined,
            message: 'No planner tasks due today.',
          )
        else
          _ActivityList(
            children: [
              for (final task in tasks)
                _TaskCard(
                  task: task,
                  isUpdating: updatingTaskIds.contains(task.id),
                  isCompleted:
                      completedTaskIds.contains(task.id) ||
                      (task.status == 'done' &&
                          !restoredTaskIds.contains(task.id)),
                  compact: true,
                  onComplete: canExecute && task.status != 'done'
                      ? () => onComplete(task)
                      : null,
                  onRestore: canExecute && task.status == 'done'
                      ? () => onRestore(task)
                      : null,
                  onStartFocus: canExecute && task.status != 'done'
                      ? () => onStartFocus(task)
                      : null,
                ),
            ],
          ),
      ],
    );
  }
}

class _TasksSection extends StatelessWidget {
  const _TasksSection({
    required this.activeTasks,
    required this.completedTasks,
    required this.cancelledTasks,
    required this.canExecute,
    required this.updatingTaskIds,
    required this.showCompletedTasks,
    required this.showCancelledTasks,
    required this.onComplete,
    required this.onRestore,
    required this.onStartFocus,
    required this.onToggleCompleted,
    required this.onToggleCancelled,
  });

  final List<PlanItem> activeTasks;
  final List<PlanItem> completedTasks;
  final List<PlanItem> cancelledTasks;
  final bool canExecute;
  final Set<String> updatingTaskIds;
  final bool showCompletedTasks;
  final bool showCancelledTasks;
  final ValueChanged<PlanItem> onComplete;
  final ValueChanged<PlanItem> onRestore;
  final ValueChanged<PlanItem> onStartFocus;
  final VoidCallback onToggleCompleted;
  final VoidCallback onToggleCancelled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (activeTasks.isEmpty)
          const DashboardEmptySectionCard(
            icon: AppIcons.taskAltOutlined,
            message: 'No open tasks.',
          )
        else
          ...activeTasks.map(
            (task) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _TaskCard(
                task: task,
                compact: true,
                isUpdating: updatingTaskIds.contains(task.id),
                onComplete: canExecute ? () => onComplete(task) : null,
                onStartFocus: canExecute ? () => onStartFocus(task) : null,
              ),
            ),
          ),
        if (completedTasks.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: onToggleCompleted,
            icon: Icon(
              showCompletedTasks ? AppIcons.expandLess : AppIcons.expandMore,
            ),
            label: Text('Completed (${completedTasks.length})'),
          ),
          if (showCompletedTasks)
            ...completedTasks.map(
              (task) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _TaskCard(
                  task: task,
                  compact: true,
                  isUpdating: updatingTaskIds.contains(task.id),
                  isCompleted: true,
                  onRestore: canExecute ? () => onRestore(task) : null,
                ),
              ),
            ),
        ],
        if (cancelledTasks.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: onToggleCancelled,
            icon: Icon(
              showCancelledTasks ? AppIcons.expandLess : AppIcons.expandMore,
            ),
            label: Text('Cancelled (${cancelledTasks.length})'),
          ),
          if (showCancelledTasks)
            ...cancelledTasks.map(
              (task) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _TaskCard(
                  task: task,
                  compact: true,
                  isUpdating: updatingTaskIds.contains(task.id),
                  isCancelled: true,
                  onRestore: canExecute ? () => onRestore(task) : null,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _ActivityList extends StatelessWidget {
  const _ActivityList({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final rows = Column(
      children: [
        for (final child in children) ...[
          if (child != children.first)
            const Divider(height: 1, indent: 56, endIndent: AppSpacing.md),
          child,
        ],
      ],
    );
    return AppLiquidGlass.violetOf(context)
        ? rows
        : AppCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: rows,
          );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.updating,
    required this.outcomeOverride,
    required this.canExecute,
    required this.onSetOutcome,
    required this.onUndo,
  });

  final TodayHabit habit;
  final bool updating;
  final String? outcomeOverride;
  final bool canExecute;
  final void Function(TodayHabit habit, HabitOutcome outcome) onSetOutcome;
  final ValueChanged<TodayHabit> onUndo;

  @override
  Widget build(BuildContext context) {
    final completed = outcomeOverride == 'completed';
    final tokens = context.visualTokens;
    final open = outcomeOverride == null;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          if (open)
            IconButton(
              tooltip: 'Complete',
              onPressed: !canExecute || updating
                  ? null
                  : AppHaptics.action(
                      context,
                      () => onSetOutcome(habit, HabitOutcome.completed),
                    ),
              icon: Icon(
                AppIcons.radioButtonUnchecked,
                color: tokens.textSecondary,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(
                completed ? AppIcons.checkCircle : AppIcons.skipNextOutlined,
                color: completed
                    ? tokens.success
                    : Theme.of(context).colorScheme.tertiary,
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    decoration: completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (!AppLiquidGlass.violetOf(context) ||
                    habit.cadence == 'weekly_target' ||
                    habit.setupManaged)
                  Text(
                    [
                      habit.cadenceLabel,
                      if (habit.cadence == 'weekly_target')
                        '${habit.weeklyCompleted}/${habit.weeklyTarget} this week',
                      if (habit.setupManaged) 'Managed in Setup',
                    ].join(' · '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          if (updating)
            const _SavingIndicator()
          else if (canExecute)
            IconButton(
              tooltip: open ? 'Skip' : 'Undo outcome',
              onPressed: open
                  ? AppHaptics.action(
                      context,
                      () => onSetOutcome(habit, HabitOutcome.skipped),
                    )
                  : AppHaptics.action(context, () => onUndo(habit)),
              icon: Icon(open ? AppIcons.skipNextOutlined : AppIcons.undo),
            ),
        ],
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.isUpdating,
    this.isCompleted = false,
    this.isCancelled = false,
    this.compact = false,
    this.onComplete,
    this.onRestore,
    this.onStartFocus,
  });

  final PlanItem task;
  final bool isUpdating;
  final bool isCompleted;
  final bool isCancelled;
  final bool compact;
  final VoidCallback? onComplete;
  final VoidCallback? onRestore;
  final VoidCallback? onStartFocus;

  @override
  Widget build(BuildContext context) {
    final due = task.deadline == null
        ? null
        : 'Due ${DateFormat.yMMMd().format(task.deadline!)}';
    final estimate = task.estimatedMinutes == null
        ? null
        : '${task.estimatedMinutes} min';
    final stateIcon = Icon(
      isCompleted
          ? AppIcons.checkCircle
          : isCancelled
          ? AppIcons.cancelOutlined
          : AppIcons.radioButtonUnchecked,
      color: compact && isCompleted
          ? context.visualTokens.success
          : isCompleted || isCancelled
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          if (compact &&
              !isUpdating &&
              !isCompleted &&
              !isCancelled &&
              !task.isDeadlinePlanManaged &&
              onComplete != null)
            IconButton(
              tooltip: 'Complete task ${task.title}',
              onPressed: AppHaptics.action(context, onComplete),
              icon: stateIcon,
            )
          else if (compact)
            Padding(padding: const EdgeInsets.all(12), child: stateIcon)
          else ...[
            stateIcon,
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    decoration: isCompleted || isCancelled
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                if (task.isDeadlinePlanManaged) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Managed by a preparation plan',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(
                  [
                    task.priority,
                    if (estimate != null) estimate,
                    if (due != null) due,
                  ].join(' · '),
                  style: compact
                      ? Theme.of(context).textTheme.bodySmall
                      : Theme.of(context).textTheme.bodyMedium,
                ),
                if (task.description != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    task.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          if (isUpdating)
            const _SavingIndicator()
          else if (!isUpdating) ...[
            if (task.isDeadlinePlanManaged)
              Flex(
                direction: MediaQuery.sizeOf(context).width < 600
                    ? Axis.vertical
                    : Axis.horizontal,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onStartFocus != null)
                    IconButton(
                      tooltip: 'Focus on ${task.title}',
                      onPressed: onStartFocus,
                      icon: const Icon(AppIcons.timerOutlined),
                    ),
                  if (onRestore != null || onComplete != null)
                    IconButton(
                      tooltip: 'Open preparation plan',
                      onPressed: onRestore ?? onComplete,
                      icon: const Icon(AppIcons.arrowForward),
                    ),
                ],
              )
            else ...[
              if (onComplete != null && !compact)
                IconButton(
                  tooltip: 'Complete task ${task.title}',
                  onPressed: AppHaptics.action(context, onComplete),
                  icon: const Icon(AppIcons.check),
                ),
              if (onStartFocus != null)
                IconButton(
                  tooltip: 'Focus on ${task.title}',
                  onPressed: onStartFocus,
                  icon: const Icon(AppIcons.timerOutlined),
                ),
              if (onRestore != null)
                IconButton(
                  tooltip: 'Restore task ${task.title}',
                  onPressed: AppHaptics.action(context, onRestore),
                  icon: const Icon(AppIcons.undo),
                ),
            ],
          ],
        ],
      ),
    );
    return compact
        ? row
        : AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: row,
          );
  }
}

class _SavingIndicator extends StatelessWidget {
  const _SavingIndicator();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(12),
    child: SizedBox.square(
      dimension: 16,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        semanticsLabel: 'Saving',
      ),
    ),
  );
}
