import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_liquid_glass.dart';
import '../../../../core/widgets/app_schedule_day_card.dart';
import '../../../../core/theme/app_category_visuals.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion_tokens.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_info_disclosure.dart';
import '../../domain/entities/dashboard_snapshot.dart';
import 'dashboard_section_widgets.dart';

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

/// Keep the phone reading order and pair related desktop cards.
class TodayOverviewSections extends StatelessWidget {
  const TodayOverviewSections({
    super.key,
    required this.snapshot,
    required this.canExecute,
    required this.actions,
    this.latestCheckIn,
    this.activities,
    this.latestCheckInSource,
  });

  final DashboardSnapshot snapshot;
  final bool canExecute;
  final TodayOverviewActions actions;
  final Widget? activities;
  final AsyncValue<DashboardCheckIn?>? latestCheckIn;
  final ProviderListenable<AsyncValue<DashboardCheckIn?>>? latestCheckInSource;

  @override
  Widget build(BuildContext context) {
    final agenda = _TodayAgenda(
      snapshot: snapshot,
      canExecute: canExecute,
      onOpenPreparationPlan: actions.onOpenPreparationPlan,
      onStartPreparationFocus: actions.onStartPreparationFocus,
    );
    final progress = _TodayProgressCard(snapshot: snapshot);
    final checkIn = _CheckInStreakCard(
      snapshot: snapshot,
      latest: (streak) => switch (latestCheckInSource) {
        final source? => Consumer(
          builder: (_, ref, _) =>
              _LatestCheckInInset(streak: streak, value: ref.watch(source)),
        ),
        null => _LatestCheckInInset(
          streak: streak,
          value: latestCheckIn ?? AsyncData(snapshot.latestCheckIn),
        ),
      },
      onAddMorning: actions.onAddMorning,
      onAddEvening: actions.onAddEvening,
    );
    if (useWideTodayLayout(context)) {
      return Table(
        columnWidths: const {
          0: FlexColumnWidth(13),
          1: FixedColumnWidth(AppSpacing.md),
          2: FlexColumnWidth(10),
        },
        children: [
          TableRow(
            children: [
              checkIn,
              const SizedBox.shrink(),
              TableCell(
                verticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
                child: progress,
              ),
            ],
          ),
          const TableRow(
            children: [
              SizedBox(height: AppSpacing.md),
              SizedBox.shrink(),
              SizedBox.shrink(),
            ],
          ),
          TableRow(
            children: [
              agenda,
              const SizedBox.shrink(),
              activities ?? const SizedBox.shrink(),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        checkIn,
        const SizedBox(height: AppSpacing.md),
        agenda,
        const SizedBox(height: AppSpacing.md),
        progress,
        if (activities != null) ...[
          const SizedBox(height: AppSpacing.lg),
          activities!,
        ],
      ],
    );
  }
}

class _CheckInStreakCard extends StatelessWidget {
  const _CheckInStreakCard({
    required this.snapshot,
    required this.latest,
    required this.onAddMorning,
    required this.onAddEvening,
  });

  final DashboardSnapshot snapshot;
  final Widget Function(Widget? streak) latest;
  final VoidCallback onAddMorning;
  final VoidCallback onAddEvening;

  @override
  Widget build(BuildContext context) {
    final checkIns = snapshot.checkIns;
    final unavailable =
        snapshot.sourceStates?.checkIns.status == TodaySourceStatus.unavailable;
    final violet = AppLiquidGlass.violetOf(context);
    final compact =
        violet &&
        (MediaQuery.sizeOf(context).width < 600 ||
            MediaQuery.sizeOf(context).width >= 1200) &&
        MediaQuery.textScalerOf(context).scale(16) <= 20;
    final desktop = useWideTodayLayout(context);
    final days = checkIns?.completedDaysStreak ?? 0;
    final streak = TodayInfoDisclosure(
      topic: 'Check-in streak',
      description:
          'Both check-ins count as one day. Catch up within 48 hours after the day ends to keep your streak.',
      headerBuilder: (context, infoButton) => compact && !unavailable
          ? latest(
              AppInfoHeading(
                interactive: true,
                child: desktop
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIcons.localFireDepartmentOutlined,
                            size: 24,
                            color: context.visualTokens.attention,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Streak',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '$days ${days == 1 ? "day" : "days"}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ],
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIcons.localFireDepartmentOutlined,
                            color: context.visualTokens.attention,
                            size: 20,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$days ${days == 1 ? "day" : "days"}',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'Streak',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: context.visualTokens.textSecondary),
                          ),
                        ],
                      ),
              ),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  AppIcons.localFireDepartmentOutlined,
                  color: context.visualTokens.attention,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppInfoHeading(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final theme = Theme.of(context).textTheme;
                        final label = Text(
                          constraints.maxWidth < 340
                              ? 'Streak'
                              : 'Check-in streak',
                          style: theme.titleMedium,
                        );
                        final count = unavailable
                            ? Text('Unavailable', style: theme.bodySmall)
                            : Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: '$days',
                                      style: theme.headlineSmall,
                                    ),
                                    TextSpan(
                                      text: days == 1 ? ' day' : ' days',
                                      style: theme.bodyMedium,
                                    ),
                                  ],
                                ),
                              );
                        // Normal phone sizes stay on one line. Enlarged type
                        // wraps rather than shrinking or clipping information.
                        if (MediaQuery.textScalerOf(context).scale(16) > 20 ||
                            constraints.maxWidth < 180) {
                          return Wrap(
                            spacing: AppSpacing.md,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [label, count],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: label),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  right: AppSpacing.sm,
                                ),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: count,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                infoButton,
              ],
            ),
    );
    return AppCard(
      padding: desktop && compact
          ? const EdgeInsets.fromLTRB(20, 18, 20, 8)
          : EdgeInsets.all(compact ? 12 : AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          streak,

          if (unavailable) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              snapshot.sourceStates?.checkIns.message ??
                  'Check-ins could not be loaded.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (!compact || unavailable) const SizedBox(height: AppSpacing.sm),
          if (!compact || unavailable) latest(null),
          if (violet)
            Divider(height: desktop ? 24 : 20)
          else
            const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 600;
              final compactActions = compact && violet &&
                  constraints.maxWidth < 310 * MediaQuery.textScalerOf(context).scale(14) / 14;
              final morning = _CheckInButton(
                label: 'Morning check-in',
                compactLabel: compactActions ? 'Morning' : 'Morning Check-in',
                saved: checkIns?.morningSaved == true,
                icon: AppIcons.wbSunnyOutlined,
                compact: compact,
                onPressed: onAddMorning,
              );
              final evening = _CheckInButton(
                label: 'Evening check-in',
                compactLabel: compactActions ? 'Evening' : 'Evening Check-in',
                saved: checkIns?.eveningSaved == true,
                icon: AppIcons.nightsStayOutlined,
                compact: compact,
                onPressed: onAddEvening,
              );
              return OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: AppSpacing.sm,
                overflowSpacing: AppSpacing.sm,
                children: [morning, evening],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LatestCheckInInset extends StatelessWidget {
  const _LatestCheckInInset({required this.value, required this.streak});
  final Widget? streak;

  final AsyncValue<DashboardCheckIn?> value;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => _fallback(context, const Text('Loading latest check-in…')),
      error: (_, __) =>
          _fallback(context, const Text('Latest check-in unavailable.')),
      data: (checkIn) {
        if (checkIn == null) {
          return _fallback(context, const Text('No saved check-in yet.'));
        }
        if (streak != null && useWideTodayLayout(context)) {
          return _desktopSummary(
            context,
            Column(
              key: const ValueKey('beat-yesterday'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _heading(context, checkIn),
                const SizedBox(height: AppSpacing.sm),
                _latestValues(context, checkIn),
              ],
            ),
          );
        }
        return Column(
          key: const ValueKey('beat-yesterday'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (streak == null) ...[
              _heading(context, checkIn),
              const SizedBox(height: AppSpacing.sm),
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [
                    Text('Last check-in', style: Theme.of(context).textTheme.titleSmall),
                    Text(
                      '(${DateFormat.yMMMd().format(checkIn.entryDate)})',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.visualTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            _latestValues(context, checkIn),
          ],
        );
      },
    );
  }

  Widget _heading(BuildContext context, DashboardCheckIn checkIn) {
    final label = Wrap(
      spacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('Last check-in'),
        Text(
          '(${DateFormat.yMMMd().format(checkIn.entryDate)})',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    return label;
  }

  Widget _fallback(BuildContext context, Widget message) {
    final summary = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Last check-in', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        DefaultTextStyle.merge(
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: context.visualTokens.textSecondary,
          ),
          child: message,
        ),
      ],
    );
    if (streak == null) return summary;
    if (useWideTodayLayout(context)) return _desktopSummary(context, summary);
    return Row(
      children: [
        SizedBox(width: 88, child: streak),
        const SizedBox(width: 16),
        Expanded(child: summary),
      ],
    );
  }

  Widget _desktopSummary(BuildContext context, Widget summary) {
    return Row(
      children: [
        streak!,
        const SizedBox(height: 40, child: VerticalDivider(width: 40)),
        Expanded(child: summary),
      ],
    );
  }

  Widget _latestValues(BuildContext context, DashboardCheckIn checkIn) {
    final inlineStreak = streak != null && !useWideTodayLayout(context);
    final metrics = _beatYesterdayMetrics(checkIn);
    if (metrics.isEmpty) {
      return Column(
        children: [
          if (inlineStreak) streak!,
          const Text('No core values saved.'),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16);
        if (inlineStreak) {
          final cells = [
            for (final metric in metrics) _BeatYesterdayMetric(metric: metric),
            Center(child: streak!),
          ];
          final columns = constraints.maxWidth >= 255 * scale / 16 &&
                  cells.length != 4 ? 3 : 2;
          return Column(
            children: [
              for (var i = 0; i < cells.length; i += columns) ...[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    for (final cell in cells.skip(i).take(columns))
                      Expanded(child: cell),
                  ],
                ),
              ],
            ],
          );
        }
        final columns = streak != null
            ? (constraints.maxWidth / (78 * scale / 16)).floor().clamp(
                1,
                metrics.length,
              )
            : constraints.maxWidth >= 760 && scale < 22
            ? 5
            : scale > 25
            ? 1
            : 2;
        final width =
            (constraints.maxWidth - (columns - 1) * AppSpacing.xs) / columns;
        return Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.md,
          children: [
            for (final metric in metrics)
              SizedBox(
                width: width,
                child: _BeatYesterdayMetric(metric: metric),
              ),
          ],
        );
      },
    );
  }
}

