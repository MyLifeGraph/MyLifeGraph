import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/composition/push_providers.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/features/notifications/application/push_controller.dart';
import 'package:my_life_graph/features/notifications/presentation/pages/push_settings_page.dart';
import 'push_test.dart' as fixtures;

void main() {
  for (final supported in [false, true]) {
    testWidgets(
      'streak switch is migration gated and uses existing settings at 320px: $supported',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final api = fixtures.Api();
        if (supported) {
          (api.current['settings'] as Map<String, dynamic>)
              .addAll(<String, Object>{
                'streak': false,
                'morning': false,
                'evening': false,
                'morning_time': '08:00',
                'evening_time': '20:00',
              });
        }
        final platform = fixtures.Platform();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              pushProvider.overrideWith(
                (ref) => PushController(
                  api,
                  platform,
                  () => 'access',
                  'owner',
                  'session',
                  android: false,
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.liquidGlass,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: const PushSettingsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final streak = find.widgetWithText(SwitchListTile, 'Streak reminders');
        expect(streak, supported ? findsOneWidget : findsNothing);
        if (supported) {
          final morning = find.byKey(const ValueKey('push-morning'));
          final clock = find.byKey(const ValueKey('push-morning_time'));
          await tester.ensureVisible(clock);
          await tester.pumpAndSettle();
          await tester.tap(clock);
          await tester.pumpAndSettle();
          final picker = find.byType(TimePickerDialog);
          expect(picker, findsOneWidget);
          Navigator.of(
            tester.element(picker),
          ).pop(const TimeOfDay(hour: 9, minute: 15));
          await tester.pumpAndSettle();
          expect(find.text('09:15'), findsOneWidget);
          expect(tester.widget<Switch>(morning).value, isFalse);
          expect(api.writes, isEmpty);
          await tester.ensureVisible(streak);
          await tester.pumpAndSettle();
          await tester.tap(
            find.descendant(of: streak, matching: find.byType(Switch)),
          );
          await tester.pumpAndSettle();
          expect(tester.widget<SwitchListTile>(streak).value, isTrue);
          await tester.ensureVisible(find.text('Save'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(api.writes.single['streak'], isTrue);
          expect(api.writes.single['morning'], isFalse);
          expect(api.writes.single['morning_time'], '09:15');
          expect(api.writes.single['evening_time'], '20:00');
          expect(api.writes.single['enabled'], isFalse);
          expect(platform.calls, isEmpty);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
