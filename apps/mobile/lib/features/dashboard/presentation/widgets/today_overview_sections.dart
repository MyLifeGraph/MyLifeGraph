import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/widgets/app_schedule_day_card.dart';
import '../../../../core/theme/app_category_visuals.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion_tokens.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../domain/entities/dashboard_snapshot.dart';
import 'dashboard_section_widgets.dart';
import 'today_summary.dart';

class TodayOverviewActions {
  const TodayOverviewActions({
    required this.onAddEvening,
    required this.onAddMorning,
    required this.onOpenPreparationPlan,
    required this.onStartPreparationFocus,
  });

  final VoidCallback onAddEvening;
  final VoidCallback onAddMorning;
  final ValueChanged<String> onOpenPreparationPlan;
  final ValueChanged<String> onStartPreparationFocus;
}

/// Both layouts share the same controls and timeline ordering.
class TodayOverviewSections extends StatelessWidget {
  const TodayOverviewSections({
    super.key,
    required this.snapshot,
    required this.canExecute,
    required this.actions,
    this.latestCheckIn,
    this.visibleProgress,
    this.activities,
    this.latestCheckInSource,
  });

  final DashboardSnapshot snapshot;
  final bool canExecute;
  final TodayOverviewActions actions;
  final Widget? activities;
  final TodayProgress? visibleProgress;
  final AsyncValue<DashboardCheckIn?>? latestCheckIn;
  final ProviderListenable<AsyncValue<DashboardCheckIn?>>? latestCheckInSource;

  @override
  Widget build(BuildContext context) {
    final wide = useWideTodayLayout(context);
    final agenda = _TodayAgenda(
      snapshot: snapshot,
      canExecute: canExecute,
      actions: actions,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TodaySummary(
          snapshot: snapshot,
          latestCheckIn: latestCheckIn,
          visibleProgress: visibleProgress,
          latestCheckInSource: latestCheckInSource,
        ),
        SizedBox(height: wide ? 26 : 9),
        if (wide && activities != null)
          TodayColumns(left: agenda, right: activities!)
        else ...[
          agenda,
          if (activities != null) ...[const SizedBox(height: 9), activities!],
        ],
      ],
    );
  }
}

class _TodayAgenda extends StatefulWidget {
  const _TodayAgenda({
    required this.snapshot,
    required this.actions,
    required this.canExecute,
  });

  final DashboardSnapshot snapshot;
  final TodayOverviewActions actions;
  final bool canExecute;

  @override
  State<_TodayAgenda> createState() => _TodayAgendaState();
}

class _TodayAgendaState extends State<_TodayAgenda> {
  bool _showAll = false;
  bool _showCompleted = false;
  final _revealed = ValueNotifier<_Revealed?>(null);