class _BeatYesterdayMetric extends StatelessWidget {
  const _BeatYesterdayMetric({required this.metric});

  final ({String label, String value}) metric;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final (icon, color) = switch (metric.label) {
      'Mood' => (AppIcons.moodOutlined, tokens.success),
      'Energy' => (AppIcons.boltOutlined, tokens.info),
      'Sleep duration' => (AppIcons.bedtimeOutlined, tokens.dataViolet),
      'Sleep quality' => (AppIcons.nightsStayOutlined, tokens.brand),
      'Stress' => (AppIcons.warningAmberOutlined, tokens.attention),
      _ => (AppIcons.infoOutline, tokens.textSecondary),
    };
    final textTheme = Theme.of(context).textTheme;
    final valueFirst = useWideTodayLayout(context) ||
        (AppLiquidGlass.violetOf(context) && MediaQuery.sizeOf(context).width < 600);
    final value = Text(metric.value, textAlign: TextAlign.center, style: textTheme.titleMedium);
    return Semantics(
      label: '${metric.label}: ${metric.value}',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 4),
            if (valueFirst) value,
            Text(
              metric.label,
              textAlign: TextAlign.center,
              style: textTheme.labelMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            if (!valueFirst) value,
          ],
        ),
      ),
    );
  }
}

List<({String label, String value})> _beatYesterdayMetrics(
  DashboardCheckIn checkIn,
) {
  return [
    if (checkIn.mood != null) (label: 'Mood', value: '${checkIn.mood}/10'),
    if (checkIn.energy != null)
      (label: 'Energy', value: '${checkIn.energy}/10'),
    if (checkIn.stress != null)
      (label: 'Stress', value: '${checkIn.stress}/10'),
    if (checkIn.sleepHours != null)
      (
        label: 'Sleep duration',
        value: '${_compactDecimal(checkIn.sleepHours!)} h',
      ),
    if (checkIn.sleepQuality != null)
      (label: 'Sleep quality', value: '${checkIn.sleepQuality}/10'),
  ];
}

