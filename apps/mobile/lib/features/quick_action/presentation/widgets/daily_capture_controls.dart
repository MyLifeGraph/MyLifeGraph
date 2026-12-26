import 'package:flutter/material.dart';

import 'package:my_life_graph/core/constants/app_radii.dart';

import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:my_life_graph/core/theme/app_motion_tokens.dart';
import 'package:my_life_graph/core/theme/app_visual_tokens.dart';
import 'package:my_life_graph/core/widgets/app_info_disclosure.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_editor.dart';
import '../../../../core/widgets/app_page.dart';
import 'capture_leave_guard.dart';

/// Non-persisted disclosure for explanatory Daily Capture copy.
///
/// Each instance owns its open state. The description is absent from both the
/// widget and semantics trees while closed, and the control follows the
/// product-wide 44 logical-pixel action-target rule.
class CaptureInfoDisclosure extends StatelessWidget {
  const CaptureInfoDisclosure({
    required this.heading,
    required this.description,
    this.headingStyle,
    this.descriptionStyle,
    super.key,
  });

  final String heading;
  final String description;
  final TextStyle? headingStyle;
  final TextStyle? descriptionStyle;

  @override
  Widget build(BuildContext context) {
    return AppInfoSectionDisclosure(
      heading: heading,
      description: description,
      headingStyle: headingStyle,
      descriptionStyle: descriptionStyle,
      keyPrefix: 'capture-info',
    );
  }
}

class CaptureChoice<T> {
  const CaptureChoice({
    required this.value,
    required this.label,
    this.semanticLabel,
    this.description,
  });

  final T value;
  final String label;
  final String? semanticLabel;
  final String? description;
}

class CaptureChoiceControl<T> extends StatefulWidget {
  const CaptureChoiceControl({
    required this.value,
    required this.choices,
    required this.onChanged,
    this.equalWidthRow = false,
    this.heading,
    this.selectedDetail,
    super.key,
  });

  final T? value;
  final List<CaptureChoice<T>> choices;
  final ValueChanged<T> onChanged;
  final bool equalWidthRow;
  final String? heading;

  /// Inline detail below the selected option in the vertical choice list.
  final Widget? selectedDetail;

  @override
  State<CaptureChoiceControl<T>> createState() =>
      _CaptureChoiceControlState<T>();
}

class _CaptureChoiceControlState<T> extends State<CaptureChoiceControl<T>> {
  bool _detailExpanded = false;

