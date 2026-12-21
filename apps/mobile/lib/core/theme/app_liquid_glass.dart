import 'package:flutter/material.dart';

import '../constants/app_radii.dart';

/// Static optical depth, deliberately separate from Space's animated material.
/// No per-card blur, shaders requiring assets, timers, or layout changes.
@immutable
class AppLiquidGlass extends ThemeExtension<AppLiquidGlass> {
  const AppLiquidGlass({this.strength = 1, this.legacy = false});

  final double strength;
  final bool legacy;

  static const controlTint = Color(0xFF414B71);
  static const controlInk = Color(0xFFF6F7FF);
  static final selection = const AppLiquidGlass().surfaceGradient(
    controlTint,
    navigation: true,
  );
  static const lockLens = BoxDecoration(
    shape: BoxShape.circle,
    gradient: RadialGradient(
      colors: [
        Color(0x65536491),
        Color(0x50111826),
        Color(0x333C426B),
        Color(0xA69EA9D9),
        Color(0x00AFA6EF),
      ],
      stops: [0, .82, .86, .968, .99],
    ),
    boxShadow: [
      BoxShadow(color: Color(0x40050917), offset: Offset(0, 7), blurRadius: 18),
    ],
  );
  static bool violetOf(BuildContext context) =>
      Theme.of(context).extension<AppLiquidGlass>()?.legacy == false;

  static const _violetBase = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF202939),
      Color(0xFF10131D),
      Color(0xFF090B11),
      Color(0xFF111827),
    ],
    stops: [0, .34, .70, 1],
  );
  LinearGradient get base => legacy ? backdrop : _violetBase;
  static const _violetSheen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x0DD7E1FF),
      Color(0x04D3DCFF),
      Color(0x00C2B0FF),
      Color(0x09AC96EE),
    ],
    stops: [0, .28, .59, 1],
  );
  static const _violetRim = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x57E7EAFF),
      Color(0x16D0D6FF),
      Color(0x0B9B97EE),
      Color(0x22CDBFFF),
    ],
    stops: [0, .21, .6, 1],
  );
  static const _lens = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x47CCDCFF),
      Color(0x195897BF),
      Color(0x09303460),
      Color(0x14452D99),
      Color(0x349898EF),
    ],
    stops: [0, .27, .54, .79, 1],
  );
  static const _edge = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xD5F9FAFF),
      Color(0x45DADCFF),
      Color(0x1DB2ACF1),
      Color(0x75DDD5FF),
    ],
    stops: [0, .17, .59, 1],
  );
  static Widget control(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) {
    if (states.contains(WidgetState.disabled)) {
      return child ?? const SizedBox.shrink();
    }
    return CustomPaint(
      painter: _ControlLight(
        states.contains(WidgetState.pressed),
        states.contains(WidgetState.hovered),
      ),
      child: child,
    );
  }

  /// Retain the Material control's semantics, focus, layout and gestures.
  /// Only use for two horizontal segments expanded to equal widths.
  static Widget binaryPicker<T>(
    BuildContext context,
    SegmentedButton<T> button,
  ) {
    assert(button.segments.length == 2 && button.selected.length == 1);
    final violet = violetOf(context);
    final focus = Theme.of(context).colorScheme.outline;
    final first = button.selected.contains(button.segments.first.value);
    return CustomPaint(
      painter: violet
          ? _PickerLight(
              first == (Directionality.of(context) == TextDirection.ltr),
            )
          : null,
      child: SegmentedButtonTheme(
        data: violet
            ? SegmentedButtonTheme.of(context).copyWith(
                style: SegmentedButtonTheme.of(context).style?.copyWith(
                  backgroundColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                  side: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.focused)
                        ? BorderSide(color: focus, width: 2)
                        : BorderSide.none,
                  ),
                ),
              )
            : SegmentedButtonTheme.of(context),
        child: button,
      ),
    );
  }

  /// Explicit Strict-mode status ornament, using the current theme's accent.
  /// Static shader; its host alone controls visible/lifecycle-safe rotation.
  static Shader strictRingShader(Rect bounds, Color highlight) => SweepGradient(
    colors: [
      highlight.withValues(alpha: .16),
      highlight.withValues(alpha: .24),
      highlight,
      highlight.withValues(alpha: .16),
    ],
    stops: const [0, .62, .88, 1],
  ).createShader(bounds);

  // Soft, stationary pools of light show through tinted cards as they scroll.
  // The page still has an opaque base: no previous route can bleed through.
  static const coolLight = RadialGradient(
    center: Alignment(0.95, -0.30),
    radius: 0.85,
    colors: [Color(0x59536F91), Color(0x24536F91), Color(0x00536F91)],
    stops: [0, 0.42, 1],
  );
  static const softLight = RadialGradient(
    center: Alignment(-1.0, 0.75),
    radius: 0.75,
    colors: [Color(0x3075618A), Color(0x1475618A), Color(0x0075618A)],
    stops: [0, 0.38, 1],
  );

  static const backdrop = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF1B2735),
      Color(0xFF0B1018),
      Color(0xFF080A0E),
      Color(0xFF171922),
    ],
    stops: [0, 0.28, 0.70, 1],
  );

  LinearGradient get sheen => !legacy
      ? _violetSheen
      : LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(210, 231, 255, 0.065 * strength),
            Color.fromRGBO(184, 210, 239, 0.018 * strength),
            Color.fromRGBO(184, 210, 239, 0.002 * strength),
            Color.fromRGBO(179, 186, 219, 0.012 * strength),
            Color.fromRGBO(206, 220, 244, 0.042 * strength),
          ],
          stops: const [0, 0.14, 0.48, 0.84, 1],
        );

  LinearGradient get rim => !legacy
      ? _violetRim
      : LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(218, 237, 255, 0.32 * strength),
            Color.fromRGBO(187, 215, 240, 0.09 * strength),
            Color.fromRGBO(187, 215, 240, 0.025 * strength),
            Color.fromRGBO(203, 214, 247, 0.18 * strength),
            Color.fromRGBO(203, 214, 247, 0.06 * strength),
          ],
          stops: const [0, 0.20, 0.55, 0.90, 1],
        );

  LinearGradient surfaceGradient(Color tint, {bool navigation = false}) {
    final light = navigation && !legacy ? _lens : sheen;
    return LinearGradient(
      begin: light.begin,
      end: light.end,
      colors: [for (final color in light.colors) Color.alphaBlend(color, tint)],
      stops: light.stops,
    );
  }

  @override
  AppLiquidGlass copyWith({double? strength}) =>
      AppLiquidGlass(legacy: legacy, strength: strength ?? this.strength);

  @override
  AppLiquidGlass lerp(AppLiquidGlass? other, double t) => other == null
      ? this
      : AppLiquidGlass(
          legacy: t < .5 ? legacy : other.legacy,
          strength: strength + (other.strength - strength) * t,
        );
}

