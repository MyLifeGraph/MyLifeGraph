part of '../pages/blocking_page.dart';

class _UsageBars extends StatelessWidget {
  const _UsageBars({required this.values});
  final List<Map> values;
  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    var maximum = 0;
    var total = 0;
    final days = values
        .map((value) {
          final ms = value['milliseconds'] as int;
          if (ms > maximum) maximum = ms;
          total += ms;
          final date = localizations.formatShortMonthDay(
            DateTime.fromMillisecondsSinceEpoch(value['dateEpochMs'] as int),
          );
          final duration = formatBlockingUsageDuration(ms);
          return (
            ms: ms,
            date: date,
            duration: duration,
            label: '$date · $duration',
          );
        })
        .toList(growable: false);
    final labelsAbove =
        days.length <= 7 &&
        MediaQuery.textScalerOf(context).scale(12) < 18 &&
        days.every((day) => day.duration.length <= 4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            Text('Daily usage', style: Theme.of(context).textTheme.titleMedium),
            Text('Total ${formatBlockingUsageDuration(total)}'),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (days.length > 7)
          Text(
            'Peak ${formatBlockingUsageDuration(maximum)}',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        SizedBox(
          height: 140,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final day in days)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Tooltip(
                      message: day.label,
                      child: Semantics(
                        label: day.label,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (labelsAbove) ...[
                              Text(
                                day.duration,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                            ],
                            SizedBox(
                              height:
                                  (day.ms / (maximum == 0 ? 1 : maximum)).clamp(
                                    .015,
                                    1,
                                  ) *
                                  (labelsAbove ? 116 : 140),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.sm,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (days.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          if (days.length <= 7 && !labelsAbove)
            LayoutBuilder(
              builder: (context, constraints) {
                final largeText =
                    MediaQuery.textScalerOf(context).scale(12) >= 18;
                if (largeText) {
                  return Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final day in days)
                        Text(
                          '${day.date}: ${day.duration}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final day in days)
                      Expanded(
                        child: Text(
                          day.duration,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                  ],
                );
              },
            ),
          if (days.length <= 7 && !labelsAbove)
            const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final day in [
                days.first,
                if (days.length > 2) days[days.length ~/ 2],
                if (days.length > 1) days.last,
              ])
                Flexible(
                  child: Text(
                    day.date,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
