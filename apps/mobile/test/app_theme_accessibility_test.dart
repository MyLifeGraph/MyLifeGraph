import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/theme/app_theme_effects.dart';
import 'package:my_life_graph/core/theme/app_visual_tokens.dart';
import 'package:my_life_graph/core/widgets/app_date_picker.dart';

import 'support/ui_catalog_capture.dart';

Future<void> _openCalendar(
  WidgetTester tester, {
  required ThemeData theme,
  Size size = const Size(320, 900),
  double scale = 2,
  ValueChanged<DateTime?>? onPicked,
}) async {
  await loadCatalogFonts();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  final today = DateTime(2026, 9, 23);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final day = await showAppDatePicker(
                context: context,
                initialDate: today,
                currentDate: today,
                firstDate: DateTime(2026, 9, 22),
                lastDate: DateTime(2026, 10),
              );
              onPicked?.call(day);
            },
            child: const Text('Date'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Date'));
  await tester.pumpAndSettle();
}

void main() {
  for (final (size, scale) in [
    (const Size(780, 360), 1.5),
    (const Size(780, 360), 2.0),
    (const Size(320, 568), 2.0),
  ]) {
    testWidgets(
      'short calendar $size at $scale keeps the selection and input usable',
      (tester) async {
        DateTime? selection;
        await _openCalendar(
          tester,
          theme: AppTheme.liquidGlass,
          size: size,
          scale: scale,
          onPicked: (value) => selection = value,
        );
        final day = find.text('23');
        final fill = find.ancestor(of: day, matching: find.byType(Ink)).first;
        // Allow the two-digit label some inset on the round fill. A label
        // as wide as the circle loses the corners of its glyphs to the edge.
        expect(
          tester.getSize(day).width + 4,
          lessThanOrEqualTo(tester.getSize(fill).shortestSide),
        );
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        tester.view.viewInsets = FakeViewPadding(bottom: size.height * .34);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '09/24/2026');
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(selection, DateTime(2026, 9, 24));
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final entry in {
    'dark': AppTheme.dark,
    'light': AppTheme.light,
    'space': AppTheme.space,
    'liquidGlass': AppTheme.liquidGlass,
    'liquidGlassLegacy': AppTheme.liquidGlassLegacy,
  }.entries) {
    testWidgets('${entry.key} selected today remains legible at large text', (
      tester,
    ) async {
      await _openCalendar(tester, theme: entry.value);
      final date = find.text('23');
      for (final label in ['22', '23', '24', '28', '30']) {
        final number = tester.renderObject<RenderParagraph>(find.text(label));
        expect(number.didExceedMaxLines, isFalse, reason: 'Day $label');
        expect(
          number.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(number.size.width + 0.1),
          reason: 'Day $label must fit on one line',
        );
      }
      final day = tester.widget<Text>(date);
      final ink = tester.widget<Ink>(
        find.ancestor(of: date, matching: find.byType(Ink)).first,
      );
      final fill = (ink.decoration! as ShapeDecoration).color!;
      expect(
        _contrastRatio(day.style!.color!, fill),
        greaterThanOrEqualTo(4.5),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('24'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(date).style!.color,
        entry.value.colorScheme.primary,
      );
      expect(find.text('OK').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('${entry.key} theme keeps keyboard focus visibly highlighted', () {
      final theme = entry.value;
      expect(theme.focusColor.a, greaterThan(0));

      final styles = [
        theme.filledButtonTheme.style,
        theme.iconButtonTheme.style,
        theme.textButtonTheme.style,
        theme.outlinedButtonTheme.style,
      ];
      for (final style in styles) {
        final focused = style?.overlayColor?.resolve({WidgetState.focused});
        expect(focused, isNotNull);
        expect(focused!.a, greaterThan(0));
      }

      final filledFocus = theme.filledButtonTheme.style?.overlayColor?.resolve({
        WidgetState.focused,
      });
      expect(
        Color.alphaBlend(filledFocus!, theme.colorScheme.primary),
        isNot(theme.colorScheme.primary),
      );
    });

    test('${entry.key} text and status roles meet normal-text contrast', () {
      final theme = entry.value;
      final scheme = theme.colorScheme;
      final tokens = theme.extension<AppVisualTokens>()!;
      for (final background in [
        tokens.background,
        tokens.surface,
        tokens.surfaceSubtle,
        tokens.surfaceRaised,
        tokens.surfaceInteractive,
      ]) {
        for (final foreground in [tokens.textPrimary, tokens.textSecondary]) {
          expect(
            _contrastRatio(foreground, background),
            greaterThanOrEqualTo(4.5),
            reason: '$foreground on $background',
          );
        }
      }
      for (final foreground in [
        scheme.primary,
        scheme.secondary,
        scheme.error,
      ]) {
        for (final background in [tokens.background, tokens.surface]) {
          expect(
            _contrastRatio(foreground, background),
            greaterThanOrEqualTo(4.5),
            reason: '$foreground on $background',
          );
        }
      }
      for (final pair in [
        (scheme.onPrimary, scheme.primary),
        (scheme.onSecondary, scheme.secondary),
        (scheme.onTertiary, scheme.tertiary),
        (scheme.onError, scheme.error),
        (tokens.info, tokens.infoSurface),
        (tokens.attention, tokens.attentionSurface),
        (tokens.danger, tokens.dangerSurface),
        (tokens.success, tokens.successSurface),
      ]) {
        expect(
          _contrastRatio(pair.$1, pair.$2),
          greaterThanOrEqualTo(4.5),
          reason: '${pair.$1} on ${pair.$2}',
        );
      }

      for (final background in [tokens.background, tokens.surface]) {
        expect(
          _contrastRatio(tokens.focus, background),
          greaterThanOrEqualTo(3),
          reason: 'focus ${tokens.focus} on $background',
        );
      }
    });

    test('${entry.key} enabled inputs retain a 3:1 visual boundary', () {
      final decoration = entry.value.inputDecorationTheme;
      final border = decoration.enabledBorder;

      expect(border, isA<OutlineInputBorder>());
      expect(decoration.fillColor, isNotNull);
      final background = decoration.fillColor!.a < 1
          ? Color.alphaBlend(
              decoration.fillColor!,
              Color.alphaBlend(const Color(0x66000000), Colors.white),
            )
          : decoration.fillColor!;
      expect(
        _contrastRatio(
          (border! as OutlineInputBorder).borderSide.color,
          background,
        ),
        greaterThanOrEqualTo(3),
      );
    });
  }

  test(
    'Space clear materials meet contrast against the all-white backdrop bound',
    () {
      final theme = AppTheme.space;
      final tokens = theme.extension<AppVisualTokens>()!;
      final effects = theme.extension<AppThemeEffects>()!;
      final material = effects.surfaceMaterial;
      final surfaces = <String, Color>{
        'plain': material.plain(tokens.surface),
        'subtle': material.subtle(tokens.surfaceSubtle),
        'raised': material.raised(tokens.surfaceRaised),
        'interactive': material.interactive(
          tokens.surfaceSubtle,
          hovered: false,
          pressed: false,
        ),
        'interactive hover': material.interactive(
          tokens.surfaceRaised,
          hovered: true,
          pressed: false,
        ),
        'interactive press': material.interactive(
          tokens.surfaceRaised,
          hovered: true,
          pressed: true,
        ),
        'dense': material.dense(tokens.surface),
        'navigation': material.navigation(tokens.surface),
      };
      for (final entry in surfaces.entries) {
        // Channel compositing is monotonic, so white is a conservative upper
        // luminance bound for every pixel in either Observatory backdrop.
        final maximumLuminance = _compositedSurfaceLuminance(
          surface: entry.value,
          backdropRed: 255,
          backdropGreen: 255,
          backdropBlue: 255,
          scrimOpacity: effects.backdropScrimOpacity,
        );
        for (final foreground in [tokens.textPrimary, tokens.textSecondary]) {
          expect(
            _contrastFromLuminance(
              foreground.computeLuminance(),
              maximumLuminance,
            ),
            greaterThanOrEqualTo(4.5),
            reason: '$foreground over ${entry.key} material',
          );
        }
        for (final foreground in [tokens.focus, tokens.brand]) {
          expect(
            _contrastFromLuminance(
              foreground.computeLuminance(),
              maximumLuminance,
            ),
            greaterThanOrEqualTo(3),
            reason: '$foreground boundary over ${entry.key} material',
          );
        }
      }

      for (final semanticSurface in [
        material.semantic(tokens.infoSurface),
        material.semantic(tokens.attentionSurface),
        material.semantic(tokens.dangerSurface),
        material.semantic(tokens.successSurface),
      ]) {
        final luminance = _compositedSurfaceLuminance(
          surface: semanticSurface,
          backdropRed: 255,
          backdropGreen: 255,
          backdropBlue: 255,
          scrimOpacity: effects.backdropScrimOpacity,
        );
        for (final foreground in [tokens.textPrimary, tokens.textSecondary]) {
          expect(
            _contrastFromLuminance(foreground.computeLuminance(), luminance),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
    },
  );
}

double _contrastRatio(Color a, Color b) {
  final luminanceA = a.computeLuminance();
  final luminanceB = b.computeLuminance();
  return (luminanceA > luminanceB ? luminanceA + 0.05 : luminanceB + 0.05) /
      (luminanceA > luminanceB ? luminanceB + 0.05 : luminanceA + 0.05);
}

double _compositedSurfaceLuminance({
  required Color surface,
  required int backdropRed,
  required int backdropGreen,
  required int backdropBlue,
  required double scrimOpacity,
}) {
  final visibleBackdrop = 1 - scrimOpacity;
  final surfaceAlpha = surface.a;
  final visibleSurfaceBackdrop = 1 - surfaceAlpha;
  return _relativeLuminance(
    surface.r * 255 * surfaceAlpha +
        backdropRed * visibleBackdrop * visibleSurfaceBackdrop,
    surface.g * 255 * surfaceAlpha +
        backdropGreen * visibleBackdrop * visibleSurfaceBackdrop,
    surface.b * 255 * surfaceAlpha +
        backdropBlue * visibleBackdrop * visibleSurfaceBackdrop,
  );
}

double _relativeLuminance(double red, double green, double blue) {
  double linearize(double channel) {
    final normalized = channel / 255;
    return normalized <= 0.04045
        ? normalized / 12.92
        : math.pow((normalized + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearize(red) +
      0.7152 * linearize(green) +
      0.0722 * linearize(blue);
}

double _contrastFromLuminance(double first, double second) =>
    (first > second ? first + 0.05 : second + 0.05) /
    (first > second ? second + 0.05 : first + 0.05);
