import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../constants/app_radii.dart';
import '../constants/app_spacing.dart';
import '../theme/app_category_visuals.dart';
import '../theme/app_icons.dart';
import '../theme/app_liquid_glass.dart';
import '../theme/app_visual_tokens.dart';
import 'app_card.dart';

// Only the narrow time marker carries category colour on glass.
Color scheduleAccent(BuildContext context, AppCategory category) {
  final tokens = context.visualTokens;
  if (!AppLiquidGlass.violetOf(context)) {
    return category.visual(context).foreground;
  }
  return switch (category) {
    AppCategory.task => tokens.success,
    AppCategory.habit => tokens.dataBlue,
    AppCategory.setup => tokens.info,
    AppCategory.fixedCommitment => tokens.attention,
    AppCategory.preparation || AppCategory.focus => tokens.dataViolet,
    _ => category.visual(context).foreground,
  };
}

class ScheduleAccent extends StatelessWidget {
  const ScheduleAccent(this.category, {super.key});
  final AppCategory category;
  @override
  Widget build(BuildContext context) => Container(
    width: 3,
    height: 42,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      color: scheduleAccent(context, category),
    ),
  );
}

/// Time ranges share an aligned clock column in Today and both Planner layouts.
class ScheduleTimeLabel extends StatelessWidget {
  const ScheduleTimeLabel(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) {
    final parts = label.split('–');
    final theme = Theme.of(context).textTheme;
    return SizedBox(
      width: MediaQuery.textScalerOf(context).scale(52).clamp(52, 86),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(parts.first, style: theme.labelLarge, textAlign: TextAlign.end),
          if (parts.length > 1)
            Text(
              parts.skip(1).join('–'),
              style: theme.bodySmall?.copyWith(
                color: context.visualTokens.textSecondary,
              ),
              textAlign: TextAlign.end,
            ),
        ],
      ),
    );
  }
}

enum AppScheduleItemStatus { notApplicable, open, completed, fullyRated }

class AppScheduleDayItem {
  const AppScheduleDayItem({
    required this.id,
    required this.title,
    required this.detail,
    required this.category,
    required this.actionable,
    this.icon,
    this.status,
    this.payload,
  });

  final String id;
  final String title;
  final String detail;
  final AppCategory category;
  final bool actionable;
  final IconData? icon;
  final AppScheduleItemStatus? status;
  final Object? payload;
}

class AppScheduleDayCard extends StatelessWidget {
  const AppScheduleDayCard({
    super.key,
    required this.localDate,
    required this.items,
    required this.emptyLabel,
    required this.onItemTap,
    this.showDate = true,
    this.timelineStyle = false,
  });

  final DateTime localDate;
  final List<AppScheduleDayItem> items;
  final String emptyLabel;
  final ValueChanged<AppScheduleDayItem> onItemTap;
  final bool showDate;

  /// Planner-only presentation; default Today cards retain their current style.
  final bool timelineStyle;

  @override
  Widget build(BuildContext context) {
    if (timelineStyle && showDate && items.isEmpty) {
      final date = DateFormat('EEEE, MMM d').format(localDate);
      final theme = Theme.of(context);
      return Semantics(
        label: '$date. $emptyLabel',
        excludeSemantics: true,
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text(date, style: theme.textTheme.bodyMedium),
                Text(
                  'No events',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showDate) ...[
            Text(
              DateFormat('EEEE, MMM d').format(localDate),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (items.isEmpty)
            Text(emptyLabel)
          else
            for (final item in items) ...[
              if (timelineStyle &&
                  item != items.first &&
                  AppLiquidGlass.violetOf(context))
                const Divider(height: 1),
              _ScheduleItemRow(
                item: item,
                timelineStyle: timelineStyle,
                onTap: () => onItemTap(item),
              ),
            ],
        ],
      ),
    );
  }
}

class _ScheduleItemRow extends StatefulWidget {
  const _ScheduleItemRow({
    required this.item,
    required this.onTap,
    this.timelineStyle = false,
  });

  final AppScheduleDayItem item;
  final VoidCallback onTap;
  final bool timelineStyle;

  @override
  State<_ScheduleItemRow> createState() => _ScheduleItemRowState();
}

class _ScheduleItemRowState extends State<_ScheduleItemRow> {
  final FocusNode _focusNode = FocusNode();
  bool _showFocusHighlight = false;

