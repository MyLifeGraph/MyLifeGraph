import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../composition/today_command_providers.dart';
import '../../../../composition/deadline_plan_providers.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/capabilities/app_surface_capabilities.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/navigation/tab_preview.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../../../core/widgets/app_page.dart';
import 'package:my_life_graph/composition/profile_local_date_providers.dart';
import '../../../quick_action/domain/habit_v1.dart';
import 'package:my_life_graph/composition/widgets/app_header_actions.dart';
import '../../../tasks/domain/executable_task.dart';
import '../../domain/entities/dashboard_snapshot.dart';
import '../../domain/entities/dashboard_full_week.dart';
import 'package:my_life_graph/composition/dashboard_providers.dart';
import '../widgets/dashboard_supporting_sections.dart';
import '../widgets/dashboard_section_widgets.dart';
import '../widgets/today_action_sections.dart';
import '../widgets/today_overview_sections.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({this.preview, super.key});

  final TabPreview<DashboardSnapshot>? preview;

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

enum _TaskGroup { all, completed, cancelled }

class _DashboardPageState extends ConsumerState<DashboardPage> {
  final _taskVisibility = ValueNotifier(
    const TodayTaskVisibility(
      showAll: false,
      showCompleted: false,
      showCancelled: false,
    ),
  );
  bool _showFullWeek = false;
  Future<void>? _refreshing;

  @override
  void dispose() {
    _taskVisibility.dispose();
    super.dispose();
  }

  void _toggleTasks(_TaskGroup group) {
    final old = _taskVisibility.value;
    _taskVisibility.value = TodayTaskVisibility(
      showAll: group == _TaskGroup.all ? !old.showAll : old.showAll,
      showCompleted: group == _TaskGroup.completed
          ? !old.showCompleted
          : old.showCompleted,
      showCancelled: group == _TaskGroup.cancelled
          ? !old.showCancelled
          : old.showCancelled,
    );
  }

  Future<void> _refreshToday() =>
      _refreshing ??= _readToday().whenComplete(() => _refreshing = null);