String _compactDecimal(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(1);

class _CheckInButton extends StatelessWidget {
  const _CheckInButton({
    required this.label,
    required this.saved,
    required this.icon,
    required this.onPressed,
    this.compact = false,
    this.compactLabel,
  });

  final String label;
  final String? compactLabel;
  final bool saved;
  final bool compact;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = '${saved ? 'Edit' : 'Add'} $label';
    final tokens = context.visualTokens;
    final statusColor = saved ? tokens.success : tokens.attention;
    final style = ButtonStyle(
      foregroundColor: WidgetStatePropertyAll(statusColor),
      side: WidgetStatePropertyAll(
        BorderSide(color: statusColor.withValues(alpha: 0.5)),
      ),
      backgroundColor: WidgetStatePropertyAll(
        saved ? tokens.successSurface : tokens.attentionSurface,
      ),
    );
    if (AppLiquidGlass.violetOf(context)) {
      return Semantics(
        label: '$text. ${saved ? 'Saved' : 'Not saved'} today.',
        button: true,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            backgroundColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            minimumSize: const Size(0, 44),
          ),
          onPressed: onPressed,
          icon: Icon(
            saved ? AppIcons.checkCircleOutline : icon,
            color: statusColor,
            size: 18,
          ),
          label: Text(
            compact ? (compactLabel ?? label) : text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      label: '$text. ${saved ? 'Saved' : 'Not saved'} today.',
      child: compact
          ? _compactButton(context, style)
          : OutlinedButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(saved ? AppIcons.checkCircleOutline : icon),
              label: Text(text),
            ),
    );
  }

  Widget _compactButton(BuildContext context, ButtonStyle style) {
    final textTheme = Theme.of(context).textTheme;
    final child = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(saved ? AppIcons.checkCircleOutline : icon, size: 18),
          const SizedBox(height: 2),
          Text(
            compactLabel ?? label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.labelLarge,
          ),
          Text(
            saved ? 'Done' : 'To do',
            style: textTheme.labelSmall?.copyWith(
              color: saved
                  ? context.visualTokens.success
                  : context.visualTokens.attention,
            ),
          ),
        ],
      ),
    );
    return OutlinedButton(
      onPressed: onPressed,
      style: style.copyWith(
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        minimumSize: const WidgetStatePropertyAll(Size.zero),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      child: child,
    );
  }
}

