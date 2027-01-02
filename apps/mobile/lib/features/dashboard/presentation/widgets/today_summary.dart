import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_motion_tokens.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_info_disclosure.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../domain/entities/dashboard_snapshot.dart';
import 'dashboard_section_widgets.dart';

/// The wide summary lines up with the agenda and activities below it.
class TodayColumns extends StatelessWidget {
  const TodayColumns({
    super.key,
    required this.left,
    required this.right,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final Widget left;
  final Widget right;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: crossAxisAlignment,
    spacing: 52,
    children: [
      Expanded(flex: 27, child: left),
      Expanded(flex: 25, child: right),
    ],
  );
}

class TodaySummary extends StatelessWidget {
  const TodaySummary({
    super.key,
    required this.snapshot,
    this.latestCheckIn,
    this.visibleProgress,
    this.latestCheckInSource,
  });

  final DashboardSnapshot snapshot;
  final AsyncValue<DashboardCheckIn?>? latestCheckIn;
  final TodayProgress? visibleProgress;
  final ProviderListenable<AsyncValue<DashboardCheckIn?>>? latestCheckInSource;

  @override
  Widget build(BuildContext context) {
    final totals = _TodayTotals(snapshot, visibleProgress ?? snapshot.progress);
    Widget readings(AsyncValue<DashboardCheckIn?> value) =>
        _LatestReadings(value: value, localDate: snapshot.localDate);
    final latest = switch (latestCheckInSource) {
      final source? => Consumer(
        builder: (_, ref, _) => readings(ref.watch(source)),
      ),
      null => readings(latestCheckIn ?? AsyncData(snapshot.latestCheckIn)),
    };
    if (useWideTodayLayout(context)) {
      return TodayColumns(
        crossAxisAlignment: CrossAxisAlignment.center,
        left: totals,
        right: AppSurface(
          radius: AppRadii.lg,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: latest,
        ),
      );
    }
    final tiny = MediaQuery.sizeOf(context).width < 360;
    return AppSurface(
      radius: AppRadii.xl,
      padding: EdgeInsets.symmetric(
        horizontal: tiny ? 11 : AppSpacing.md,
        vertical: 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          totals,
          Divider(height: 1, color: context.visualTokens.outlineSoft),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: latest,
          ),
        ],
      ),
    );
  }
}

const _figures = [FontFeature.tabularFigures()];

class _TodayTotals extends StatelessWidget {
  const _TodayTotals(this.snapshot, this.progress);
  final TodayProgress? progress;

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final wide = useWideTodayLayout(context);
    final text = Theme.of(context).textTheme;
    final checkIns = snapshot.sourceStates?.checkIns;
    final days = checkIns?.status == TodaySourceStatus.unavailable
        ? null
        : snapshot.checkIns?.completedDaysStreak;
    final streak = days == null
        ? 'Unavailable'
        : '$days ${days == 1 ? 'day' : 'days'}';
    final progress = this.progress;
    final count = progress == null
        ? 'Progress unavailable'
        : '${progress.completed}/${progress.total} completed';
    final streakStyle = (wide ? text.titleMedium : text.titleSmall)!.copyWith(
      fontFeatures: _figures,
    );
    final countStyle = (wide ? text.headlineSmall : text.titleSmall)!.copyWith(
      fontFeatures: _figures,
      fontSize: wide ? 22 : 14,
      letterSpacing: wide ? -0.6 : -0.15,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The streak disclosure spans the row so the help can use its full
        // width. The progress control keeps its own independent disclosure.
        TodayInfoDisclosure(
          topic: 'Check-in streak',
          description:
              'Both check-ins count as one day. Catch up within 48 hours after the day ends to keep your streak.',
          headerBuilder: (context, _) {
            final run = AppInfoHeading(
              key: const ValueKey('today-info-control-Check-in streak'),
              interactive: true,
              child: Semantics(
                label: 'Check-in streak, $streak',
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Icon(
                      AppIcons.localFireDepartmentOutlined,
                      size: 17,
                      color: context.visualTokens.attention,
                    ),
                    Flexible(child: Text(streak, style: streakStyle)),
                  ],
                ),
              ),
            );
            final completed = TodayInfoDisclosure(
              topic: "Today's progress",
              description:
                  "Includes both check-ins, today's tasks and habits, and confirmed preparation blocks. Skipped habits do not count as completed.",
              headerBuilder: (context, _) => AppInfoHeading(
                key: const ValueKey("today-info-control-Today's progress"),
                interactive: true,
                child: Semantics(
                  label: "Today's progress, $count",
                  excludeSemantics: true,
                  child: _Completion(
                    progress: progress,
                    count: count,
                    style: countStyle,
                  ),
                ),
              ),
            );
            return LayoutBuilder(
              builder: (context, constraints) {
                final labelWidth =
                    _width(context, streak, streakStyle) +
                    _width(context, count, countStyle);
                // Leave room for the flame, gap and a readable meter.
                if (constraints.maxWidth < labelWidth + (wide ? 120 : 82)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [completed, run],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 26,
                  children: [
                    Expanded(child: completed),
                    Padding(
                      padding: EdgeInsets.only(
                        top: wide && progress != null ? 9 : 0,
                      ),
                      child: run,
                    ),
                  ],
                );
              },
            );
          },
        ),
        if (progress == null || days == null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (progress == null)
                  const Text(
                    'At least one counted source could not be verified, so no partial total is shown.',
                  ),
                if (days == null)
                  Text(checkIns?.message ?? 'Check-ins could not be loaded.'),
              ],
            ),
          ),
      ],
    );
  }
}

