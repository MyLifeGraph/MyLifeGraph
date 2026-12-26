import 'package:flutter/material.dart';

import '../constants/app_radii.dart';
import '../constants/app_spacing.dart';
import '../theme/app_visual_tokens.dart';
import 'text_measure.dart';

/// The caller owns the schedule, including whether a default is permitted.
/// Keep the weekday targets stationary when days are selected or removed.
class AppRepeatChoices extends StatelessWidget {
  const AppRepeatChoices({
    required this.value,
    required this.onChanged,
    required this.days,
    required this.onDayChanged,
    this.groupKey,
    this.keyPrefix,
    super.key,
  });

  final String? value;
  final ValueChanged<String> onChanged;
  final Set<int> days;
  final ValueChanged<int> onDayChanged;
  final Key? groupKey;
  final String? keyPrefix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const choices = [
      ('daily', 'Daily', 'Daily'),
      ('weekdays', 'Selected weekdays', 'Pick days'),
      ('weekly_target', 'Times per week', 'Times/week'),
    ];
    Key? choiceKey(String code) =>
        keyPrefix == null ? null : ValueKey('$keyPrefix-$code');
    final label = theme.textTheme.labelMedium;
    final minSegment =
        singleLineWidth(context, TextSpan(text: 'Times/week', style: label)) +
        20;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Repeat *', style: theme.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          key: groupKey,
          builder: (context, bounds) {
            if (bounds.maxWidth >= minSegment * 3 &&
                !MediaQuery.highContrastOf(context)) {
              final radius = BorderRadius.circular(AppRadii.md);
              return Material(
                color:
                    theme.inputDecorationTheme.fillColor ??
                    theme.colorScheme.surfaceContainer,
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Row(
                    children: [
                      for (final (code, full, short) in choices)
                        Expanded(
                          child: Semantics(
                            label: full,
                            selected: value == code,
                            inMutuallyExclusiveGroup: true,
                            child: TextButton(
                              key: choiceKey(code),
                              onPressed: () => onChanged(code),
                              style: TextButton.styleFrom(
                                textStyle: label,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xs,
                                ),
                                foregroundColor: value == code
                                    ? theme.colorScheme.onPrimaryContainer
                                    : context.visualTokens.textSecondary,
                                backgroundColor: value == code
                                    ? theme.colorScheme.primaryContainer
                                    : null,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.sm,
                                  ),
                                ),
                              ),
                              child: ExcludeSemantics(child: Text(short)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }
            return RadioGroup<String>(
              groupValue: value,
              onChanged: (next) {
                if (next != null) onChanged(next);
              },
              child: Material(
                color: theme.inputDecorationTheme.fillColor,
                borderRadius: BorderRadius.circular(AppRadii.md),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (code, label, _) in choices) ...[
                      if (code != 'daily')
                        const Divider(
                          height: 1,
                          indent: AppSpacing.md,
                          endIndent: AppSpacing.md,
                        ),
                      RadioListTile<String>(
                        key: choiceKey(code),
                        value: code,
                        controlAffinity: ListTileControlAffinity.trailing,
                        contentPadding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.md,
                          end: AppSpacing.xs,
                        ),
                        selected: code == value,
                        title: Text(label, style: theme.textTheme.bodyMedium),
                        visualDensity: const VisualDensity(vertical: -1),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        if (value == 'weekdays') ...[
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, bounds) {
              const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
              final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
              final minimum = (40 * scale).clamp(44.0, double.infinity);
              final columns = [7, 4, 3, 2, 1].firstWhere(
                (count) => count == 1 || bounds.maxWidth >= minimum * count,
              );
              return Wrap(
                runSpacing: AppSpacing.xs,
                children: [
                  for (final (i, label) in names.indexed)
                    SizedBox(
                      width: (bounds.maxWidth / columns).floorToDouble(),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal:
                              (bounds.maxWidth / columns).floorToDouble() >= 48
                              ? AppSpacing.xs / 2
                              : 0,
                        ),
                        child: Semantics(
                          selected: days.contains(i + 1),
                          child: TextButton(
                            onPressed: () => onDayChanged(i + 1),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              padding: EdgeInsets.zero,
                              textStyle: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: days.contains(i + 1)
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                              foregroundColor: days.contains(i + 1)
                                  ? theme.colorScheme.onPrimary
                                  : context.visualTokens.textSecondary,
                              backgroundColor: days.contains(i + 1)
                                  ? theme.colorScheme.primary
                                  : null,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.md,
                                ),
                              ),
                            ),
                            child: Text(label),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}