class _TodayProgressCard extends StatelessWidget {
  const _TodayProgressCard({required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final progress = snapshot.progress;
    final wide = useWideTodayLayout(context);
    final percent = progress == null || progress.total == 0
        ? 0
        : (100 * progress.completed ~/ progress.total).clamp(0, 100);
    final stacked = progress != null &&
        MediaQuery.sizeOf(context).width < 600 &&
        (MediaQuery.sizeOf(context).width < 380 ||
            MediaQuery.textScalerOf(context).scale(16) > 20);
    final heading = TodayInfoDisclosure(
      topic: 'Today\'s progress',
      description:
          'Includes both check-ins, today\'s tasks and habits, and confirmed preparation blocks. Skipped habits do not count as completed.',
      headerBuilder: (context, infoButton) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Padding(
              padding: EdgeInsets.only(
                top: AppLiquidGlass.violetOf(context)
                    ? 0
                    : AppSpacing.sm,
              ),
              child: AppInfoHeading(
                interactive: AppLiquidGlass.violetOf(context),
                child: Text(
                  'Today\'s progress',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ),
          if (!AppLiquidGlass.violetOf(context)) infoButton,
        ],
      ),
    );
    final summary = Row(
      children: [
        if (progress != null) ...[
          SizedBox.square(
            dimension: wide ? 76 : 64,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress.ratio),
              duration: context.motionTokens.emphasisFor(context),
              builder: (context, value, _) => Stack(
                alignment: Alignment.center,
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(3),
                    child: CircularProgressIndicator(
                      value: value,
                      strokeCap: StrokeCap.round,
                      strokeWidth: 5,
                      color: context.visualTokens.success,
                      backgroundColor: context.visualTokens.outlineSoft,
                    ),
                  ),
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          wide
                              ? '$percent%'
                              : '${progress.completed}/${progress.total}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
        ],
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!stacked) ...[
                heading,
                const SizedBox(height: AppSpacing.sm),
              ],
              if (progress == null) ...[
                Text(
                  'Progress unavailable',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'At least one counted source could not be verified, so no partial total is shown.',
                ),
              ] else ...[
                Text(
                  '${progress.completed}/${progress.total} completed',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ],
    );
    return AppCard(
      padding: EdgeInsets.all(wide ? 20 : AppSpacing.md),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                const SizedBox(height: AppSpacing.sm),
                summary,
              ],
            )
          : summary,
    );
  }
}