double _width(BuildContext context, String label, TextStyle style) =>
    TextPainter.computeWidth(
      text: TextSpan(text: label, style: style),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
    ).ceilToDouble();

class _Completion extends StatelessWidget {
  const _Completion({
    required this.progress,
    required this.count,
    required this.style,
  });

  final TodayProgress? progress;
  final String count;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final label = Text(count, style: style);
    final value = progress;
    if (value == null) return label;
    final tokens = context.visualTokens;
    if (useWideTodayLayout(context)) {
      return Row(
        spacing: 9,
        children: [
          SizedBox.square(
            dimension: 62,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.ratio),
              duration: context.motionTokens.emphasisFor(context),
              builder: (context, fraction, _) => CircularProgressIndicator(
                value: fraction,
                padding: const EdgeInsets.all(4),
                strokeWidth: 6,
                strokeAlign: CircularProgressIndicator.strokeAlignCenter,
                strokeCap: StrokeCap.round,
                trackGap: 0,
                color: tokens.success,
                backgroundColor: tokens.outlineSoft,
              ),
            ),
          ),
          Flexible(child: label),
        ],
      );
    }
    final gap = MediaQuery.sizeOf(context).width < 360 ? 8.0 : 14.0;
    final meter = _SegmentMeter(value);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _width(context, count, style) + gap + 20) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [label, meter],
            ),
          );
        }
        return Row(
          spacing: gap,
          children: [
            label,
            Expanded(child: meter),
          ],
        );
      },
    );
  }
}

class _SegmentMeter extends StatelessWidget {
  const _SegmentMeter(this.progress);

  final TodayProgress progress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final radius = BorderRadius.circular(AppRadii.pill);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep the exact count even when an individual segment per item
        // would be narrower than the gaps between segments.
        if (progress.total == 0 || progress.total * 6 > constraints.maxWidth) {
          return LinearProgressIndicator(
            value: progress.ratio,
            minHeight: 5,
            color: tokens.success,
            backgroundColor: tokens.outlineSoft,
            borderRadius: radius,
            stopIndicatorRadius: 0,
            trackGap: 0,
          );
        }
        return Row(
          spacing: 3,
          children: [
            for (var i = 0; i < progress.total; i++)
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    color: i < progress.completed
                        ? tokens.success
                        : tokens.outlineSoft,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LatestReadings extends StatelessWidget {
  const _LatestReadings({required this.value, required this.localDate});

  final AsyncValue<DashboardCheckIn?> value;
  final DateTime? localDate;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget status(String message) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(message, style: text.bodyMedium),
      ),
    );
    return value.when(
      skipLoadingOnRefresh: false,
      loading: () => status('Loading latest check-in…'),
      error: (_, _) => status('Latest check-in unavailable.'),
      data: (checkIn) {
        if (checkIn == null) return status('No saved check-in yet.');
        final metrics = _readings(checkIn, context.visualTokens);
        final date = DateFormat.yMMMd().format(checkIn.entryDate);
        final topic = 'Last check-in ($date)';
        final grid = TodayMetricGrid(metrics: metrics);
        if (metrics.isEmpty ||
            !DateUtils.isSameDay(localDate, checkIn.entryDate)) {
          return Column(
            key: const ValueKey('beat-yesterday'),
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  Text('Last check-in', style: text.titleSmall),
                  Text('($date)', style: text.bodySmall),
                ],
              ),
              if (metrics.isEmpty)
                const Text('No core values saved.')
              else
                grid,
            ],
          );
        }
        return TodayInfoDisclosure(
          key: const ValueKey('beat-yesterday'),
          topic: topic,
          description: topic,
          headerBuilder: (context, _) => AppInfoHeading(
            interactive: true,
            child: Semantics(label: topic, child: grid),
          ),
        );
      },
    );
  }
}