  @override
  void didUpdateWidget(covariant CaptureChoiceControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _detailExpanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final choices = widget.choices;
    final onChanged = widget.onChanged;
    final selectedDetail = widget.selectedDetail;
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    if (widget.equalWidthRow) {
      return Row(
        children: [
          for (var index = 0; index < choices.length; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: _EqualChoiceButton<T>(
                choice: choices[index],
                selected: choices[index].value == widget.value,
                onChanged: onChanged,
              ),
            ),
          ],
        ],
      );
    }
    final heading = widget.heading;
    final help = choices.where((item) => item.description != null).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading != null)
          if (help.isNotEmpty)
            AppInfoDisclosure(
              keyPrefix: 'capture-choice',
              useDialog: true,
              topic: heading,
              description: help
                  .map((item) => '${item.label}\n${item.description}')
                  .join('\n\n'),
              popupContent: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, item) in help.indexed) ...[
                    if (index != 0) const SizedBox(height: AppSpacing.md),
                    Text(
                      item.label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.description!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              headerBuilder: (context, info) => Row(
                children: [
                  Expanded(
                    child: Text(heading, style: theme.textTheme.titleMedium),
                  ),
                  info,
                ],
              ),
            )
          else
            Text(heading, style: theme.textTheme.titleMedium),
        for (final (index, choice) in choices.indexed) ...[
          if (index != 0) const SizedBox(height: AppSpacing.sm),
          _sourceRow(context, choice, selectedDetail),
        ],
      ],
    );
  }

  Widget _sourceRow(
    BuildContext context,
    CaptureChoice<T> choice,
    Widget? detail,
  ) {
    final tokens = context.visualTokens;
    final selected = widget.value == choice.value;
    final canExpand = selected && detail != null;
    final expanded = canExpand && _detailExpanded;
    final selectedFill = Color.alphaBlend(
      tokens.brand.withValues(alpha: .14),
      tokens.surface,
    );
    void activate() {
      AppHaptics.selection(context);
      if (canExpand) {
        setState(() => _detailExpanded = !_detailExpanded);
      } else {
        widget.onChanged(choice.value);
      }
    }

    final header = Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: choice.semanticLabel ?? choice.label,
      expanded: canExpand ? expanded : null,
      hint: canExpand
          ? (expanded ? 'Hide optional details' : 'Add optional details')
          : choice.description,
      onTap: activate,
      excludeSemantics: true,
      child: TextButton(
        key: ValueKey('capture-choice-row-${choice.value}'),
        onPressed: activate,
        style:
            TextButton.styleFrom(
              foregroundColor: selected ? tokens.brand : tokens.textPrimary,
              backgroundColor: selected ? selectedFill : Colors.transparent,
              overlayColor: tokens.textPrimary,
              textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
              alignment: AlignmentDirectional.centerStart,
              shape: const RoundedRectangleBorder(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              minimumSize: const Size.fromHeight(48),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ).copyWith(
              side: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? BorderSide(width: 2, color: tokens.focus)
                    : BorderSide.none,
              ),
            ),
        child: Row(
          children: [
            if (canExpand) ...[
              Icon(AppIcons.check, size: 16, color: tokens.brand),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(child: Text(choice.label)),
            if (selected && !canExpand) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(AppIcons.check, size: 18, color: tokens.brand),
            ],
            if (canExpand) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(
                expanded ? AppIcons.expandLess : AppIcons.expandMore,
                size: 18,
                color: tokens.textPrimary,
              ),
            ],
          ],
        ),
      ),
    );
    final row = Material(
      key: ValueKey('capture-choice-card-${choice.value}'),
      color: tokens.surface.withValues(alpha: .52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(color: tokens.outlineSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (choice.description != null)
            Tooltip(
              message: choice.description!,
              excludeFromSemantics: true,
              triggerMode: TooltipTriggerMode.manual,
              waitDuration: const Duration(milliseconds: 600),
              child: header,
            )
          else
            header,
          if (expanded)
            DecoratedBox(
              decoration: BoxDecoration(color: tokens.surfaceSubtle),
              child: detail,
            ),
        ],
      ),
    );
    if (detail == null || MediaQuery.disableAnimationsOf(context)) return row;
    return AnimatedSize(
      duration: context.motionTokens.stateFor(context),
      curve: context.motionTokens.curve,
      alignment: Alignment.topCenter,
      child: row,
    );
  }
}

class _EqualChoiceButton<T> extends StatelessWidget {
  const _EqualChoiceButton({
    required this.choice,
    required this.selected,
    required this.onChanged,
  });

  final CaptureChoice<T> choice;
  final bool selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        label: choice.semanticLabel ?? choice.label,
        child: ChoiceChip(
          selected: selected,
          showCheckmark: false,
          onSelected: (_) {
            AppHaptics.selection(context);
            onChanged(choice.value);
          },
          label: ExcludeSemantics(
            child: SizedBox(
              width: double.infinity,
              child: Text(
                choice.label,
                textAlign: TextAlign.center,
                softWrap: true,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.md,
          ),
        ),
      ),
    );
  }
}

class CaptureRatingControl extends StatelessWidget {
  const CaptureRatingControl({
    required this.value,
    required this.semanticPrefix,
    required this.onChanged,
    this.label,
    this.explanation,
    super.key,
  });