class _ControlLight extends CustomPainter {
  const _ControlLight(this.pressed, this.hovered);
  final bool pressed, hovered;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(AppRadii.pill));
    final paint = Paint()..shader = AppLiquidGlass._lens.createShader(rect);
    canvas.drawRRect(shape, paint);
    if (pressed || hovered) {
      paint.shader = RadialGradient(
        center: pressed ? Alignment.center : Alignment.topLeft,
        radius: 1.75,
        colors: const [Color(0x26E3ECFF), Color(0x00E3ECFF)],
      ).createShader(rect);
      canvas.drawRRect(shape, paint);
    }
    paint
      ..shader = AppLiquidGlass._edge.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRRect(shape.deflate(.5), paint);
  }

  @override
  bool shouldRepaint(_ControlLight oldDelegate) =>
      pressed != oldDelegate.pressed || hovered != oldDelegate.hovered;
}

class _PickerLight extends CustomPainter {
  const _PickerLight(this.left);
  final bool left;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 12 || size.height <= 8) return;
    const radius = Radius.circular(AppRadii.pill);
    final track = (Offset.zero & size).deflate(1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(track, radius),
      Paint()..color = const Color(0xB7090C14),
    );
    final lens = Size(size.width / 2 - 5, size.height - 8);
    canvas.save();
    canvas.translate(left ? 4 : size.width / 2 + 1, 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & lens, radius),
      Paint()..color = const Color(0xFF414769),
    );
    const _ControlLight(false, false).paint(canvas, lens);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PickerLight oldDelegate) => left != oldDelegate.left;
}

enum GlassMotif { header, lower }