class _TodayAgenda extends StatefulWidget {
  const _TodayAgenda({
    required this.snapshot,
    required this.canExecute,
    required this.onOpenPreparationPlan,
    required this.onStartPreparationFocus,
  });

  final DashboardSnapshot snapshot;
  final bool canExecute;
  final ValueChanged<String> onOpenPreparationPlan;
  final ValueChanged<String> onStartPreparationFocus;

  @override
  State<_TodayAgenda> createState() => _TodayAgendaState();
}

class _TodayAgendaState extends State<_TodayAgenda> {
  bool _showAll = false;
  bool _showCompleted = false;

  Widget _item(TodayTimelineItem item) => _AgendaItem(
    item: item,
    canExecute: widget.canExecute,
    onOpenPreparationPlan: widget.onOpenPreparationPlan,
    onStartPreparationFocus: widget.onStartPreparationFocus,
  );

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    // Elapsed calendar entries and abandoned Focus are not completions.
    final completed = snapshot.timeline
        .where((item) => const {'completed', 'done'}.contains(item.state))
        .toList(growable: false);
    final active = snapshot.timeline
        .where((item) => !const {'completed', 'done'}.contains(item.state))
        .toList(growable: false);
    final sourceErrors =
        snapshot.sourceStates?.timelineStates
            .where((state) => state.status == TodaySourceStatus.unavailable)
            .map((state) => state.message)
            .whereType<String>()
            .toList(growable: false) ??
        const <String>[];
    final wide = useWideTodayLayout(context);
    final unavailable =
        snapshot.sourceStates?.timelineStates.any(
          (state) => state.status == TodaySourceStatus.unavailable,
        ) ??
        false;
    final heading = DashboardSectionTitle(
      title: 'Today\'s schedule',
      subtitle: 'Today\'s scheduled time blocks, in order.',
      tapForInfo: AppLiquidGlass.violetOf(context),
      icon: AppLiquidGlass.violetOf(context) ? null : AppIcons.schedule,
      compactTrailing: true,
      trailing: widget.canExecute && AppLiquidGlass.violetOf(context)
          ? TextButton.icon(
              onPressed: () => context.push(AppRoutes.planner),
              label: const Text('Planner'),
              icon: const Icon(AppIcons.openInNew, size: 16),
              iconAlignment: IconAlignment.end,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
            )
          : null,
    );
    final items = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in _showAll ? active : active.take(3)) ...[
          if (item != active.first)
            const Divider(height: 1, indent: 8, endIndent: 8),
          _item(item),
        ],
        if (active.length > 3)
          TextButton.icon(
            iconAlignment: IconAlignment.end,
            onPressed: () => setState(() => _showAll = !_showAll),
            icon: Icon(_showAll ? AppIcons.expandLess : AppIcons.expandMore),
            label: Text(_showAll ? 'Show less' : 'Show all (${active.length})'),
          ),
        if (completed.isNotEmpty)
          DashboardInlineExpansionCard(
            title: 'Completed (${completed.length})',
            expanded: _showCompleted,
            onToggle: () => setState(() => _showCompleted = !_showCompleted),
            child: Column(children: completed.map(_item).toList()),
          ),
      ],
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: wide && snapshot.timeline.isEmpty && !unavailable
          ? MainAxisAlignment.spaceBetween
          : MainAxisAlignment.start,
      crossAxisAlignment: wide
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        if (wide) Semantics(container: true, child: heading) else heading,
        if (sourceErrors.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          DashboardInlineMessage(
            icon: AppIcons.warningAmberOutlined,
            message: sourceErrors.join(' '),
            color: Theme.of(context).colorScheme.error,
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        if (snapshot.timeline.isNotEmpty)
          if (wide)
            items
          else
            AppCard(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.xs,
                horizontal: AppSpacing.sm,
              ),
              child: items,
            )
        else if (!wide)
          const DashboardEmptySectionCard(
            icon: AppIcons.calendarTodayOutlined,
            message: 'Nothing timed on the calendar today.',
          )
        else if (!unavailable)
          Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: widget.canExecute ? 16 : 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AppIcons.calendarTodayOutlined,
                    size: 30,
                    color: context.visualTokens.brand,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No events today',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.visualTokens.textSecondary,
                    ),
                  ),
                  if (widget.canExecute)
                    TextButton.icon(
                      onPressed: () => context.push(
                        AppRoutes.planner,
                        extra: AppRoutes.addPlannerCommitment,
                      ),
                      icon: const Icon(AppIcons.add, size: 18),
                      label: const Text('Add event'),
                    ),
                ],
              ),
            ),
          )
        else if (sourceErrors.isEmpty)
          const Text('Schedule unavailable'),
      ],
    );
    if (!wide) return content;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: snapshot.timeline.isEmpty && !unavailable
          ? ConstrainedBox(constraints: todayPanelConstraints, child: content)
          : content,
    );
  }
}

