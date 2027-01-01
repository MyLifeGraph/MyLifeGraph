import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_visual_tokens.dart';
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
    this.onDelete,
    required this.onStartFocus,
    required this.onToggleAll,
    required this.onToggleCompleted,
    required this.onToggleCancelled,
  });

  final VoidCallback onOpenPlanner;
  final ValueChanged<PlanItem> onComplete;
  final ValueChanged<PlanItem> onRestore;
  final ValueChanged<PlanItem>? onDelete;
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
        ? commands.removedTaskId == null
              ? snapshot.todayTasks
              : snapshot.todayTasks
                    .where((t) => t.id != commands.removedTaskId)
                    .toList()
        : history!.active;

    final emptyDay = _bothListsEmpty(snapshot);
    final overdue = selectedTasks.any(
      (task) =>
          task.todayReason == 'overdue' &&
          !commands.completedTaskIds.contains(task.id),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TodaySectionHeading(
          title: emptyDay
              ? 'Tasks & habits'
              : overdue
              ? 'Tasks & overdue'
              : 'Tasks',
          explanation: emptyDay
              ? 'Due, overdue, in progress or completed today. Repeating activities for today.'
              : 'Due, overdue, in progress or completed today.',
          trailing: Semantics(
            expanded: visibility.showAll,
            child: TodayActionLink(
              key: const ValueKey('dashboard-expansion-control-All tasks'),
              label: 'All tasks',
              onPressed: actions.onToggleAll,
            ),
          ),
        ),
        if (snapshot.sourceStates?.tasks.status ==
            TodaySourceStatus.unavailable)
          DashboardSectionErrorCard(
            title: 'Tasks unavailable',
            message:
                snapshot.sourceStates?.tasks.message ??
                'Tasks could not be loaded.',
          )
        else if (selectedTasks.isEmpty)
          _EmptyList(
            emptyDay ? 'No tasks or habits due today.' : 'No tasks due today.',
          )
        else
          _taskList(selectedTasks),
        if (visibility.showAll) _buildHistory(history!),
      ],
    );
  }

  Widget _buildHistory(_TaskGroups history) {
    final active = _filtered(history.active);
    final completed = _filtered(history.completed);
    final cancelled = _filtered(history.cancelled);
    return Column(
      key: const ValueKey('today-all-tasks'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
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
            if (canExecute)
              IconButton(
                onPressed: actions.onOpenPlanner,
                tooltip: 'Open Planner',
                icon: const Icon(AppIcons.calendarMonthOutlined, size: 18),
              ),
          ],
        ),
        if (active.isEmpty)
          const _EmptyList('No open tasks.')
        else
          _taskList(active),
        if (completed.isNotEmpty)
          _historyGroup(
            'Completed',
            completed,
            visibility.showCompleted,
            actions.onToggleCompleted,
          ),
        if (cancelled.isNotEmpty)
          _historyGroup(
            'Cancelled',
            cancelled,
            visibility.showCancelled,
            actions.onToggleCancelled,
          ),
      ],
    );
  }

  Widget _historyGroup(
    String label,
    List<PlanItem> tasks,
    bool expanded,
    VoidCallback onToggle,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        expanded: expanded,
        child: TextButton.icon(
          onPressed: onToggle,
          icon: Icon(expanded ? AppIcons.expandLess : AppIcons.expandMore),
          label: Text('$label (${tasks.length})'),
        ),
      ),
      if (expanded) _taskList(tasks),
    ],
  );

  Widget _taskList(List<PlanItem> tasks) => _ActivityList(
    children: [
      for (final task in tasks)
        _TaskRow(
          task: task,
          isUpdating: commands.updatingTaskIds.contains(task.id),
          isCompleted: _completed(task, commands),
          isCancelled: _cancelled(task, commands),
          actions: canExecute ? actions : null,
        ),
    ],
  );

  List<PlanItem> _filtered(List<PlanItem> tasks) {
    if (_dated && _undated) return tasks;
    if (!_dated && !_undated) return const [];
    return tasks
        .where((task) => task.deadline != null ? _dated : _undated)
        .toList();
  }
}