  @override
  void didUpdateWidget(_ScheduleItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.actionable && !widget.item.actionable) {
      _focusNode.unfocus();
      _showFocusHighlight = false;
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final appearance = item.category.visual(context);
    final timeline = widget.timelineStyle;
    final tokens = context.visualTokens;
    final glass = Theme.of(context).extension<AppLiquidGlass>() != null;
    final largeTimeline =
        timeline && MediaQuery.textScalerOf(context).scale(16) >= 24;
    final splitTime =
        timeline && glass && !largeTimeline && item.detail.length < 25;
    final action = item.actionable ? _activate : null;
    final statusLabel = item.status == null ? null : _statusLabel(item.status!);
    final semanticsLabel =
        '${[item.title, item.detail, appearance.label, if (statusLabel != null) statusLabel].join('. ')}.';
    return Container(
      key: ValueKey('schedule-day-item-${item.id}'),
      margin: timeline && glass
          ? null
          : const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: timeline && !glass ? const EdgeInsets.only(left: 3) : null,
      decoration: timeline && !glass
          ? BoxDecoration(
              color: appearance.foreground,
              borderRadius: BorderRadius.circular(AppRadii.sm),
            )
          : null,
      child: Material(
        key: ValueKey('schedule-day-item-material-${item.id}'),
        color: timeline
            ? glass
                  ? Colors.transparent
                  : tokens.surfaceRaised
            : appearance.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          side: BorderSide(
            color: _showFocusHighlight
                ? context.visualTokens.focus
                : timeline
                ? (glass ? Colors.transparent : tokens.outlineSoft)
                : appearance.foreground.withValues(alpha: 0.34),
            width: _showFocusHighlight ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          key: ValueKey('schedule-day-item-semantics-${item.id}'),
          container: true,
          button: action != null,
          label: semanticsLabel,
          onTap: action,
          excludeSemantics: true,
          child: FocusableActionDetector(
            focusNode: _focusNode,
            enabled: action != null,
            descendantsAreFocusable: false,
            descendantsAreTraversable: false,
            includeFocusSemantics: false,
            mouseCursor: action == null
                ? MouseCursor.defer
                : SystemMouseCursors.click,
            onShowFocusHighlight: _handleFocusHighlight,
            actions: action == null
                ? null
                : <Type, Action<Intent>>{
                    ActivateIntent: CallbackAction<ActivateIntent>(
                      onInvoke: (_) {
                        _activate();
                        return null;
                      },
                    ),
                  },
            child: InkWell(
              onTap: action,
              canRequestFocus: false,
              excludeFromSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: timeline && glass ? 2 : AppSpacing.sm,
                    vertical: timeline && glass
                        ? 12
                        : timeline
                        ? 10
                        : AppSpacing.sm,
                  ),
                  child: largeTimeline
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  item.icon ?? appearance.icon,
                                  size: 22,
                                  color: appearance.foreground,
                                ),
                                const Spacer(),
                                if (action != null)
                                  Icon(
                                    AppIcons.chevronRight,
                                    color: appearance.foreground,
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              item.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              item.detail,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              appearance.label,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: tokens.textSecondary),
                            ),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (splitTime) ...[
                              ScheduleTimeLabel(item.detail),
                              const SizedBox(width: 12),
                            ],
                            if (timeline && glass)
                              ScheduleAccent(item.category),
                            if (item.status case final status?) ...[
                              _ScheduleStatusBox(
                                itemId: item.id,
                                status: status,
                                completedColor: appearance.foreground,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                            ],
                            if (!timeline)
                              Icon(
                                item.icon ?? appearance.icon,
                                size: 22,
                                color: appearance.foreground,
                              ),
                            SizedBox(
                              width: timeline && glass ? 12 : AppSpacing.sm,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: timeline
                                              ? tokens.textPrimary
                                              : appearance.foreground,
                                        ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    splitTime
                                        ? appearance.label
                                        : '${item.detail} · ${appearance.label}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: timeline
                                              ? tokens.textSecondary
                                              : appearance.foreground,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            if (timeline && (glass || action == null)) ...[
                              const SizedBox(width: 8),
                              Icon(
                                appearance.icon,
                                size: 19,
                                color: tokens.textSecondary,
                              ),
                            ],
                            if (action != null && !(timeline && glass)) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Icon(
                                AppIcons.chevronRight,
                                color: appearance.foreground,
                              ),
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _activate() {
    if (widget.item.actionable) widget.onTap();
  }

  void _handleFocusHighlight(bool value) {
    if (mounted && value != _showFocusHighlight) {
      setState(() => _showFocusHighlight = value);
    }
  }
}

class _ScheduleStatusBox extends StatelessWidget {
  const _ScheduleStatusBox({
    required this.itemId,
    required this.status,
    required this.completedColor,
  });

  final String itemId;
  final AppScheduleItemStatus status;
  final Color completedColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final checked =
        status == AppScheduleItemStatus.completed ||
        status == AppScheduleItemStatus.fullyRated;
    final checkColor = status == AppScheduleItemStatus.fullyRated
        ? completedColor
        : colors.onSurfaceVariant;
    return ExcludeSemantics(
      key: ValueKey('schedule-status-$itemId'),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: status == AppScheduleItemStatus.fullyRated
              ? completedColor.withValues(alpha: 0.13)
              : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: checked
            ? Icon(AppIcons.check, size: 19, color: checkColor)
            : null,
      ),
    );
  }
}

String _statusLabel(AppScheduleItemStatus status) => switch (status) {
  AppScheduleItemStatus.notApplicable => 'Completion status not applicable',
  AppScheduleItemStatus.open => 'Not completed',
  AppScheduleItemStatus.completed => 'Completed',
  AppScheduleItemStatus.fullyRated => 'Completed and fully rated',
};