  @override
  void dispose() {
    _revealed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    final active = <TodayTimelineItem>[];
    final completed = <TodayTimelineItem>[];
    for (final item in snapshot.timeline) {
      // Elapsed calendar entries and abandoned Focus are not completions.
      final done = const {'completed', 'done'}.contains(item.state);
      (done ? completed : active).add(item);
    }
    final failures = snapshot.sourceStates?.timelineStates
        .where((state) => state.status == TodaySourceStatus.unavailable)
        .map((state) => state.message ?? 'Schedule unavailable')
        .toSet();
    final known =
        snapshot.sourceStates?.checkIns.status != TodaySourceStatus.unavailable;
    Widget event(TodayTimelineItem item) => _AgendaItem(
      key: ValueKey((item.kind, item.id)),
      current: _revealed,
      item: item,
      canExecute: widget.canExecute,
      actions: widget.actions,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TodaySectionHeading(
          title: 'Day plan',
          explanation: "Today's scheduled time blocks, in order.",
          trailing: widget.canExecute
              ? TodayActionLink(
                  label: 'Planner',
                  onPressed: () => context.push(AppRoutes.planner),
                )
              : null,
        ),
        if (failures != null && failures.isNotEmpty)
          DashboardInlineMessage(
            icon: AppIcons.warningAmberOutlined,
            message: failures.join(' '),
            color: Theme.of(context).colorScheme.error,
          ),
        _CheckInRow(
          key: const ValueKey('morning'),
          current: _revealed,
          morning: true,
          saved: known ? snapshot.checkIns?.morningSaved ?? false : null,
          onTap: widget.actions.onAddMorning,
        ),
        if (snapshot.timeline.isEmpty && (failures == null || failures.isEmpty))
          _TimelineRow(
            color: context.visualTokens.outlineSoft,
            leading: Icon(
              AppIcons.calendarTodayOutlined,
              size: 18,
              color: context.visualTokens.textSecondary,
            ),
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text(
                  'No events today',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.visualTokens.textSecondary,
                  ),
                ),
                if (widget.canExecute)
                  TodayActionLink(
                    label: 'Add event',
                    onPressed: () => context.push(
                      AppRoutes.planner,
                      extra: AppRoutes.addPlannerCommitment,
                    ),
                  ),
              ],
            ),
          ),
        for (final item in _showAll ? active : active.take(3)) event(item),
        if (active.length > 3 || completed.isNotEmpty)
          _TimelineRow(
            child: Wrap(
              spacing: AppSpacing.md,
              children: [
                if (active.length > 3)
                  Semantics(
                    expanded: _showAll,
                    child: TodayActionLink(
                      label: _showAll
                          ? 'Show less'
                          : 'Show all (${active.length})',
                      onPressed: () => setState(() => _showAll = !_showAll),
                    ),
                  ),
                if (completed.isNotEmpty)
                  Semantics(
                    expanded: _showCompleted,
                    child: TodayActionLink(
                      key: ValueKey(
                        'dashboard-expansion-control-Completed (${completed.length})',
                      ),
                      label: _showCompleted
                          ? 'Hide completed (${completed.length})'
                          : 'Completed (${completed.length})',
                      onPressed: () =>
                          setState(() => _showCompleted = !_showCompleted),
                    ),
                  ),
              ],
            ),
          ),
        if (_showCompleted)
          for (final item in completed) event(item),
        _CheckInRow(
          key: const ValueKey('evening'),
          current: _revealed,
          morning: false,
          saved: known ? snapshot.checkIns?.eveningSaved ?? false : null,
          onTap: widget.actions.onAddEvening,
        ),
      ],
    );
  }
}