bool _completed(PlanItem task, TodayCommandState commands) =>
    commands.completedTaskIds.contains(task.id) ||
    (task.isCompleted && !commands.restoredTaskIds.contains(task.id));

bool _cancelled(PlanItem task, TodayCommandState commands) =>
    commands.deletedTaskIds.contains(task.id) ||
    (task.status == 'cancelled' && !commands.restoredTaskIds.contains(task.id));

class _TaskGroups {
  _TaskGroups(List<PlanItem> tasks, TodayCommandState commands) {
    for (final item in tasks) {
      if (item.id == commands.removedTaskId) continue;
      final done = _completed(item, commands);
      final cancelledNow = _cancelled(item, commands);
      if (!done && !cancelledNow) active.add(item);
      if (done && !commands.deletedTaskIds.contains(item.id)) {
        completed.add(item);
      }
      if (cancelledNow) cancelled.add(item);
    }
  }

  final active = <PlanItem>[];
  final completed = <PlanItem>[];
  final cancelled = <PlanItem>[];
}

// Never combine an unavailable source with an otherwise empty list.
bool _bothListsEmpty(DashboardSnapshot snapshot) =>
    snapshot.sourceStates?.tasks.status != TodaySourceStatus.unavailable &&
    snapshot.sourceStates?.habits.status != TodaySourceStatus.unavailable &&
    (snapshot.isTodayOverview ? snapshot.todayTasks : snapshot.allTasks)
        .isEmpty &&
    snapshot.todayHabits.isEmpty;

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
    if (_bothListsEmpty(snapshot)) return const SizedBox.shrink();
    final habits = snapshot.todayHabits;
    final source = snapshot.sourceStates?.habits;
    final unavailable = source?.status == TodaySourceStatus.unavailable;

    // A null override explicitly undoes a saved outcome.
    String? outcome(TodayHabit habit) =>
        commands.habitOutcomeOverrides.containsKey(habit.id)
        ? commands.habitOutcomeOverrides[habit.id]
        : habit.outcome;
    final completed = habits
        .where((habit) => outcome(habit) == 'completed')
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TodaySectionHeading(
          title: 'Habits',
          explanation: 'Repeating activities for today.',
          trailing: unavailable || habits.isEmpty
              ? null
              : Text(
                  '$completed/${habits.length} done',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
        ),
        if (unavailable)
          DashboardSectionErrorCard(
            title: 'Habits unavailable',
            message: source?.message ?? 'Habits could not be loaded.',
          )
        else if (habits.isEmpty)
          const _EmptyList('No habits due today.')
        else
          _ActivityList(
            children: [
              for (final habit in habits)
                _HabitRow(
                  habit: habit,
                  updating: commands.updatingHabitIds.contains(habit.id),
                  outcome: outcome(habit),
                  actions: canExecute ? actions : null,
                ),
            ],
          ),
      ],
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.sm),
    child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
  );
}

class _ActivityList extends StatelessWidget {
  const _ActivityList({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, child) in children.indexed) ...[
        if (index != 0)
          Divider(
            height: 1,
            thickness: 1,
            color: context.visualTokens.textSecondary.withValues(alpha: 0.12),
          ),
        child,
      ],
    ],
  );
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.isUpdating,
    required this.isCompleted,
    required this.isCancelled,
    required this.actions,
  });

  final PlanItem task;
  final bool isUpdating;
  final bool isCompleted;
  final bool isCancelled;
  final TodayTaskActions? actions;

  @override
  Widget build(BuildContext context) {
    final managed = task.isDeadlinePlanManaged;
    final closed = isCompleted || isCancelled;
    final overdue = task.todayReason == 'overdue' && !closed;
    final priority = toBeginningOfSentenceCase(task.priority);
    final metadata = [
      priority,
      if (task.estimatedMinutes != null) '${task.estimatedMinutes} min',
      if (task.deadline != null)
        'Due ${DateFormat.yMMMd().format(task.deadline!)}',
    ].join(' · ');
    final available = isUpdating ? null : actions;
    return _ActivityRow(
      title: task.title,
      onDelete: managed || available?.onDelete == null
          ? null
          : () => available!.onDelete!(task),
      status: isCancelled
          ? _Status.cancelled
          : isCompleted
          ? _Status.completed
          : _Status.open,
      updating: isUpdating,
      summary: closed ? null : metadata,
      overdue: overdue,
      managed: managed,
      details: [
        'Task',
        if (managed) 'Managed by a preparation plan',
        metadata,
        if (!closed && task.status == 'in_progress') 'In progress',
      ].join(' · '),
      description: task.description,
      toggle: available == null || managed
          ? null
          : _Action(
              closed ? 'Restore' : 'Complete',
              closed
                  ? 'Restore task ${task.title}'
                  : 'Complete task ${task.title}',
              () => closed
                  ? available.onRestore(task)
                  : available.onComplete(task),
            ),
      links: [
        if (available != null && !closed)
          _Action(
            'Focus',
            'Focus on ${task.title}',
            () => available.onStartFocus(task),
          ),
        if (available != null && managed)
          _Action(
            'Plan',
            'Open preparation plan',
            () =>
                closed ? available.onRestore(task) : available.onComplete(task),
          ),
      ],
    );
  }
}