class _VioletLight extends CustomPainter {
  const _VioletLight(this.motif);
  final GlassMotif motif;
  static final _branch = Path()
    ..moveTo(-305, 191)
    ..cubicTo(-206, 167, -148, 181, -92, 106)
    ..cubicTo(-65, 70, -41, 11, 0, 0)
    ..cubicTo(31, -9, 63, 48, 109, 40)
    ..cubicTo(162, 31, 176, -15, 260, -34)
    ..moveTo(0, 0)
    ..cubicTo(43, -14, 48, -66, 92, -72)
    ..cubicTo(129, -78, 164, -54, 243, -124);
  static const _ink = LinearGradient(
    colors: [
      Color(0x005279CB),
      Color(0x46808FDA),
      Color(0x8294B4FC),
      Color(0x52B299EF),
      Color(0x00A381DF),
    ],
    stops: [0, .32, .51, .75, 1],
  );
  static const _node = RadialGradient(
    colors: [
      Color(0xDDF4F6FF),
      Color(0xBAA4BCFD),
      Color(0x556B77C5),
      Color(0x00767BCC),
    ],
    stops: [0, .095, .16, 1],
  );
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint();
    void pool(Offset center, double radius, Color tint) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      paint.shader = RadialGradient(
        colors: [tint, tint.withAlpha(0)],
      ).createShader(rect);
      canvas.drawRect(rect, paint);
    }

    final w = size.width, h = size.height;
    final wide = w >= 900, lower = motif == GlassMotif.lower;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    pool(Offset(.98 * w, h * .32), wide ? 680 : 275, const Color(0x477565BA));
    pool(Offset(w * .03, h * .99), wide ? 710 : 350, const Color(0x447B5594));
    canvas.translate(
      w *
          (lower
              ? .32
              : wide
              ? .52
              : .76),
      h *
          (lower
              ? .75
              : wide
              ? .27
              : .115),
    );
    canvas.scale(
      wide
          ? 1.56
          : lower
          ? .91
          : .68,
    );
    pool(Offset.zero, 158, const Color(0x30747EE4));
    pool(const Offset(95, 40), 107, const Color(0x249B69E6));
    paint
      ..shader = _ink.createShader(const Rect.fromLTRB(-239, -76, 225, 0))
      ..style = PaintingStyle.stroke;
    for (final (width, alpha) in const [
      (11.0, 12),
      (5.0, 23),
      (2.6, 42),
      (1.0, 220),
    ]) {
      paint
        ..strokeWidth = width
        ..color = Colors.white.withAlpha(alpha);
      canvas.drawPath(_branch, paint);
    }
    paint
      ..style = PaintingStyle.fill
      ..color = Colors.white;
    for (final (point, radius) in const [
      (Offset(-92, 106), 14.0),
      (Offset.zero, 25.0),
      (Offset(109, 40), 18.0),
      (Offset(92, -72), 16.0),
    ]) {
      paint.shader = _node.createShader(
        Rect.fromCircle(center: point, radius: radius),
      );
      canvas.drawCircle(point, radius, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VioletLight oldDelegate) => oldDelegate.motif != motif;
}

/// Paint-only wrapper; no padding, hit targets, animation or blur layers.
class LiquidGlassLightAccents extends StatelessWidget {
  const LiquidGlassLightAccents({
    this.child,
    this.motif = GlassMotif.header,
    super.key,
  });

  final Widget? child;
  final GlassMotif motif;

  @override
  Widget build(BuildContext context) => AppLiquidGlass.violetOf(context)
      ? CustomPaint(painter: _VioletLight(motif), child: child)
      : DecoratedBox(
          decoration: const BoxDecoration(gradient: AppLiquidGlass.coolLight),
          child: DecoratedBox(
            decoration: const BoxDecoration(gradient: AppLiquidGlass.softLight),
            child: child,
          ),
        );
}

/// Shared Material overlays keep their original geometry and hit targets.
class LiquidGlassBorder extends RoundedRectangleBorder {
  const LiquidGlassBorder({
    required super.borderRadius,
    this.glass = const AppLiquidGlass(),
    this.controlEdge = false,
    super.side = BorderSide.none,
  });
  final AppLiquidGlass glass;
  final bool controlEdge;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    super.paint(canvas, rect, textDirection: textDirection);
    final shape = borderRadius
        .resolve(textDirection)
        .toRRect(rect)
        .deflate(0.5);
    canvas.drawRRect(
      shape,
      Paint()
        ..shader =
            (controlEdge && !glass.legacy ? AppLiquidGlass._edge : glass.rim)
                .createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  LiquidGlassBorder copyWith({
    BorderSide? side,
    BorderRadiusGeometry? borderRadius,
  }) => LiquidGlassBorder(
    glass: glass,
    controlEdge: controlEdge,
    side: side ?? this.side,
    borderRadius: borderRadius ?? this.borderRadius,
  );
  @override
  bool operator ==(Object other) =>
      other is LiquidGlassBorder &&
      super == other &&
      other.glass.legacy == glass.legacy &&
      other.controlEdge == controlEdge;
  @override
  int get hashCode => Object.hash(super.hashCode, glass.legacy, controlEdge);
}
