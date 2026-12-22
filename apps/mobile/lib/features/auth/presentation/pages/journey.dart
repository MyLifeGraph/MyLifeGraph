import 'package:flutter/material.dart';

import 'package:my_life_graph/core/constants/app_radii.dart';
import 'package:my_life_graph/core/theme/app_liquid_glass.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:my_life_graph/core/widgets/app_brand_mark.dart';
import 'package:my_life_graph/core/widgets/app_surface.dart';

/// Shared first-run layout. The owning page handles routing and persistence.
class JourneyFrame extends StatelessWidget {
  const JourneyFrame({
    super.key,
    required this.title,
    this.alternateTitle,
    this.subtitle,
    this.backTooltip = 'Back',
    this.scrollFormIndependently = false,
    required this.child,
    required this.phase,
    this.back,
    this.step = 0,
    this.compact = false,
  });
  final String title;
  final String? alternateTitle;
  final String? subtitle;
  final String backTooltip;
  final bool scrollFormIndependently;
  final Widget child;
  final VoidCallback? back;
  final int step;
  final double phase;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content = SafeArea(
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 900;
          final question = step == 1 || step == 2;
          final reducedMotion = MediaQuery.disableAnimationsOf(context);
          // On phones the second question has one extra row. Anchor the
          // landscape to the viewport rather than centering the whole form.
          final questionGap = ((c.maxHeight - 720) * .45).clamp(0.0, 100.0);
          Widget reveal(Widget content) {
            if (!question || reducedMotion) {
              return content;
            }
            return TweenAnimationBuilder<double>(
              key: ValueKey(step),
              tween: Tween(begin: .3, end: 1),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              builder: (_, opacity, child) =>
                  Opacity(opacity: opacity, child: child),
              child: content,
            );
          }

          final form = reveal(child);
          final pad = wide
              ? 48.0
              : c.maxWidth < 370
              ? 16.0
              : 24.0;
          final sparse =
              c.maxWidth < 360 ||
              MediaQuery.textScalerOf(context).scale(17) > 21;
          final backButton = back == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    onPressed: back,
                    icon: const Icon(AppIcons.arrowBack, size: 21),
                    tooltip: backTooltip,
                  ),
                );
          final header = ConstrainedBox(
            constraints: BoxConstraints(minHeight: question ? 48 : 0),
            child: Row(
              children: [
                if (question && !reducedMotion)
                  AnimatedSize(
                    alignment: Alignment.centerLeft,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    child: backButton,
                  )
                else
                  backButton,
                const AppBrandMark(size: 32, semanticLabel: null),
                const SizedBox(width: 10),
                if (!sparse || step == 0)
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'MyLifeGraph',
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: colors.onSurface,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -.55,
                            ),
                      ),
                    ),
                  ),
                if (sparse && step > 0) const Spacer(),
                if (step > 0) ...[
                  Text(
                    '$step of 3',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 10),
                  for (int i = 0; i < 3; i++)
                    Container(
                      width: wide ? 40 : 18,
                      height: 4,
                      margin: const EdgeInsets.only(left: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        color: i < step
                            ? colors.primary
                            : colors.onSurface.withValues(alpha: .14),
                      ),
                    ),
                ],
              ],
            ),
          );
          final scene = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!compact || wide || step == 0)
                SizedBox(
                  height: wide
                      ? 258
                      : step == 0
                      ? (compact ? 112 : 192)
                      : 128,
                  width: double.infinity,
                  child: RepaintBoundary(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: phase),
                      curve: Curves.easeInOutCubic,
                      duration: reducedMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 680),
                      builder: (_, v, __) =>
                          CustomPaint(painter: DaylightPainter(v)),
                    ),
                  ),
                ),
              if (!compact || wide || step == 0) const SizedBox(height: 8),
              reveal(
                Semantics(
                  header: true,
                  child: JourneyLabel(
                    label: title,
                    alternate: alternateTitle,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: wide
                          ? 44
                          : step == 0
                          ? 34
                          : 29,
                      height: 1.09,
                      letterSpacing: wide ? -1.85 : -1.1,
                    ),
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          );
          if (wide &&
              (step > 0 || scrollFormIndependently) &&
              c.maxHeight >= 530 &&
              !sparse) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(pad, 24, pad, 12),
                  child: Column(
                    children: [
                      header,
                      const SizedBox(height: 12),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              flex: 12,
                              child: Center(
                                child: SingleChildScrollView(
                                  primary: false,
                                  child: scene,
                                ),
                              ),
                            ),
                            const SizedBox(width: 72),
                            Expanded(
                              flex: 10,
                              child: LayoutBuilder(
                                builder: (_, available) =>
                                    SingleChildScrollView(
                                      primary: false,
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minHeight: available.maxHeight,
                                        ),
                                        child: Center(
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 20,
                                            ),
                                            child: form,
                                          ),
                                        ),
                                      ),
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return SingleChildScrollView(
            primary: false,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 1120,
                  minHeight: c.maxHeight,
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    pad,
                    wide ? 34 : 20,
                    pad,
                    wide ? 62 : 24,
                  ),
                  child: Column(
                    mainAxisAlignment: step > 0
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.spaceBetween,
                    children: [
                      header,
                      SizedBox(
                        height: wide ? 36 : 14 + (question ? questionGap : 0),
                      ),
                      if (wide)
                        Row(
                          crossAxisAlignment: question
                              ? CrossAxisAlignment.start
                              : CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 12, child: scene),
                            const SizedBox(width: 72),
                            Expanded(flex: 10, child: form),
                          ],
                        )
                      else
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            children: [
                              scene,
                              SizedBox(
                                height: step == 0
                                    ? 32
                                    : compact
                                    ? 16
                                    : 22,
                              ),
                              form,
                            ],
                          ),
                        ),
                      SizedBox(height: wide ? 52 : 4),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    final glass = Theme.of(context).extension<AppLiquidGlass>();
    if (glass == null || glass.legacy) return content;
    // Keep the violet ambience, without the global graph crossing the sun.
    return DecoratedBox(
      decoration: BoxDecoration(gradient: glass.base),
      child: LiquidGlassLightAccents(motif: GlassMotif.journey, child: content),
    );
  }
}