class _HabitRow extends StatelessWidget {
  const _HabitRow({
    required this.habit,
    required this.updating,
    required this.outcome,
    required this.actions,
  });

  final TodayHabit habit;
  final bool updating;
  final String? outcome;
  final TodayHabitActions? actions;

  @override
  Widget build(BuildContext context) {
    final completed = outcome == 'completed';
    final skipped = outcome == 'skipped';
    final weekly = habit.cadence == 'weekly_target';
    final progress = [
      if (weekly) '${habit.weeklyCompleted}/${habit.weeklyTarget} this week',
      if (habit.setupManaged) 'Managed in Setup',
    ];
    final available = updating ? null : actions;
    return _ActivityRow(
      title: habit.title,
      status: skipped
          ? _Status.skipped
          : completed
          ? _Status.completed
          : _Status.open,
      updating: updating,
      summary: skipped
          ? 'Skipped'
          : completed || progress.isEmpty
          ? null
          : progress.join(' · '),
      details: ['Habit', habit.cadenceLabel, ...progress].join(' · '),
      description: habit.description,
      toggle: available == null
          ? null
          : outcome == null
          ? _Action(
              'Complete',
              'Complete',
              () => available.onSetOutcome(habit, HabitOutcome.completed),
            )
          : _Action('Undo', 'Undo outcome', () => available.onUndo(habit)),
      links: [
        if (available != null && outcome == null)
          _Action('Skip', 'Skip', () {
            AppHaptics.selection(context);
            available.onSetOutcome(habit, HabitOutcome.skipped);
          }, subtle: true),
        if (available != null && skipped)
          _Action('Undo', 'Undo skip', () {
            AppHaptics.selection(context);
            available.onUndo(habit);
          }),
      ],
    );
  }
}

enum _Status {
  open('Open', AppIcons.radioButtonUnchecked),
  completed('Completed', AppIcons.checkCircle),
  skipped('Skipped', AppIcons.removeCircleOutline),
  cancelled('Cancelled', AppIcons.cancelOutlined);

  const _Status(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _Action {
  const _Action(this.label, this.tooltip, this.run, {this.subtle = false});

  final String label;
  final String tooltip;
  final VoidCallback run;
  final bool subtle;
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.title,
    required this.status,
    required this.updating,
    required this.summary,
    required this.details,
    required this.description,
    required this.toggle,
    required this.links,
    this.managed = false,
    this.onDelete,
    this.overdue = false,
  });