  final int? value;
  final String semanticPrefix;
  final ValueChanged<int> onChanged;
  final String? label;
  final String? explanation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valueLabel = value == null ? '—' : '$value / 10';
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final score = Text(
      valueLabel,
      style: theme.textTheme.titleMedium?.copyWith(
        color: value == null
            ? context.visualTokens.textSecondary
            : context.visualTokens.brand,
      ),
    );
    Widget heading([Widget? info]) => LayoutBuilder(
      builder: (context, bounds) {
        final stack = bounds.maxWidth < 220 * scale;
        return Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (label != null)
                    Text(label!, style: theme.textTheme.titleMedium),
                  if (stack) score,
                ],
              ),
            ),
            if (info != null) info,
            if (!stack) ...[const SizedBox(width: AppSpacing.sm), score],
          ],
        );
      },
    );
    return Column(
      children: [
        if (explanation != null && label != null)
          AppInfoDisclosure(
            keyPrefix: 'capture-info',
            topic: label!,
            description: explanation!,
            headerBuilder: (_, button) => heading(button),
          )
        else
          heading(),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final buttonSize = (27 * scale).clamp(44.0, double.infinity);
            final width = constraints.maxWidth;
            final columns = [
              10,
              5,
              2,
              1,
            ].firstWhere((n) => n == 1 || width >= n * buttonSize);
            final rows = 10 ~/ columns;
            return Material(
              borderRadius: BorderRadius.circular(AppRadii.md),
              clipBehavior: Clip.antiAlias,
              color: context.visualTokens.textPrimary.withValues(alpha: .055),
              child: Column(
                children: [
                  for (var row = 0; row < rows; row++) ...[
                    if (row > 0)
                      const Divider(
                        height: 1,
                        indent: AppSpacing.sm,
                        endIndent: AppSpacing.sm,
                      ),
                    Row(
                      children: [
                        for (var i = 1; i <= columns; i++)
                          Expanded(
                            child: _ratingButton(
                              context,
                              row * columns + i,
                              buttonSize,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _ratingButton(BuildContext context, int rating, double height) {
    final selected = rating == value;
    final highContrast = MediaQuery.highContrastOf(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.md),
    );
    final tokens = context.visualTokens;
    void choose() {
      if (!selected) AppHaptics.selection(context);
      onChanged(rating);
    }

    return Semantics(
      button: true,
      selected: selected,
      label: '$semanticPrefix $rating of 10',
      onTap: choose,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: selected
              ? FilledButton(
                  onPressed: choose,
                  style:
                      FilledButton.styleFrom(
                        shape: shape,
                        minimumSize: const Size.square(44),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ).copyWith(
                        // The default primary-button lens is pill-shaped. These
                        // cells keep their own rounded rectangle in both states.
                        backgroundBuilder: (_, _, child) =>
                            child ?? const SizedBox.shrink(),
                      ),
                  child: Text('$rating'),
                )
              : OutlinedButton(
                  onPressed: choose,
                  style:
                      OutlinedButton.styleFrom(
                        shape: shape,
                        backgroundColor: Colors.transparent,
                        overlayColor: tokens.textPrimary,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        minimumSize: const Size.square(44),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ).copyWith(
                        // Hover/focus must not resemble a second selected rating.
                        side: WidgetStateProperty.resolveWith(
                          (states) => BorderSide(
                            color: states.contains(WidgetState.focused)
                                ? tokens.focus
                                : highContrast
                                ? tokens.outlineSoft
                                : Colors.transparent,
                            width: states.contains(WidgetState.focused) ? 2 : 1,
                          ),
                        ),
                      ),
                  child: Text('$rating'),
                ),
        ),
      ),
    );
  }
}

class CaptureClockControl extends StatelessWidget {
  const CaptureClockControl({
    required this.label,
    required this.semanticLabel,
    required this.value,
    required this.onChanged,
    this.fallback = const TimeOfDay(hour: 23, minute: 0),
    this.quickValues = const [],
    this.quickAdjust = false,
    super.key,
  });

  final String label;
  final String semanticLabel;
  final String? value;
  final ValueChanged<String> onChanged;
  final TimeOfDay fallback;
  final List<String> quickValues;
  final bool quickAdjust;

  void _adjust(TimeOfDay time, int minutes) {
    final clock = (time.hour * 60 + time.minute + minutes) % (24 * 60);
    onChanged(
      '${(clock ~/ 60).toString().padLeft(2, '0')}:'
      '${(clock % 60).toString().padLeft(2, '0')}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parseTimeOfDay(value);
    final timeText = Text(
      value ?? '—',
      style: Theme.of(context).textTheme.titleMedium,
    );
    final clockButton = Semantics(
      button: true,
      label: semanticLabel,
      value: value ?? '—',
      child: OutlinedButton(
        onPressed: () async {
          final selected = await showTimePicker(
            context: context,
            initialTime: parsed ?? fallback,
            helpText: label,
          );
          if (selected == null) {
            return;
          }
          onChanged(
            '${selected.hour.toString().padLeft(2, '0')}:'
            '${selected.minute.toString().padLeft(2, '0')}',
          );
        },
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: context.visualTokens.outlineSoft),
          minimumSize: const Size.fromHeight(48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          alignment: Alignment.centerLeft,
        ),
        child: Row(
          children: [
            if (!quickAdjust) ...[
              const Icon(AppIcons.schedule),
              const SizedBox(width: AppSpacing.sm),
            ],
            if (!quickAdjust) Expanded(child: Text(label)),
            if (quickAdjust) Flexible(child: timeText) else timeText,
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (quickAdjust) ...[
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          LayoutBuilder(
            builder: (context, bounds) {
              final shortcuts = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: '$label 15 minutes earlier',
                    onPressed: parsed == null
                        ? null
                        : () => _adjust(parsed, -15),
                    icon: const Icon(AppIcons.removeCircleOutline),
                  ),
                  Text('15m', style: Theme.of(context).textTheme.labelSmall),
                  IconButton(
                    tooltip: '$label 15 minutes later',
                    onPressed: parsed == null
                        ? null
                        : () => _adjust(parsed, 15),
                    icon: const Icon(AppIcons.add),
                  ),
                ],
              );
              if (bounds.maxWidth <
                  144 + MediaQuery.textScalerOf(context).scale(90)) {
                return Column(children: [clockButton, shortcuts]);
              }
              return Row(
                children: [
                  Expanded(child: clockButton),
                  const SizedBox(width: AppSpacing.xs),
                  shortcuts,
                ],
              );
            },
          ),
        ] else
          clockButton,
        if (quickValues.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: quickValues.map((quickValue) {
              assert(_parseTimeOfDay(quickValue) != null);
              return Semantics(
                button: true,
                selected: value == quickValue,
                label: '$semanticLabel preset $quickValue',
                onTap: () => onChanged(quickValue),
                child: ExcludeSemantics(
                  child: OutlinedButton(
                    onPressed: () => onChanged(quickValue),
                    child: Text(quickValue),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}

class CaptureSleepTargetControl extends StatelessWidget {
  const CaptureSleepTargetControl({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = value ?? 480;
    return Column(
      children: [
        Text(
          formatCaptureMinutes(selected),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          label: 'Sleep target',
          value: formatCaptureMinutes(selected),
          child: Slider(
            value: selected.toDouble(),
            min: 300,
            max: 720,
            divisions: 28,
            semanticFormatterCallback: (next) =>
                formatCaptureMinutes(next.round()),
            onChanged: (next) => onChanged((next / 15).round() * 15),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: const [360, 420, 480, 540].map((minutes) {
            return Semantics(
              button: true,
              selected: selected == minutes,
              label: 'sleep target ${formatCaptureMinutes(minutes)}',
              child: ExcludeSemantics(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: selected == minutes
                        ? Theme.of(context).colorScheme.primaryContainer
                        : null,
                    foregroundColor: selected == minutes
                        ? Theme.of(context).colorScheme.onPrimaryContainer
                        : null,
                    side: BorderSide(
                      color: selected == minutes
                          ? context.visualTokens.brand
                          : context.visualTokens.outlineSoft,
                    ),
                  ),
                  onPressed: () => onChanged(minutes),
                  child: Text(formatCaptureMinutes(minutes)),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

String formatCaptureMinutes(int minutes) {
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  if (remainder == 0) {
    return '$hours h';
  }
  return '$hours h ${remainder.toString().padLeft(2, '0')} min';
}

TimeOfDay? _parseTimeOfDay(String? value) {
  if (value == null ||
      !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(value)) {
    return null;
  }
  final parts = value.split(':');
  return TimeOfDay(hour: int.parse(parts.first), minute: int.parse(parts.last));
}

class CaptureFlowScaffold extends StatelessWidget {
  const CaptureFlowScaffold({
    required this.eyebrow,
    required this.title,
    this.subtitle,
    required this.progress,
    required this.child,
    required this.canGoBack,
    required this.canContinue,
    required this.isLastStep,
    required this.isLoading,
    required this.isSaving,
    required this.saveLabel,
    required this.onClose,
    required this.onBack,
    required this.onNext,
    this.hasUnsavedChanges = false,
    this.statusMessage,
    this.errorMessage,
    this.loadErrorMessage,
    this.onRetryLoad,
    this.secondaryLoadActionLabel,
    this.onSecondaryLoadAction,
    super.key,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final double progress;
  final Widget child;
  final bool canGoBack;
  final bool canContinue;
  final bool isLastStep;
  final bool isLoading;
  final bool isSaving;
  final String saveLabel;
  final String? statusMessage;
  final String? errorMessage;
  final String? loadErrorMessage;
  final VoidCallback? onRetryLoad;
  final String? secondaryLoadActionLabel;
  final VoidCallback? onSecondaryLoadAction;
  final VoidCallback onClose;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final bool hasUnsavedChanges;

  @override
  Widget build(BuildContext context) {
    return CaptureLeaveGuard(
      dirty: hasUnsavedChanges,
      saving: isSaving,
      onLeave: onClose,
      builder: (requestClose) => Scaffold(
        body: AppPageBackdrop(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, bounds) {
                final compact = bounds.maxWidth < 600;
                final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                final inset = compact ? AppSpacing.md : AppSpacing.lg;
                // Keep one scrollable form mounted across keyboard, viewport
                // and text size changes. Do not pin actions over a short form.
                final pin = bounds.maxHeight >= 480 && scale <= 1.35;
                final footer = _actions(inset);
                // Anchor the form to the viewport, not its changing height,
                // so revealing a detail never moves the row that opened it.
                final margin = bounds.maxHeight < 400
                    ? AppSpacing.sm
                    : AppSpacing.md;
                final extraTop = compact
                    ? 0.0
                    : ((bounds.maxHeight - 840) / 2).clamp(0.0, 96.0);
                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 652),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        margin,
                        margin + extraTop,
                        margin,
                        margin,
                      ),
                      child: AppCard(
                        padding: EdgeInsets.zero,
                        child: AppEditorViewport(
                          key: ValueKey(eyebrow),
                          pinFooter: pin,
                          footer: footer,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _heading(context, requestClose, inset),
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  inset,
                                  AppSpacing.xs,
                                  inset,
                                  AppSpacing.md,
                                ),
                                child: isLoading
                                    ? const Center(
                                        child: CircularProgressIndicator(),
                                      )
                                    : Semantics(
                                        blockUserActions: isSaving,
                                        child: ExcludeFocus(
                                          excluding: isSaving,
                                          child: AbsorbPointer(
                                            absorbing: isSaving,
                                            child: AppEditorFields(
                                              child: child,
                                            ),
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
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(
    BuildContext context,
    VoidCallback requestClose,
    double inset,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, AppSpacing.sm, inset, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                key: const ValueKey('capture-flow-back'),
                tooltip: 'Back',
                onPressed: isSaving
                    ? null
                    : canGoBack
                    ? onBack
                    : requestClose,
                icon: const Icon(AppIcons.arrowBack),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  eyebrow,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: context.visualTokens.brand,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: MediaQuery.textScalerOf(context).scale(16) > 20
                    ? 40
                    : 72,
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: context.visualTokens.outlineSoft,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  semanticsLabel: 'Check-in progress',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.headlineSmall),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(subtitle!, style: theme.textTheme.bodyMedium),
          ],
          if (statusMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            CaptureInlineMessage(message: statusMessage!, isError: false),
          ],
          if (errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            CaptureInlineMessage(message: errorMessage!, isError: true),
          ],
          if (loadErrorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            CaptureInlineMessage(message: loadErrorMessage!, isError: true),
            const SizedBox(height: AppSpacing.sm),
            OverflowBar(
              alignment:
                  onRetryLoad != null &&
                      secondaryLoadActionLabel != null &&
                      onSecondaryLoadAction != null
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: AppSpacing.sm,
              overflowSpacing: AppSpacing.sm,
              children: [
                if (onRetryLoad != null)
                  OutlinedButton.icon(
                    onPressed: isLoading ? null : onRetryLoad,
                    icon: const Icon(AppIcons.refresh),
                    label: const Text('Retry load'),
                  ),
                if (secondaryLoadActionLabel != null &&
                    onSecondaryLoadAction != null)
                  TextButton(
                    onPressed: isLoading ? null : onSecondaryLoadAction,
                    child: Text(secondaryLoadActionLabel!),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _actions(double inset) {
    final next = FilledButton.icon(
      onPressed: isLoading || isSaving || !canContinue ? null : onNext,
      iconAlignment: IconAlignment.end,
      icon: isSaving
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(isLastStep ? AppIcons.check : AppIcons.arrowForward),
      label: Text(
        isSaving
            ? 'Saving...'
            : isLastStep
            ? saveLabel
            : 'Next',
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: inset, vertical: 12),
          child: canGoBack || isLastStep
              ? AppEditorActions(
                  secondary: OutlinedButton.icon(
                    onPressed: !isLoading && !isSaving && canGoBack
                        ? onBack
                        : null,
                    icon: const Icon(AppIcons.arrowBack),
                    label: const Text('Back'),
                  ),
                  primary: next,
                )
              : next,
        ),
      ],
    );
  }
}

class CaptureInlineMessage extends StatelessWidget {
  const CaptureInlineMessage({
    required this.message,
    required this.isError,
    super.key,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          isError ? AppIcons.errorOutline : AppIcons.checkCircleOutline,
          color: color,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