/// One continuous spine. Each row owns its segment so wrapping a title,
/// changing text scale or revealing history never detaches a dot.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.child,
    this.leading,
    this.color,
    this.onTap,
    this.first = false,
    this.last = false,
  });

  final Widget child;
  final Widget? leading;
  final Color? color;
  final VoidCallback? onTap;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final wide = useWideTodayLayout(context);
    final compact = MediaQuery.sizeOf(context).width < 360;
    final timeWidth = MediaQuery.textScalerOf(
      context,
    ).scale(39).clamp(44.0, 94.0);
    final gutter = compact ? 22.0 : 30.0;
    final spine = timeWidth + gutter / 2;
    final half = first || last;
    final line = context.visualTokens.textSecondary.withValues(alpha: 0.26);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.md),
        onTap: onTap,
        child: Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            PositionedDirectional(
              start: spine - 0.5,
              width: 1,
              top: 0,
              bottom: 0,
              child: FractionallySizedBox(
                heightFactor: half ? 0.5 : 1,
                alignment: first ? Alignment.bottomCenter : Alignment.topCenter,
                child: ColoredBox(color: line),
              ),
            ),
            if (color != null)
              PositionedDirectional(
                start: spine - 5.5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(context).scaffoldBackgroundColor,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: half ? (wide ? 62 : 48) : (wide ? 74 : 53),
              ),
              child: Row(
                children: [
                  SizedBox(width: timeWidth, child: leading),
                  SizedBox(width: gutter),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: half ? 6 : 4),
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Trigger { hover, keyboard, touch }

typedef _Revealed = ({Object row, _Trigger trigger});

/// One owner prevents a parked mouse from keeping a second row open when
/// the user switches to keyboard or touch. No application state is involved.
class _PlanActions extends StatefulWidget {
  const _PlanActions({
    required this.current,
    required this.onOpen,
    required this.builder,
  });

  final ValueNotifier<_Revealed?> current;
  final VoidCallback? onOpen;
  final Widget Function(VoidCallback? onTap, bool visible, VoidCallback dismiss)
  builder;

  @override
  State<_PlanActions> createState() => _PlanActionsState();
}

class _PlanActionsState extends State<_PlanActions> {
  final _row = Object();
  bool _touch = false;

  _Trigger? get _trigger {
    final active = widget.current.value;
    return active?.row == _row ? active?.trigger : null;
  }

  void _show(_Trigger trigger) {
    widget.current.value = (row: _row, trigger: trigger);
  }

  void _dismiss() {
    if (_trigger != null) widget.current.value = null;
  }

  void _activate() {
    if (_touch && _trigger != _Trigger.touch) {
      _show(_Trigger.touch);
    } else {
      _dismiss();
      widget.onOpen?.call();
    }
    _touch = false;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onOpen == null) return widget.builder(null, false, _dismiss);
    return MouseRegion(
      onEnter: (_) => _show(_Trigger.hover),
      onExit: (_) {
        if (_trigger == _Trigger.hover) _dismiss();
      },
      child: Focus(
        canRequestFocus: false,
        includeSemantics: false,
        onFocusChange: (focused) {
          if (focused && _trigger != _Trigger.hover) {
            _show(_Trigger.keyboard);
          } else if (!focused && _trigger == _Trigger.keyboard) {
            _dismiss();
          }
        },
        onKeyEvent: (_, event) {
          _touch = false;
          if (event.logicalKey == LogicalKeyboardKey.escape &&
              _trigger != null) {
            _dismiss();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Listener(
          onPointerDown: (event) =>
              _touch = event.kind != PointerDeviceKind.mouse,
          onPointerCancel: (_) => _touch = false,
          child: ValueListenableBuilder<_Revealed?>(
            valueListenable: widget.current,
            builder: (context, active, _) {
              final visible = active?.row == _row;
              return TapRegion(
                onTapOutside: visible ? (_) => _dismiss() : null,
                child: widget.builder(_activate, visible, _dismiss),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Reserve the inline slot so hovering doesn't move text or the next row.
/// A hidden action has no hit target and cannot receive keyboard focus.
class _PlanShortcut extends StatelessWidget {
  const _PlanShortcut({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = context.motionTokens;
    return ExcludeSemantics(
      excluding: !visible,
      child: ExcludeFocus(
        excluding: !visible,
        child: IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            duration: motion.selectionFor(context),
            curve: motion.curve,
            opacity: visible ? 1 : 0,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _CheckInRow extends StatelessWidget {
  const _CheckInRow({
    super.key,
    required this.current,
    required this.morning,
    required this.saved,
    required this.onTap,
  });

  final ValueNotifier<_Revealed?> current;
  final bool morning;
  final bool? saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final theme = Theme.of(context);
    final title = morning ? 'Morning check-in' : 'Evening check-in';
    final accent = switch (saved) {
      true => tokens.success,
      false => tokens.attention,
      null => tokens.textSecondary,
    };
    final label = switch (saved) {
      true => 'Edit $title. Saved today.',
      false => 'Add $title',
      null => 'Open $title',
    };
    final wide = useWideTodayLayout(context);

    return _PlanActions(
      current: current,
      onOpen: onTap,
      builder: (activate, visible, _) => Semantics(
        key: ValueKey(morning ? 'today-morning' : 'today-evening'),
        container: true,
        excludeSemantics: true,
        button: true,
        label: label,
        onTap: onTap,
        child: _TimelineRow(
          first: morning,
          last: !morning,
          onTap: activate,
          leading: Icon(
            morning ? AppIcons.wbSunnyOutlined : AppIcons.nightsStayOutlined,
            size: 20,
            color: accent,
          ),
          color: accent,
          child: Row(
            children: [
              Flexible(
                fit: wide ? FlexFit.loose : FlexFit.tight,
                child: Text(title, style: _rowTitle(context)),
              ),
              SizedBox(width: wide ? 16 : 8),
              _PlanShortcut(
                visible: visible,
                child: Text(
                  switch (saved) {
                    true => 'Saved',
                    false => 'Add',
                    null => 'Open',
                  },
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: saved == true
                        ? tokens.success
                        : theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

TextStyle? _rowTitle(BuildContext context) =>
    Theme.of(context).textTheme.titleMedium?.copyWith(
      fontSize: useWideTodayLayout(context) ? 16 : 15,
      fontWeight: FontWeight.w600,
      height: 1.3,
      letterSpacing: -0.3,
    );

class _AgendaItem extends StatelessWidget {
  const _AgendaItem({
    super.key,
    required this.current,
    required this.item,
    required this.canExecute,
    required this.actions,
  });

  final ValueNotifier<_Revealed?> current;
  final TodayTimelineItem item;
  final bool canExecute;
  final TodayOverviewActions actions;

  bool get _canStartPreparation =>
      canExecute &&
      item.blockId != null &&
      const {'upcoming', 'partial', 'missed'}.contains(item.state);

  @override
  Widget build(BuildContext context) {
    final category = _agendaCategory(item.kind);
    final appearance = category.visual(context);
    final detail = _agendaDetail(item);
    final rowAction = _rowAction(context);
    final time = _agendaTime(item);
    final tokens = context.visualTokens;
    final theme = Theme.of(context).textTheme;
    final small = theme.bodySmall?.copyWith(
      color: tokens.textSecondary,
      fontSize: 13,
      height: 1.35,
    );
    final isPrep = item.kind == TodayTimelineKind.preparation;
    final hasPlan = isPrep && item.planId != null;
    final hasFocus = isPrep
        ? _canStartPreparation
        : item.kind == TodayTimelineKind.taskBlock && canExecute;
    final activeSession = item.state == 'active';
    final action = switch (item.kind) {
      _ when hasFocus => ('Focus', 'Start focus'),
      TodayTimelineKind.focusSession =>
        activeSession
            ? ('Resume', 'Open Focus timer')
            : ('Review', 'Review Focus session'),
      TodayTimelineKind.habitSlot => ('Log habit', 'Log habit'),
      _ when hasPlan => ('Plan', 'Open plan'),
      _ => null,
    };
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item.title, style: _rowTitle(context)),
        const SizedBox(height: 2),
        DefaultTextStyle(
          style: small!,
          child: Wrap(
            spacing: 3,
            children: [
              Text(appearance.label),
              if (detail != null) ...[const Text('·'), Text(detail)],
            ],
          ),
        ),
        if (item.location != null) Text(item.location!, style: small),
      ],
    );
    return _PlanActions(
      current: current,
      onOpen: rowAction,
      builder: (activate, visible, dismiss) {
        void openPlan() {
          dismiss();
          actions.onOpenPreparationPlan(item.planId!);
        }

        void open() {
          dismiss();
          rowAction?.call();
        }

        final buttons = _PlanShortcut(
          visible: visible,
          child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (hasPlan && hasFocus)
                IconButton(
                  tooltip: 'Open plan',
                  onPressed: openPlan,
                  icon: const Icon(AppIcons.calendarMonthOutlined, size: 18),
                  color: tokens.textSecondary,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(44),
                    padding: EdgeInsets.zero,
                  ),
                ),
              if (rowAction != null && action != null)
                Tooltip(
                  message: action.$2,
                  child: TodayActionLink(label: action.$1, onPressed: open),
                ),
            ],
          ),
        );
        return Semantics(
          container: true,
          button: rowAction == null ? null : true,
          onTap: rowAction == null ? null : open,
          hint: action?.$2,
          customSemanticsActions: hasPlan && hasFocus && !visible
              ? {const CustomSemanticsAction(label: 'Open plan'): openPlan}
              : null,
          child: _TimelineRow(
            onTap: activate,
            color: scheduleAccent(context, category),
            leading: Semantics(
              label: time,
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, part) in time.split('–').indexed)
                    Text(
                      part,
                      textAlign: TextAlign.center,
                      style: i == 0
                          ? theme.labelLarge?.copyWith(
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            )
                          : small,
                    ),
                ],
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (action == null || rowAction == null) return label;
                if (constraints.maxWidth <
                    MediaQuery.textScalerOf(
                      context,
                    ).scale(hasPlan && hasFocus ? 245 : 210)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      label,
                      ClipRect(
                        child: AnimatedAlign(
                          alignment: AlignmentDirectional.topEnd,
                          heightFactor: visible ? 1 : 0,
                          duration: context.motionTokens.selectionFor(context),
                          child: buttons,
                        ),
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: label),
                    const SizedBox(width: 4),
                    buttons,
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  VoidCallback? _rowAction(BuildContext context) {
    switch (item.kind) {
      case TodayTimelineKind.focusSession:
        return () => context.push(
          Uri(
            path: AppRoutes.deepWork,
            queryParameters: {'session_id': item.id},
          ).toString(),
        );
      case TodayTimelineKind.preparation:
        if (_canStartPreparation) {
          return () => actions.onStartPreparationFocus(item.blockId!);
        }
        final planId = item.planId;
        return planId == null
            ? null
            : () => actions.onOpenPreparationPlan(planId);
      case TodayTimelineKind.taskBlock:
        return canExecute
            ? () => context.push(
                _scheduledFocusRoute(
                  sourceKind: 'planner_task_block',
                  blockId: item.id,
                ),
              )
            : null;
      case TodayTimelineKind.habitSlot:
        return canExecute
            ? () => context.push(AppRoutes.habitCompletion)
            : null;
      case TodayTimelineKind.setupCommitment:
      case TodayTimelineKind.calendarEvent:
      case TodayTimelineKind.manualCommitment:
        return null;
    }
  }
}

String _scheduledFocusRoute({
  required String sourceKind,
  required String blockId,
}) => Uri(
  path: AppRoutes.deepWork,
  queryParameters: {'source_kind': sourceKind, 'source_block_id': blockId},
).toString();

String _agendaTime(TodayTimelineItem item) {
  if (item.allDay) return 'All day';
  final startsAt = item.startsAt;
  final endsAt = item.endsAt;
  if (startsAt == null || endsAt == null) return 'Time unavailable';
  return '${DateFormat.Hm().format(startsAt)}–${DateFormat.Hm().format(endsAt)}';
}

String? _agendaDetail(TodayTimelineItem item) => switch (item.kind) {
  TodayTimelineKind.setupCommitment => null,
  TodayTimelineKind.preparation
      when item.state == 'partial' &&
          item.creditedTrackedMinutes != null &&
          item.plannedMinutes != null =>
    '${item.creditedTrackedMinutes}/${item.plannedMinutes} min',
  TodayTimelineKind.preparation => [
    _preparationStateLabel(item.state ?? ''),
    if (item.creditedTrackedMinutes != null && item.plannedMinutes != null)
      '${item.creditedTrackedMinutes}/${item.plannedMinutes} min tracked',
  ].join(' · '),
  TodayTimelineKind.calendarEvent =>
    item.sourceLabel ?? 'Imported calendar event',
  TodayTimelineKind.focusSession => [
    switch (item.state) {
      'active' => 'Active',
      'completed' => 'Completed',
      'abandoned' => 'Abandoned',
      _ => 'Focus',
    },
    if (item.actualMinutes != null) '${item.actualMinutes} min',
  ].join(' · '),
  TodayTimelineKind.taskBlock || TodayTimelineKind.habitSlot =>
    item.plannedMinutes == null ? null : '${item.plannedMinutes} min reserved',
  TodayTimelineKind.manualCommitment => null,
};

AppCategory _agendaCategory(TodayTimelineKind kind) => switch (kind) {
  TodayTimelineKind.setupCommitment => AppCategory.setup,
  TodayTimelineKind.preparation => AppCategory.preparation,
  TodayTimelineKind.calendarEvent => AppCategory.calendar,
  TodayTimelineKind.focusSession => AppCategory.focus,
  TodayTimelineKind.taskBlock => AppCategory.task,
  TodayTimelineKind.habitSlot => AppCategory.habit,
  TodayTimelineKind.manualCommitment => AppCategory.fixedCommitment,
};

String _preparationStateLabel(String state) => switch (state) {
  'upcoming' => 'Upcoming',
  'partial' => 'Partly tracked',
  'completed' => 'Completed',
  'missed' => 'Missed',
  _ => 'Preparation',
};