  final String title;
  final _Status status;
  final bool updating;
  final String? summary;
  final String details;
  final String? description;
  final _Action? toggle;
  final List<_Action> links;
  final bool managed;
  final VoidCallback? onDelete;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final wide = useWideTodayLayout(context);
    final text = Theme.of(context).textTheme;
    final tokens = context.visualTokens;
    final closed = status == _Status.completed || status == _Status.cancelled;
    final muted = status != _Status.open;
    final secondary = wide ? text.bodyMedium : text.bodySmall;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: wide ? 63 : 48),
      child: Row(
        children: [
          _leading(context),
          Expanded(
            child: Semantics(
              button: !updating,
              hint: updating ? null : 'Details',
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadii.sm),
                onTap: updating ? null : () => _showDetails(context),
                onLongPress: onDelete,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  alignment: AlignmentDirectional.centerStart,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: text.titleMedium?.copyWith(
                          fontSize: wide ? 17 : 15,
                          height: 1.24,
                          letterSpacing: -0.1,
                          fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
                          color: muted
                              ? tokens.textSecondary
                              : tokens.textPrimary,
                          decoration: closed
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: tokens.textSecondary,
                        ),
                      ),
                      if (managed)
                        Text(
                          'Managed by a preparation plan',
                          style: secondary?.copyWith(color: tokens.brand),
                        ),
                      if (summary != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          summary!,
                          style: secondary?.copyWith(
                            color: overdue
                                ? tokens.attention
                                : tokens.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (links.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.sm),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final link in links)
                  Tooltip(
                    message: link.tooltip,
                    excludeFromSemantics: true,
                    child: Semantics(
                      hint: title,
                      child: TodayActionLink(
                        label: link.label,
                        onPressed: link.run,
                        subtle: link.subtle,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _leading(BuildContext context) {
    final tokens = context.visualTokens;
    final action = toggle;
    final icon = Icon(
      status.icon,
      size: 24,
      color: switch (status) {
        _Status.completed => tokens.success,
        _Status.skipped => tokens.attention,
        _Status.cancelled => tokens.textSecondary,
        _Status.open => tokens.textSecondary,
      },
      semanticLabel: action == null ? status.label : null,
    );
    if (updating || action == null) {
      return SizedBox.square(
        dimension: 44,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: updating
              ? Semantics(
                  key: ValueKey('pending-$title'),
                  liveRegion: true,
                  label: '${status.label} · Saving',
                  excludeSemantics: true,
                  child: icon,
                )
              : icon,
        ),
      );
    }
    return Tooltip(
      message: action.tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        label: '${action.label} $title',
        value: status.label,
        button: true,
        child: IconButton(
          onPressed: AppHaptics.action(context, action.run),
          style:
              IconButton.styleFrom(
                minimumSize: const Size.square(44),
                padding: EdgeInsets.zero,
                alignment: AlignmentDirectional.centerStart,
                shape: const CircleBorder(),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ).copyWith(
                backgroundBuilder: (_, _, child) =>
                    child ?? const SizedBox.shrink(),
              ),
          icon: icon,
        ),
      ),
    );
  }

  Future<void> _showDetails(BuildContext context) async {
    final primary = toggle;
    Widget content(BuildContext modal) {
      final text = Theme.of(modal).textTheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: text.titleLarge),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(AppIcons.close),
                    onPressed: () => Navigator.pop(modal),
                  ),
                ],
              ),
              Text('$details · ${status.label}', style: text.bodyMedium),
              if (description != null && description!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(description!),
              ],
              if (primary != null || links.isNotEmpty || onDelete != null) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    if (onDelete != null)
                      TextButton(
                        onPressed: () => Navigator.pop(
                          modal,
                          _Action('Delete', 'Delete task', onDelete!),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: context.visualTokens.danger,
                        ),
                        child: const Text('Delete'),
                      ),
                    for (final action in links)
                      if (action.label != primary?.label)
                        TextButton(
                          onPressed: () => Navigator.pop(modal, action),
                          child: Text(action.label),
                        ),
                    if (primary != null)
                      FilledButton(
                        onPressed: () => Navigator.pop(modal, primary),
                        child: Text(primary.label),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }

    final selected = useWideTodayLayout(context)
        ? await showDialog<_Action>(
            context: context,
            builder: (modal) => Dialog(
              constraints: const BoxConstraints(maxWidth: 480),
              child: content(modal),
            ),
          )
        : await showModalBottomSheet<_Action>(
            context: context,
            useSafeArea: true,
            isScrollControlled: true,
            builder: content,
          );
    // A changed projection must never execute a stale command from a sheet.
    if (selected == null || !context.mounted || context.widget != this) return;
    if (selected == primary) AppHaptics.selection(context);
    selected.run();
  }
}