  Future<void> _readToday() async {
    final commands = ref.read(todayCommandControllerProvider);
    final snapshot = ref.read(dashboardSnapshotProvider);
    if (commands.updatingTaskIds.isNotEmpty ||
        commands.updatingHabitIds.isNotEmpty ||
        commands.projectionStatus ==
            TodayProjectionStatus.refreshingAfterMutation ||
        snapshot.isLoading) {
      return;
    }
    final capabilities = ref.read(appSurfaceCapabilitiesProvider);
    try {
      DashboardSnapshot? refreshed;
      if (!capabilities.isLocalDemo &&
          (commands.displayedSnapshot ?? snapshot.valueOrNull) != null) {
        await ref.read(todayCommandControllerProvider.notifier).reloadToday();
      } else {
        refreshed = await ref.refresh(dashboardSnapshotProvider.future);
      }
      if (!mounted) return;
      final date =
          (refreshed ??
                  ref.read(todayCommandControllerProvider).displayedSnapshot ??
                  ref.read(dashboardSnapshotProvider).valueOrNull)
              ?.localDate;
      await Future.wait<Object?>([
        if (date != null)
          ref.refresh(dashboardLatestCheckInProvider(date).future),
        if (date != null && _showFullWeek)
          ref.refresh(dashboardFullWeekProvider(date).future),
        if (!capabilities.isLocalDemo && capabilities.canUseDeadlinePlanner)
          ref.refresh(examPlanHealthProvider.future),
      ]);
    } catch (_) {
      // Provider/controller error and stale states remain visible; no writes.
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(dashboardSnapshotProvider);
    final commands = ref.watch(todayCommandControllerProvider);
    final capabilities = ref.watch(appSurfaceCapabilitiesProvider);
    final loaded = commands.displayedSnapshot ?? snapshot.valueOrNull;
    final preview = widget.preview;
    if (snapshot.hasError || !commands.canMutate) {
      preview?.clear();
    } else if (loaded != null && !snapshot.isLoading) {
      preview?.remember(loaded, loaded.localDate);
    }
    final visibleSnapshot =
        loaded ?? (snapshot.isLoading ? preview?.current : null);

    if (visibleSnapshot == null) {
      Widget placeholder(Widget child) => AppPage(
        title: 'Today',
        onRefresh: _refreshToday,
        compactHeader: true,
        actions: const [AppHeaderActions()],
        children: [child],
      );
      return snapshot.when(
        loading: () => placeholder(const TabProgress()),
        error: (_, _) => placeholder(
          _DashboardLoadError(
            onRetry: () => ref.invalidate(dashboardSnapshotProvider),
          ),
        ),
        data: (_) => const SizedBox.shrink(),
      );
    }
    final projectionCurrent =
        commands.canMutate && loaded != null && !snapshot.isRefreshing;
    final data = visibleSnapshot;
    final localDate = data.localDate;
    final fullWeek = _showFullWeek && localDate != null
        ? ref.watch(dashboardFullWeekProvider(localDate))
        : null;
    final home = _DashboardHome(
      snapshot: data,
      commands: commands,
      projectionCurrent: projectionCurrent,
      projectionStale:
          commands.projectionStatus == TodayProjectionStatus.staleAfterMutation,
      onReloadToday: _refreshToday,
      overviewActions: TodayOverviewActions(
        onAddEvening: () => context.push(
          AppRoutes.quickMoodCheckIn,
          extra: AppRoutes.todayEvening,
        ),
        onAddMorning: () => context.push(AppRoutes.morningCalibration),
        onOpenPreparationPlan: (planId) => context.push(
          Uri(
            path: AppRoutes.preparationPlans,
            queryParameters: {'plan_id': planId},
          ).toString(),
        ),
        onStartPreparationFocus: (blockId) => context.push(
          Uri(
            path: AppRoutes.deepWork,
            queryParameters: {
              'source_kind': 'deadline_plan_block',
              'source_block_id': blockId,
            },
          ).toString(),
        ),
      ),
      taskVisibility: _taskVisibility,
      taskActions: TodayTaskActions(
        onOpenPlanner: () => context.push(AppRoutes.planner),
        onComplete: _completeTask,
        onRestore: _restoreTask,
        onDelete: _deleteTask,
        onStartFocus: (task) => context.push(
          '${AppRoutes.deepWork}?target_kind=task&target_id=${task.id}',
        ),
        onToggleAll: () => _toggleTasks(_TaskGroup.all),
        onToggleCompleted: () => _toggleTasks(_TaskGroup.completed),
        onToggleCancelled: () => _toggleTasks(_TaskGroup.cancelled),
      ),
      habitActions: TodayHabitActions(
        onSetOutcome: (habit, outcome) =>
            _setHabitOutcome(habit, outcome, data.localDate),
        onUndo: (habit) => _undoHabitOutcome(habit, data.localDate),
      ),
      showExamHealth:
          data.origin == DashboardOrigin.account &&
          capabilities.canUseDeadlinePlanner,
      onRetryExamPlanHealth: () => ref.invalidate(examPlanHealthProvider),
      onOpenExamPlan: (planId) =>
          context.push('${AppRoutes.preparationPlans}?plan_id=$planId'),
      supportingSections: DashboardSupportingSections(
        fullWeekExpanded: _showFullWeek,
        state: DashboardSupportingState(
          canUseWeeklyReview: capabilities.canUseWeeklyReview,
          fullWeek: fullWeek,
        ),
        actions: DashboardSupportingActions(
          onToggleFullWeek: () {
            setState(() => _showFullWeek = !_showFullWeek);
          },
          onOpenWeeklyReview: () => context.push(AppRoutes.weeklyReview),
          onRetryFullWeek: () {
            if (localDate != null) {
              ref.invalidate(dashboardFullWeekProvider(localDate));
            }
          },
          onFullWeekAction: _openFullWeekAction,
        ),
      ),
    );
    return TabReadGuard(previewing: loaded == null, child: home);
  }

  void _openFullWeekAction(DashboardFullWeekAction action) {
    switch (action.kind) {
      case DashboardFullWeekActionKind.startPreparationFocus:
      case DashboardFullWeekActionKind.startTaskFocus:
        context.push(
          Uri(
            path: AppRoutes.deepWork,
            queryParameters: {
              'source_kind': action.sourceKind!,
              'source_block_id': action.targetId,
            },
          ).toString(),
        );
      case DashboardFullWeekActionKind.resumeFocus:
      case DashboardFullWeekActionKind.reflectFocus:
        context.push(
          Uri(
            path: AppRoutes.deepWork,
            queryParameters: {'session_id': action.targetId},
          ).toString(),
        );
      case DashboardFullWeekActionKind.openPreparationPlan:
        context.push(
          Uri(
            path: AppRoutes.preparationPlans,
            queryParameters: {'plan_id': action.targetId},
          ).toString(),
        );
      case DashboardFullWeekActionKind.openHabit:
        final actionDate = action.localDate;
        DateTime currentDate;
        try {
          final profileDateSource = ref.read(profileLocalDateSourceProvider);
          if (profileDateSource.timezoneName == null) {
            throw const FormatException('Profile timezone is unavailable.');
          }
          currentDate = profileDateSource.today();
        } catch (_) {
          _showTaskMessage(
            'The profile date is unavailable. Reload Full week before opening this habit.',
          );
          return;
        }
        if (actionDate == null || !_sameCalendarDate(actionDate, currentDate)) {
          _showTaskMessage(
            'The day changed. Reload Full week before opening this habit.',
          );
          return;
        }
        context.push(AppRoutes.habitCompletion);
    }
  }

  Future<void> _setHabitOutcome(
    TodayHabit habit,
    HabitOutcome outcome,
    DateTime? targetDate,
  ) async {
    if (targetDate == null) {
      _showTaskMessage('Today is unavailable. Reload before changing habits.');
      return;
    }
    final result = await ref
        .read(todayCommandControllerProvider.notifier)
        .setHabitOutcome(
          habitId: habit.id,
          outcome: outcome,
          targetDate: targetDate,
        );
    if (!mounted || !result.accepted) return;
    _showTaskMessage(
      result.committed
          ? result.projectionCurrent
                ? outcome == HabitOutcome.completed
                      ? 'Habit completed.'
                      : 'Habit intentionally skipped.'
                : 'Saved; Today could not reload.'
          : result.error is TodayHabitCommandFailure
          ? (result.error! as TodayHabitCommandFailure).message
          : 'Habit update could not be saved.',
    );
  }

  Future<void> _undoHabitOutcome(TodayHabit habit, DateTime? targetDate) async {
    if (targetDate == null) {
      _showTaskMessage('Today is unavailable. Reload before changing habits.');
      return;
    }
    final result = await ref
        .read(todayCommandControllerProvider.notifier)
        .undoHabitOutcome(habitId: habit.id, targetDate: targetDate);
    if (!mounted || !result.accepted) return;
    _showTaskMessage(
      result.committed
          ? result.projectionCurrent
                ? 'Habit outcome undone.'
                : 'Saved; Today could not reload.'
          : result.error is TodayHabitCommandFailure
          ? (result.error! as TodayHabitCommandFailure).message
          : 'Habit undo could not be saved.',
    );
  }

  Future<void> _completeTask(PlanItem task) async {
    if (_openManagedPreparationPlan(task)) return;
    await _mutateTaskWithUndo(
      successMessage: 'Task completed.',
      command: (controller, targetDate) =>
          controller.completeTask(taskId: task.id, targetDate: targetDate),
    );
  }

  Future<void> _deleteTask(PlanItem task) async {
    if (task.isDeadlinePlanManaged) return;
    final controller = ref.read(todayCommandControllerProvider.notifier);
    final state = ref.read(todayCommandControllerProvider);
    final snapshot =
        state.displayedSnapshot ??
        ref.read(dashboardSnapshotProvider).valueOrNull;
    if (!state.canMutate || snapshot?.origin != DashboardOrigin.account) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AppConfirmationDialog(
        title: 'Delete task?',
        subject: task.title,
        message: 'This also removes future reservations. You can’t undo it.',
        icon: AppIcons.deleteOutline,
        confirmLabel: 'Delete',
        destructive: true,
      ),
    );
    if (!mounted || confirmed != true) return;
    final current = ref.read(todayCommandControllerProvider);
    if (!identical(
          controller,
          ref.read(todayCommandControllerProvider.notifier),
        ) ||
        !current.canMutate ||
        !identical(
          snapshot,
          current.displayedSnapshot ??
              ref.read(dashboardSnapshotProvider).valueOrNull,
        )) {
      _showTaskMessage('Today changed. Check the task again.');
      return;
    }
    await _runTaskCommand<void>(
      successMessage: 'Task deleted.',
      command: (controller, targetDate) =>
          controller.deleteTask(task: task, targetDate: targetDate),
    );
  }

