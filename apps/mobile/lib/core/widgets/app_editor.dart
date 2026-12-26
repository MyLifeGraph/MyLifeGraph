import 'package:flutter/material.dart';

import '../constants/app_radii.dart';
import '../constants/app_spacing.dart';
import '../theme/app_icons.dart';
import '../theme/app_visual_tokens.dart';
import '../theme/app_motion_tokens.dart';

/// Quiet borders for related fields. Keep the theme's error, focused and
/// high-contrast states intact, including in menus opened from the editor.
class AppEditorFields extends StatelessWidget {
  const AppEditorFields({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (MediaQuery.highContrastOf(context)) return child;
    final tokens = context.visualTokens;
    final edge = BorderRadius.circular(AppRadii.md);
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          enabledBorder: OutlineInputBorder(
            borderRadius: edge,
            borderSide: BorderSide(color: tokens.outlineSoft),
          ),
          fillColor: Color.alphaBlend(
            tokens.textPrimary.withValues(alpha: .045),
            theme.colorScheme.surface,
          ),
          prefixIconColor: tokens.textSecondary,
        ),
      ),
      child: child,
    );
  }
}

/// Keep optional text out of the way until requested. A loaded value is
/// always editable immediately. The parent owns the text across step changes.
class AppOptionalTextField extends StatefulWidget {
  const AppOptionalTextField({
    required this.label,
    required this.controller,
    required this.maxLength,
    this.fieldKey,
    this.maxLines = 1,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final int maxLines;
  final Key? fieldKey;

  @override
  State<AppOptionalTextField> createState() => _AppOptionalTextFieldState();
}

class _AppOptionalTextFieldState extends State<AppOptionalTextField> {
  bool _requested = false;

  @override
  Widget build(BuildContext context) {
    if (!_requested && widget.controller.text.isEmpty) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: () => setState(() => _requested = true),
          icon: const Icon(AppIcons.add, size: 18),
          label: Text('Add ${widget.label.toLowerCase()}'),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.primary,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: TextField(
        key: widget.fieldKey,
        controller: widget.controller,
        autofocus: _requested,
        minLines: 1,
        maxLines: widget.maxLines,
        maxLength: widget.maxLength,
        decoration: InputDecoration(
          labelText: '${widget.label} (optional)',
          counterText: '',
        ),
      ),
    );
  }
}

/// Show only the current decision. The owner retains the draft and controls
/// the step, so revisiting a step never implies a save.
class AppEditorProgress extends StatelessWidget {
  const AppEditorProgress({required this.step, required this.count, super.key})
    : assert(step >= 0 && step < count);

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      label: 'Step ${step + 1} of $count',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int index = 0; index < count; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacing.xs),
            AnimatedContainer(
              duration: context.motionTokens.selectionFor(context),
              width: 22,
              height: 3,
              decoration: BoxDecoration(
                color: index <= step
                    ? colors.primary
                    : context.visualTokens.outlineSoft,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Fade in just the new step. There is only one active field tree, including
/// while the keyboard appears or TalkBack moves to a different step.
class AppEditorStep extends StatelessWidget {
  const AppEditorStep({required this.step, required this.child, super.key});

  final Object step;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(step),
    tween: Tween(begin: 0.0, end: 1.0),
    duration: context.motionTokens.stateFor(context),
    curve: context.motionTokens.curve,
    builder: (_, opacity, content) => Opacity(opacity: opacity, child: content),
    child: child,
  );
}

/// Size the buttons to their labels. When they cannot fit together, keep
/// the primary action above the secondary at the same trailing edge.
class AppEditorActions extends StatelessWidget {
  const AppEditorActions({
    required this.primary,
    required this.secondary,
    super.key,
  });

  final Widget primary;
  final Widget secondary;

  @override
  Widget build(BuildContext context) => OverflowBar(
    alignment: MainAxisAlignment.end,
    overflowAlignment: OverflowBarAlignment.end,
    overflowDirection: VerticalDirection.up,
    spacing: AppSpacing.sm,
    overflowSpacing: AppSpacing.xs,
    children: [secondary, primary],
  );
}

class AppEditorDialog extends StatelessWidget {
  const AppEditorDialog({
    required this.title,
    required this.icon,
    required this.child,
    required this.primary,
    required this.secondary,
    this.error,
    this.iconColor,
    this.progress,
    super.key,
  });

  final String title;
  final IconData icon;
  final Color? iconColor;
  final AppEditorProgress? progress;
  final Widget child;
  final String? error;
  final Widget primary;
  final Widget secondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      // Long editors can sit above other text and fields. Keep their reading
      // surface opaque even when the surrounding page uses translucent cards.
      backgroundColor:
          (theme.dialogTheme.backgroundColor ?? theme.colorScheme.surface)
              .withValues(alpha: 1),
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      constraints: const BoxConstraints(maxWidth: 480),
      child: AppEditorFields(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final inset = bounds.maxWidth < 400 ? AppSpacing.md : AppSpacing.lg;
            final content = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  namesRoute: true,
                  header: true,
                  child: Row(
                    children: [
                      Icon(
                        icon,
                        size: 22,
                        color: iconColor ?? theme.colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(title, style: theme.textTheme.titleLarge),
                      ),
                      if (progress != null) ...[
                        const SizedBox(width: AppSpacing.sm),
                        progress!,
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                child,
              ],
            );
            final actions = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                AppEditorActions(primary: primary, secondary: secondary),
              ],
            );
            // On a very short viewport (keyboard, landscape or enlarged
            // text) allow the footer to scroll away with the form too.
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            // Large labels stack, but two buttons still fit a portrait phone
            // at 200%. Keep both choices reachable while the disclosure scrolls.
            final minHeight = 340 + (scale - 1).clamp(0.0, 1.0) * 120;
            return AppEditorViewport(
              key: ValueKey(progress?.step ?? 0),
              pinFooter:
                  bounds.maxHeight >= minHeight &&
                  scale <= 2 &&
                  (error == null || scale <= 1.5),
              footer: Padding(
                padding: EdgeInsets.fromLTRB(
                  inset,
                  AppSpacing.md,
                  inset,
                  inset,
                ),
                child: actions,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  inset,
                  AppSpacing.lg,
                  inset,
                  AppSpacing.sm,
                ),
                child: content,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Move only the footer when the keyboard shrinks the viewport. The scroll
/// view, fields, selection and focus must stay mounted across that change.
class AppEditorViewport extends StatelessWidget {
  const AppEditorViewport({
    required this.pinFooter,
    required this.footer,
    required this.child,
    super.key,
  });

  final bool pinFooter;
  final Widget footer;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Flexible(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [child, if (!pinFooter) footer],
          ),
        ),
      ),
      if (pinFooter) footer,
    ],
  );
}

/// A two-way decision. The caller still owns the mutation and needs a
/// positive result. Dismissing the route never commits anything.
class AppConfirmationDialog extends StatelessWidget {
  const AppConfirmationDialog({
    required this.title,
    required this.icon,
    required this.message,
    required this.confirmLabel,
    this.cancelLabel = 'Cancel',
    this.subject,
    this.destructive = false,
    this.confirmKey,
    super.key,
  });

  final String title;
  final IconData icon;
  final String message;
  final String? subject;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;
  final Key? confirmKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    return AppEditorDialog(
      title: title,
      icon: icon,
      iconColor: destructive ? tokens.danger : null,
      secondary: TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text(cancelLabel, textAlign: TextAlign.center),
      ),
      primary: FilledButton(
        key: confirmKey,
        onPressed: () => Navigator.pop(context, true),
        style: destructive
            ? FilledButton.styleFrom(
                backgroundColor: tokens.dangerSurface,
                foregroundColor: tokens.danger,
              )
            : null,
        child: Text(confirmLabel, textAlign: TextAlign.center),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (subject != null && subject!.trim().isNotEmpty) ...[
            Text(subject!, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
          ],
          Text(message, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