class _AgendaItem extends StatelessWidget {
  const _AgendaItem({
    required this.item,
    required this.canExecute,
    required this.onOpenPreparationPlan,
    required this.onStartPreparationFocus,
  });

  final TodayTimelineItem item;
  final bool canExecute;
  final ValueChanged<String> onOpenPreparationPlan;
  final ValueChanged<String> onStartPreparationFocus;

  @override
  Widget build(BuildContext context) {
    final category = _agendaCategory(item.kind);
    final appearance = category.visual(context);
    final detail =
        AppLiquidGlass.violetOf(context) &&
            item.kind == TodayTimelineKind.preparation &&
            item.state == 'partial' &&
            item.creditedTrackedMinutes != null &&
            item.plannedMinutes != null
        ? '${item.creditedTrackedMinutes}/${item.plannedMinutes} min'
        : _agendaDetail(item);
    final rowAction = _rowAction(context);
    final isPast = const {'completed', 'ended', 'done'}.contains(item.state);
    return Semantics(
      container: true,
      button: rowAction != null,
      enabled: rowAction != null,
      label: '${appearance.label}. ${item.title}. ${_agendaTime(item)}.',
      child: Opacity(
        opacity: isPast ? 0.62 : 1,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: rowAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
              child: Row(
                children: [
                  ScheduleTimeLabel(_agendaTime(item)),
                  const SizedBox(width: 12),
                  ScheduleAccent(category),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        DefaultTextStyle(
                          style: Theme.of(context).textTheme.bodySmall!
                              .copyWith(
                                color: context.visualTokens.textSecondary,
                              ),
                          child: Wrap(
                            spacing: 4,
                            children: [
                              Text(appearance.label),
                              if (detail != null) ...[
                                const Text('·'),
                                Text(detail),
                              ],
                            ],
                          ),
                        ),
                        if (item.kind == TodayTimelineKind.preparation &&
                            item.plannedMinutes != null &&
                            item.plannedMinutes! > 0 &&
                            item.creditedTrackedMinutes != null) ...[
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                            minHeight: 3,
                            color: context.visualTokens.dataViolet,
                            backgroundColor: context.visualTokens.outlineSoft,
                            value:
                                (item.creditedTrackedMinutes! /
                                        item.plannedMinutes!)
                                    .clamp(0, 1),
                          ),
                        ],
                        if (item.location != null)
                          Text(
                            item.location!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        if (canExecute &&
                            item.kind == TodayTimelineKind.habitSlot &&
                            item.habitId != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          FilledButton.tonalIcon(
                            onPressed: () =>
                                context.push(AppRoutes.habitCompletion),
                            icon: const Icon(AppIcons.checkCircleOutline),
                            label: const Text('Log habit'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (item.kind != TodayTimelineKind.focusSession &&
                      !(item.kind == TodayTimelineKind.preparation &&
                          item.planId != null) &&
                      !(canExecute && item.kind == TodayTimelineKind.taskBlock))
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        appearance.icon,
                        color: context.visualTokens.textSecondary,
                        size: 18,
                      ),
                    ),
                  if (item.kind == TodayTimelineKind.focusSession)
                    IconButton(
                      tooltip: item.state == 'active'
                          ? 'Open Focus timer'
                          : 'Review Focus session',
                      onPressed: _rowAction(context),
                      icon: const Icon(AppIcons.timerOutlined, size: 20),
                    ),
                  if ((item.kind == TodayTimelineKind.preparation &&
                          item.planId != null) ||
                      (canExecute && item.kind == TodayTimelineKind.taskBlock))
                    Flex(
                      direction:
                          MediaQuery.sizeOf(context).width >= 380 &&
                              MediaQuery.textScalerOf(context).scale(16) < 21
                          ? Axis.horizontal
                          : Axis.vertical,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.kind == TodayTimelineKind.preparation &&
                            item.planId != null)
                          IconButton(
                            tooltip: 'Open plan',
                            onPressed: () =>
                                onOpenPreparationPlan(item.planId!),
                            icon: const Icon(
                              AppIcons.calendarMonthOutlined,
                              size: 20,
                            ),
                          ),
                        if (canExecute &&
                            item.kind == TodayTimelineKind.preparation &&
                            item.blockId != null &&
                            const {
                              'upcoming',
                              'partial',
                              'missed',
                            }.contains(item.state))
                          IconButton(
                            tooltip: 'Start focus',
                            onPressed: () =>
                                onStartPreparationFocus(item.blockId!),
                            icon: const Icon(AppIcons.timerOutlined, size: 20),
                          ),
                        if (canExecute &&
                            item.kind == TodayTimelineKind.taskBlock)
                          IconButton(
                            tooltip: 'Start focus',
                            onPressed: () => context.push(
                              _scheduledFocusRoute(
                                sourceKind: 'planner_task_block',
                                blockId: item.id,
                              ),
                            ),
                            icon: const Icon(AppIcons.timerOutlined, size: 20),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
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
        final planId = item.planId;
        if (!canExecute || item.state == 'completed') {
          return planId == null ? null : () => onOpenPreparationPlan(planId);
        }
        final blockId = item.blockId;
        if (blockId == null ||
            !const {'upcoming', 'partial', 'missed'}.contains(item.state)) {
          return planId == null ? null : () => onOpenPreparationPlan(planId);
        }
        return () => onStartPreparationFocus(blockId);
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
  TodayTimelineKind.preparation => [
    _preparationStateLabel(item.state ?? ''),
    if (item.creditedTrackedMinutes != null && item.plannedMinutes != null)
      '${item.creditedTrackedMinutes}/${item.plannedMinutes} min tracked',
  ].join(' · '),
  TodayTimelineKind.calendarEvent =>
    item.sourceLabel == null
        ? 'Imported calendar event'
        : 'Imported from ${item.sourceLabel}',
  TodayTimelineKind.focusSession => [
    switch (item.state) {
      'active' => 'Active',
      'completed' => 'Completed',
      'abandoned' => 'Abandoned',
      _ => 'Focus',
    },
    if (item.actualMinutes != null) '${item.actualMinutes} min',
  ].join(' · '),
  TodayTimelineKind.taskBlock => '${item.plannedMinutes} min reserved',
  TodayTimelineKind.habitSlot => '${item.plannedMinutes} min reserved',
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
