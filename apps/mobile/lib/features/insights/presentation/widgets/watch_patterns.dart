part of '../pages/insights_page.dart';

class _WatchPatterns extends StatelessWidget {
  const _WatchPatterns({
    required this.days,
    required this.rows,
    required this.showBars,
  });
  final int days;
  final List<WatchAssociation> rows;
  final bool showBars;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final colors = context.visualTokens;
    return _InsightsPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Icon(AppIcons.watch, size: 26, color: colors.info),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Watch patterns', style: theme.titleLarge),
                    Text(
                      'Last $days full days · associations, not causes',
                      style: theme.bodySmall,
                    ),
                  ],
                ),
              ),
              Tooltip(
                triggerMode: TooltipTriggerMode.tap,
                message:
                    'Positive values move together. Negative values move in opposite directions. Closer to ±1 means a stronger association. Days count paired observations.',
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Icon(
                    AppIcons.infoOutline,
                    size: 19,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final item in rows) ...[
            if (item != rows.first)
              Divider(
                height: AppSpacing.lg,
                thickness: 1,
                color: colors.outlineSoft,
              ),
            _WatchRow(item, showBars: showBars),
          ],
        ],
      ),
    );
  }
}

class _WatchRow extends StatelessWidget {
  const _WatchRow(this.item, {required this.showBars});
  final WatchAssociation item;
  final bool showBars;

  @override
  Widget build(BuildContext context) {
    final colors = context.visualTokens;
    final theme = Theme.of(context).textTheme;
    final (label, icon, tint) = switch (item.label) {
      'Steps & mood' => (
        item.label,
        AppIcons.footprints,
        AppFeaturePalette.steps,
      ),
      'Resting heart rate & energy' => (
        'Resting HR & energy',
        AppIcons.heartbeat,
        AppFeaturePalette.heart,
      ),
      'Steps & next night’s sleep quality' => (
        item.label,
        AppIcons.bedtimeOutlined,
        AppFeaturePalette.sleep,
      ),
      'Daily sleep & rated study progress' => (
        'Sleep & study progress',
        AppIcons.schoolOutlined,
        AppFeaturePalette.resting,
      ),
      _ => (item.label, AppIcons.watch, colors.info),
    };
    final magnitude = item.r.abs().toStringAsFixed(2);
    final neutral = magnitude == '0.00';
    final sign = neutral
        ? ''
        : item.r < 0
        ? '−'
        : '+';
    final status =
        '${item.consistent ? "Consistent" : "Exploratory"} · ${item.count} days';
    final value = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!neutral)
          Transform.rotate(
            angle: item.r < 0 ? math.pi / 4 : -math.pi / 4,
            child: Icon(AppIcons.arrowForward, size: 16, color: colors.info),
          ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '$sign$magnitude',
          style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
    return Semantics(
      label: '${item.label}, $status, correlation $sign$magnitude',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Icon(icon, size: 25, color: tint),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stack =
                        constraints.maxWidth <
                        MediaQuery.textScalerOf(context).scale(220);
                    final description = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: theme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              item.consistent
                                  ? AppIcons.checkCircle
                                  : AppIcons.infoOutline,
                              size: 15,
                              color: item.consistent
                                  ? colors.success
                                  : colors.attention,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(status, style: theme.bodySmall),
                            ),
                          ],
                        ),
                      ],
                    );
                    if (stack) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [description, value],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: description),
                        const SizedBox(width: AppSpacing.sm),
                        value,
                      ],
                    );
                  },
                ),
                if (showBars) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _WatchBar(item.r, key: ValueKey('watch-bar-${item.label}')),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WatchBar extends StatelessWidget {
  const _WatchBar(this.r, {super.key});
  final double r;

  @override
  Widget build(BuildContext context) {
    final colors = context.visualTokens;
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height: 3,
          decoration: BoxDecoration(
            color: colors.outlineSoft,
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
        ),
        Row(
          textDirection: TextDirection.ltr,
          children: [
            for (final left in [true, false])
              Expanded(
                child: FractionallySizedBox(
                  alignment: left
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  widthFactor: left == (r < 0) ? r.abs() : 0,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: colors.info,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(
          width: 1,
          height: 8,
          child: ColoredBox(color: colors.textSecondary),
        ),
      ],
    );
  }
}