typedef TodayMetric = ({
  String label,
  String value,
  IconData icon,
  Color color,
});

List<TodayMetric> _readings(DashboardCheckIn checkIn, AppVisualTokens tokens) {
  final hours = checkIn.sleepHours;
  return [
    if (checkIn.mood case final mood?)
      (
        label: 'Mood',
        value: '$mood/10',
        icon: AppIcons.moodOutlined,
        color: tokens.success,
      ),
    if (checkIn.energy case final energy?)
      (
        label: 'Energy',
        value: '$energy/10',
        icon: AppIcons.boltOutlined,
        color: tokens.info,
      ),
    if (checkIn.stress case final stress?)
      (
        label: 'Stress',
        value: '$stress/10',
        icon: AppIcons.warningAmberOutlined,
        color: tokens.attention,
      ),
    if (hours != null)
      (
        label: 'Sleep duration',
        value:
            '${hours.toStringAsFixed(hours == hours.roundToDouble() ? 0 : 1)} h',
        icon: AppIcons.bedtimeOutlined,
        color: tokens.dataViolet,
      ),
    if (checkIn.sleepQuality case final quality?)
      (
        label: 'Sleep quality',
        value: '$quality/10',
        icon: AppIcons.nightsStayOutlined,
        color: tokens.info,
      ),
  ];
}

/// Each line shares any spare room after sizing the actual labels and values.
/// Distribute extra metrics across the lines to avoid an isolated last item.
class TodayMetricGrid extends StatelessWidget {
  const TodayMetricGrid({super.key, required this.metrics});

  final List<TodayMetric> metrics;

  @override
  Widget build(BuildContext context) {
    if (metrics.isEmpty) return const SizedBox.shrink();
    final wide = useWideTodayLayout(context);
    final tiny = MediaQuery.sizeOf(context).width < 360;
    final text = Theme.of(context).textTheme;
    final labelStyle = text.labelMedium!.copyWith(
      fontSize: wide
          ? 15
          : tiny
          ? 12
          : 13,
      fontWeight: FontWeight.w500,
      color: context.visualTokens.textSecondary,
    );
    final numberStyle = text.titleLarge!.copyWith(
      fontFeatures: _figures,
      fontSize: wide ? 22 : 17,
      letterSpacing: wide ? -0.55 : -0.4,
    );
    Widget cell(TodayMetric item, {required bool inline}) {
      final label = Row(
        mainAxisSize: MainAxisSize.min,
        spacing: tiny ? 4 : 5,
        children: [
          Icon(item.icon, size: tiny ? 14 : 16, color: item.color),
          Flexible(
            child: Text(
              item.label == 'Sleep duration' ? 'Sleep' : item.label,
              style: labelStyle,
            ),
          ),
        ],
      );
      final value = Text(item.value, style: numberStyle);
      return Semantics(
        label: '${item.label}: ${item.value}',
        excludeSemantics: true,
        child: inline
            ? SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [label, value],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 3,
                children: [label, value],
              ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final cellWidth = scaler.scale(
          wide
              ? 114
              : tiny
              ? 80
              : 90,
        );
        final capacity = (constraints.maxWidth / cellWidth).floor().clamp(
          1,
          metrics.length,
        );
        final rows = (metrics.length / capacity).ceil();
        final children = <Widget>[];
        var start = 0;
        for (var remaining = rows; remaining > 0; remaining--) {
          final count = ((metrics.length - start) / remaining).ceil();
          if (count == 1) {
            children.add(cell(metrics[start], inline: true));
          } else {
            children.add(
              SizedBox(
                width: double.infinity,
                child: Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(),
                  defaultVerticalAlignment: TableCellVerticalAlignment.bottom,
                  border: TableBorder(
                    verticalInside: BorderSide(
                      color: context.visualTokens.outlineSoft,
                    ),
                  ),
                  children: [
                    TableRow(
                      children: [
                        for (var i = 0; i < count; i++)
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: i == 0
                                  ? 0
                                  : wide
                                  ? 24
                                  : tiny
                                  ? 7
                                  : 12,
                              end: i == count - 1
                                  ? 0
                                  : i == 0
                                  ? 16
                                  : 5,
                            ),
                            child: cell(metrics[start + i], inline: false),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }
          start += count;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: children,
        );
      },
    );
  }
}