  Future<void> _restoreTask(PlanItem task) async {
    if (_openManagedPreparationPlan(task)) return;
    await _runTaskCommand(
      successMessage: 'Task restored.',
      command: (controller, targetDate) =>
          controller.restoreTask(taskId: task.id, targetDate: targetDate),
    );
  }

  bool _openManagedPreparationPlan(PlanItem task) {
    final planId = task.deadlinePlanId;
    if (!task.isDeadlinePlanManaged || planId == null) return false;
    context.push(
      Uri(
        path: AppRoutes.preparationPlans,
        queryParameters: {'plan_id': planId},
      ).toString(),
    );
    return true;
  }

  Future<void> _mutateTaskWithUndo({
    required String successMessage,
    required Future<TodayCommandResult<TaskUndoToken>> Function(
      TodayCommandController controller,
      DateTime targetDate,
    )
    command,
  }) async {
    await _runTaskCommand<TaskUndoToken>(
      successMessage: successMessage,
      command: command,
      onSuccess: (token) {
        if (token == null) {
          _showTaskMessage(successMessage);
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => _undoTask(token),
            ),
          ),
        );
      },
    );
  }

  Future<void> _undoTask(TaskUndoToken token) async {
    await _runTaskCommand(
      successMessage: 'Task change undone.',
      command: (controller, targetDate) =>
          controller.undoTask(token: token, targetDate: targetDate),
    );
  }

  Future<void> _runTaskCommand<T>({
    required String successMessage,
    required Future<TodayCommandResult<T>> Function(
      TodayCommandController controller,
      DateTime targetDate,
    )
    command,
    void Function(T? value)? onSuccess,
  }) async {
    final targetDate = _currentAuthenticatedLocalDate();
    if (targetDate == null) {
      _showTaskMessage('Today is unavailable. Reload before changing tasks.');
      return;
    }
    final result = await command(
      ref.read(todayCommandControllerProvider.notifier),
      targetDate,
    );
    if (!mounted || !result.accepted) return;
    if (!result.committed) {
      final error = result.error;
      _showTaskMessage(
        error is TaskCommandException
            ? error.message
            : 'Task update could not be saved.',
      );
      return;
    }
    if (!result.projectionCurrent) {
      _showTaskMessage('Saved; Today could not reload.');
    } else if (onSuccess != null) {
      onSuccess(result.value);
    } else {
      _showTaskMessage(successMessage);
    }
  }

  DateTime? _currentAuthenticatedLocalDate() {
    final snapshot =
        ref.read(todayCommandControllerProvider).displayedSnapshot ??
        ref.read(dashboardSnapshotProvider).valueOrNull;
    if (snapshot?.origin != DashboardOrigin.account) return null;
    return snapshot?.localDate;
  }

  void _showTaskMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}