typedef JourneyChoice = (String, String, IconData);
const weekdayOptions = <JourneyChoice>[
  (
    'school_or_work',
    'Regular school or work hours',
    AppIcons.briefcaseOutlined,
  ),
  ('flexible', 'Flexible schedule', AppIcons.autorenew),
  ('split_day', 'Separate blocks', AppIcons.squaresFour),
  ('shift_based', 'Shift work', AppIcons.schedule),
];
const energyWindows = <JourneyChoice>[
  ('early_morning', 'Early morning', AppIcons.sunHorizon),
  ('morning', 'Morning', AppIcons.lightModeOutlined),
  ('afternoon', 'Afternoon', AppIcons.sunDim),
  ('evening', 'Evening', AppIcons.bedtimeOutlined),
  ('variable', 'It varies', AppIcons.autorenew),
];

class JourneyOptions extends StatelessWidget {
  const JourneyOptions({
    super.key,
    required this.choices,
    required this.value,
    required this.onChanged,
  });
  final List<JourneyChoice> choices;
  final String? value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppSurface(
      radius: AppRadii.xl,
      padding: const EdgeInsets.all(5),
      child: Column(
        children: [
          for (final (i, option) in choices.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 54,
                endIndent: 16,
                color: colors.onSurface.withValues(
                  alpha: value == option.$1 || choices[i - 1].$1 == value
                      ? 0
                      : .09,
                ),
              ),
            Semantics(
              selected: value == option.$1,
              button: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => onChanged(option.$1),
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    constraints: const BoxConstraints(minHeight: 57),
                    decoration: BoxDecoration(
                      color: value == option.$1
                          ? colors.primary.withValues(alpha: .16)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(option.$3, color: colors.primary, size: 22),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            option.$2,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 16,
                                  letterSpacing: -.25,
                                ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (value == option.$1)
                          Icon(
                            AppIcons.checkCircle,
                            size: 23,
                            color: colors.primary,
                          )
                        else
                          Icon(
                            AppIcons.radioButtonUnchecked,
                            size: 21,
                            color: colors.onSurface.withValues(alpha: .3),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class JourneyButton extends StatelessWidget {
  const JourneyButton(
    this.label, {
    required this.onPressed,
    this.leading,
    this.alternate,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final Widget? leading;
  final String? alternate;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton.icon(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
      onPressed: onPressed,
      icon: leading ?? const Icon(AppIcons.arrowForward, size: 19),
      iconAlignment: leading == null ? IconAlignment.end : IconAlignment.start,
      label: JourneyLabel(label: label, alternate: alternate),
    ),
  );
}

/// Let the longest translation determine both modes' height without duplicating
/// accessible controls, text fields or focus nodes.
class JourneyLabel extends StatelessWidget {
  const JourneyLabel({
    required this.label,
    this.alternate,
    this.style,
    super.key,
  });
  final String label;
  final String? alternate;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    final visible = Text(label, textAlign: TextAlign.center, style: style);
    if (alternate == null) return visible;
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          child: Opacity(
            opacity: 0,
            child: RichText(
              text: TextSpan(
                text: alternate,
                style: DefaultTextStyle.of(context).style.merge(style),
              ),
              textScaler: MediaQuery.textScalerOf(context),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        visible,
      ],
    );
  }
}