bool _sameCalendarDate(DateTime left, DateTime right) =>
    left.year == right.year &&
    left.month == right.month &&
    left.day == right.day;

class _DashboardHome extends StatelessWidget {
  const _DashboardHome({
    required this.snapshot,
    required this.commands,
    required this.projectionCurrent,
    required this.projectionStale,
    required this.onReloadToday,
    required this.overviewActions,
    required this.taskVisibility,
    required this.taskActions,
    required this.habitActions,
    required this.showExamHealth,
    required this.onRetryExamPlanHealth,
    required this.onOpenExamPlan,
    required this.supportingSections,
  });

  final DashboardSnapshot snapshot;
  final TodayCommandState commands;
  final bool projectionCurrent;
  final bool projectionStale;
  final Future<void> Function() onReloadToday;
  final TodayOverviewActions overviewActions;
  final ValueNotifier<TodayTaskVisibility> taskVisibility;
  final TodayTaskActions taskActions;
  final TodayHabitActions habitActions;
  final bool showExamHealth;
  final VoidCallback onRetryExamPlanHealth;
  final ValueChanged<String> onOpenExamPlan;
  final DashboardSupportingSections supportingSections;

  @override
  Widget build(BuildContext context) {
    final canExecute =
        snapshot.origin == DashboardOrigin.account && projectionCurrent;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth < 600
              ? AppSpacing.md
              : AppSpacing.xl;
          final desktopShell = MediaQuery.sizeOf(context).width >= 1100;
          final bottomPadding = desktopShell ? AppSpacing.xxl : 116.0;
          return RefreshIndicator(
            onRefresh: onReloadToday,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSpacing.md,
                    horizontalPadding,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: dashboardFullWeekMaximumWidth,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _DashboardHeader(snapshot: snapshot),
                            if (projectionStale) ...[
                              const SizedBox(height: AppSpacing.md),
                              AppCard(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      AppIcons.syncProblemOutlined,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Saved; Today could not reload.',
                                          ),
                                          const SizedBox(height: AppSpacing.sm),
                                          OutlinedButton.icon(
                                            onPressed: onReloadToday,
                                            icon: const Icon(AppIcons.refresh),
                                            label: const Text('Reload Today'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            TodayOverviewSections(
                              snapshot: snapshot,
                              visibleProgress: commands.visibleProgress(
                                snapshot,
                              ),
                              canExecute: canExecute,
                              actions: overviewActions,
                              latestCheckInSource: snapshot.localDate == null
                                  ? null
                                  : dashboardLatestCheckInProvider(
                                      snapshot.localDate!,
                                    ),
                              latestCheckIn: snapshot.localDate == null
                                  ? AsyncValue<DashboardCheckIn?>.error(
                                      const DashboardUnavailableException(
                                        'Profile-local Today date is unavailable.',
                                      ),
                                      StackTrace.current,
                                    )
                                  : null,
                              activities: Column(
                                key: const ValueKey('today-activities'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ValueListenableBuilder<TodayTaskVisibility>(
                                    valueListenable: taskVisibility,
                                    builder: (_, visibility, _) =>
                                        TodayTaskSections(
                                          snapshot: snapshot,
                                          commands: commands,
                                          canExecute: canExecute,
                                          visibility: visibility,
                                          actions: taskActions,
                                        ),
                                  ),
                                  SizedBox(
                                    height: useWideTodayLayout(context) ? 9 : 6,
                                  ),
                                  TodayHabitSection(
                                    snapshot: snapshot,
                                    commands: commands,
                                    canExecute: canExecute,
                                    actions: habitActions,
                                  ),
                                ],
                              ),
                            ),
                            if (showExamHealth)
                              Consumer(
                                builder: (_, ref, _) =>
                                    TodayExamPlanHealthSection(
                                      value: ref.watch(examPlanHealthProvider),
                                      onRetry: onRetryExamPlanHealth,
                                      onOpenPlan: onOpenExamPlan,
                                    ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    useWideTodayLayout(context) ? AppSpacing.md : AppSpacing.sm,
                    horizontalPadding,
                    bottomPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: dashboardFullWeekMaximumWidth,
                        ),
                        child: supportingSections,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat(
      'EEEE, MMMM d',
    ).format(snapshot.localDate ?? DateTime.now());
    return AppPageHeading(
      title: Text('Today', style: Theme.of(context).textTheme.headlineMedium),
      subtitle: Text(date, style: Theme.of(context).textTheme.bodyMedium),
      actions: const AppHeaderActions(),
    );
  }
}

class _DashboardLoadError extends StatelessWidget {
  const _DashboardLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  AppIcons.cloudOffOutlined,
                  size: 44,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Dashboard unavailable',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Your account data could not be loaded. Check your connection and try again.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(AppIcons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
