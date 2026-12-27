import 'dart:io';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_life_graph/core/navigation/app_routes.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:my_life_graph/core/theme/app_visual_tokens.dart';
import 'package:my_life_graph/features/dashboard/application/today_command_controller.dart';
import 'package:my_life_graph/features/dashboard/domain/entities/dashboard_full_week.dart';
import 'package:my_life_graph/features/dashboard/domain/entities/dashboard_snapshot.dart';
import 'package:my_life_graph/features/dashboard/presentation/widgets/dashboard_section_widgets.dart';
import 'package:my_life_graph/features/dashboard/presentation/widgets/dashboard_supporting_sections.dart';
import 'package:my_life_graph/features/dashboard/presentation/widgets/today_action_sections.dart';
import 'package:my_life_graph/features/dashboard/presentation/widgets/today_overview_sections.dart';

import 'support/dashboard_full_week_fixture.dart';

Finder _shortcut(Finder child) =>
    find.ancestor(of: child, matching: find.byType(AnimatedOpacity)).first;

double _opacity(WidgetTester tester, Finder child) =>
    tester.widget<AnimatedOpacity>(_shortcut(child)).opacity;

Future<void> _reveal(WidgetTester tester, String title) async {
  final label = find.text(title);
  await tester.ensureVisible(label);
  await tester.pumpAndSettle();
  await tester.tap(label);
  await tester.pumpAndSettle();
}

void main() {
  for (final width in [390.0, 1200.0]) {
    for (final enabled in [false, true]) {
      testWidgets('Today empty layout at $width, can execute $enabled', (
        tester,
      ) async {
        await _pump(
          tester,
          TodayOverviewSections(
            snapshot: _snapshot(),
            canExecute: enabled,
            actions: TodayOverviewActions(
              onAddMorning: () {},
              onAddEvening: () {},
              onOpenPreparationPlan: (_) {},
              onStartPreparationFocus: (_) {},
            ),
            activities: const Text('Activities'),
          ),
          size: Size(width, 1200),
          theme: AppTheme.dark,
        );
        final wide = width >= 1200;
        expect(find.text('Add event'), enabled ? findsOneWidget : findsNothing);
        expect(find.text('No events today'), findsOneWidget);
        final schedule = tester.getTopLeft(find.text('Day plan'));
        final progress = tester.getTopLeft(find.text('2/4 completed'));
        final activities = tester.getTopLeft(find.text('Activities'));
        expect(progress.dy, lessThan(schedule.dy));
        expect(activities.dy, greaterThan(progress.dy));
        if (wide) expect(activities.dx, greaterThan(schedule.dx));
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final width in [320.0, 390.0, 900.0, 1360.0]) {
    testWidgets('check-in button styling matches at width $width', (
      tester,
    ) async {
      await _pump(
        tester,
        TodayOverviewSections(
          snapshot: _snapshot(),
          canExecute: true,
          actions: TodayOverviewActions(
            onAddMorning: () {},
            onAddEvening: () {},
            onOpenPreparationPlan: (_) {},
            onStartPreparationFocus: (_) {},
          ),
        ),
        size: Size(width, 1400),
        theme: AppTheme.dark,
      );

      final morning = find.byKey(const ValueKey('today-morning'));
      final evening = find.byKey(const ValueKey('today-evening'));
      expect(
        tester.getSemantics(morning).label,
        'Edit Morning check-in. Saved today.',
      );
      expect(tester.getSemantics(evening).label, 'Add Evening check-in');
      for (final control in [morning, evening]) {
        expect(tester.getSize(control).height, greaterThanOrEqualTo(44));
      }
      final saved = find.descendant(of: morning, matching: find.text('Saved'));
      final add = find.descendant(of: evening, matching: find.text('Add'));
      expect(
        tester.widget<Text>(saved).style!.color,
        tester.element(morning).visualTokens.success,
      );
      expect(
        tester.widget<Text>(add).style!.color,
        Theme.of(tester.element(evening)).colorScheme.primary,
      );
      expect(_opacity(tester, saved), 0);
      expect(_opacity(tester, add), 0);
      final before = tester.getRect(evening);
      await _reveal(tester, 'Morning check-in');
      expect(_opacity(tester, saved), 1);
      expect(tester.getRect(evening), before);
      final title = tester.getRect(find.text('Morning check-in'));
      if (width >= 1200) {
        expect(
          tester.getRect(saved).left - title.right,
          inInclusiveRange(8.0, 20.0),
        );
      } else {
        expect(tester.getRect(saved).right, tester.getRect(morning).right);
      }
      await _reveal(tester, 'Evening check-in');
      expect(_opacity(tester, saved), 0);
      expect(_opacity(tester, add), 1);
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(_opacity(tester, add), 0);
      expect(tester.takeException(), isNull);
    });
  }

  test(
    'Dashboard page composes section APIs instead of owning their widgets',
    () {
      final source = File(
        'lib/features/dashboard/presentation/pages/dashboard_page.dart',
      ).readAsStringSync();

      expect(source, contains('TodayOverviewSections('));
      expect(source, contains('TodayTaskSections('));
      expect(source, contains('TodayHabitSection('));
      expect(source, contains('DashboardSupportingSections('));
      expect(source, isNot(contains('DashboardMoreSection(')));
      expect(source, isNot(contains('class _TodayAgenda')));
      expect(source, isNot(contains('class _TaskEditorSheet')));
      expect(source, isNot(contains('class _RecommendationsSection')));

      final homeConstructor = RegExp(
        r'const _DashboardHome\(\{(?<arguments>.*?)\}\);',
        dotAll: true,
      ).firstMatch(source);
      expect(homeConstructor, isNotNull);
      expect(
        RegExp(
          r'required this\.',
        ).allMatches(homeConstructor!.namedGroup('arguments')!).length,
        lessThanOrEqualTo(14),
      );
    },
  );

  testWidgets(
    'Today information keeps a 24px frame in an exact 44px target with semantics, keyboard, and bounded pointer operation',
    (tester) async {
      final semantics = tester.ensureSemantics();
      const description = 'A compact explanation for this Today section.';
      await _pump(
        tester,
        TodayInfoDisclosure(
          topic: 'Test section',
          description: description,
          headerBuilder: (context, infoButton) =>
              Row(children: [const Text('Test section'), infoButton]),
        ),
      );

      final target = find.byKey(
        const ValueKey('today-info-control-Test section'),
      );
      final frame = find.descendant(
        of: target,
        matching: find.byType(AnimatedContainer),
      );
      final iconFrame = find.byKey(
        const ValueKey('today-info-icon-Test section'),
      );
      expect(find.text(description), findsNothing);
      expect(find.bySemanticsLabel(description), findsNothing);
      expect(tester.getSize(target), const Size.square(44));
      expect(tester.getSize(frame), const Size.square(24));
      expect(tester.getSize(iconFrame), const Size.square(20));
      expect(tester.getRect(frame).center, tester.getRect(target).center);
      expect(tester.getRect(iconFrame).center, tester.getRect(frame).center);
      expect(
        find.byTooltip('Show information about Test section'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Show information about Test section'),
        ),
        isSemantics(
          label: 'Show information about Test section',
          isButton: true,
          hasTapAction: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text(description), findsOneWidget);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Hide information about Test section'),
        ),
        isSemantics(
          label: 'Hide information about Test section',
          isButton: true,
          hasTapAction: true,
          hasExpandedState: true,
          isExpanded: true,
        ),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(description), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text(description), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text(description), findsNothing);

      var targetRect = tester.getRect(target);
      await tester.tapAt(Offset(targetRect.left + 1, targetRect.center.dy));
      await tester.pumpAndSettle();
      expect(find.text(description), findsOneWidget);

      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(find.text(description), findsNothing);

      targetRect = tester.getRect(target);
      await tester.tapAt(Offset(targetRect.center.dx, targetRect.top - 1));
      await tester.pumpAndSettle();
      expect(find.text(description), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets(
    'Today information uses zero-duration state motion when reduced',
    (tester) async {
      const description = 'Reduced-motion information.';
      await _pump(
        tester,
        TodayInfoDisclosure(
          topic: 'Reduced motion',
          description: description,
          headerBuilder: (context, infoButton) =>
              Row(children: [const Text('Reduced motion'), infoButton]),
        ),
        disableAnimations: true,
      );

      final switcher = tester.widget<AnimatedSwitcher>(
        find.descendant(
          of: find.byType(TodayInfoDisclosure),
          matching: find.byType(AnimatedSwitcher),
        ),
      );
      expect(switcher.duration, Duration.zero);
      await tester.tap(
        find.byKey(const ValueKey('today-info-control-Reduced motion')),
      );
      await tester.pump();
      expect(find.text(description), findsOneWidget);
    },
  );

  for (final theme in <String, ThemeData>{
    'Dark': AppTheme.dark,
    'Light': AppTheme.light,
    'Space': AppTheme.space,
  }.entries) {
    testWidgets(
      '${theme.key} Today title, info, and action wrap at 320px and 200% text',
      (tester) async {
        await _pump(
          tester,
          const DashboardSectionTitle(
            title: 'A deliberately long Today section title',
            subtitle: 'Responsive explanatory copy stays readable.',
            trailing: FilledButton(
              onPressed: null,
              child: Text('Planner action'),
            ),
          ),
          size: const Size(320, 600),
          textScaler: const TextScaler.linear(2),
          theme: theme.value,
        );

        await tester.tap(
          find.byKey(
            const ValueKey(
              'today-info-control-A deliberately long Today section title',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Responsive explanatory copy stays readable.'),
          findsOneWidget,
        );
        expect(find.text('Planner action'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'long accordion title, information control, and chevron fit at 320px and 200% text',
    (tester) async {
      var accordionToggles = 0;
      await _pump(
        tester,
        DashboardInlineExpansionCard(
          title: 'Long supporting section details',
          subtitle: 'Independent supporting information remains readable.',
          expanded: false,
          onToggle: () => accordionToggles += 1,
          child: const Text('Lazy content'),
        ),
        size: const Size(320, 600),
        textScaler: const TextScaler.linear(2),
        theme: AppTheme.space,
      );

      await tester.tap(
        find.byKey(
          const ValueKey('today-info-control-Long supporting section details'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Independent supporting information remains readable.'),
        findsOneWidget,
      );
      expect(find.text('Lazy content'), findsNothing);
      expect(accordionToggles, 0);

      await tester.tap(
        find.byKey(
          const ValueKey(
            'dashboard-expansion-control-Long supporting section details',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(accordionToggles, 1);
      expect(find.text('Lazy content'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('accordion keyboard action shows a two-pixel focus ring', (
    tester,
  ) async {
    var accordionToggles = 0;
    await _pump(
      tester,
      DashboardInlineExpansionCard(
        title: 'Keyboard review',
        subtitle: 'Independent information.',
        expanded: false,
        onToggle: () => accordionToggles += 1,
        child: const Text('Lazy content'),
      ),
      theme: AppTheme.light,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    final ring = tester.widget<DecoratedBox>(
      find.byKey(
        const ValueKey('dashboard-expansion-focus-ring-Keyboard review'),
      ),
    );
    final border = (ring.decoration as BoxDecoration).border! as Border;
    expect(border.top.width, 2);
    expect(border.top.color, AppVisualTokens.light.focus);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(accordionToggles, 1);
    expect(find.text('Independent information.'), findsNothing);
  });

  testWidgets(
    'Today schedule limits active rows and keeps completed actions accessible',
    (tester) async {
      tester.view.physicalSize = const Size(390, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? openedPlan;
      String? startedBlock;
      await _pump(
        tester,
        TodayOverviewSections(
          snapshot: _snapshot(
            timeline: [
              for (var i = 0; i < 6; i++)
                TodayTimelineItem(
                  kind: TodayTimelineKind.preparation,
                  id: 'block-$i',
                  blockId: 'block-$i',
                  planId: 'plan-$i',
                  title: 'Preparation $i',
                  allDay: false,
                  startsAt: DateTime(2026, 7, 31, 9 + i),
                  endsAt: DateTime(2026, 7, 31, 10 + i),
                  state: i == 0 ? 'completed' : 'upcoming',
                  plannedMinutes: 60,
                ),
              TodayTimelineItem(
                kind: TodayTimelineKind.calendarEvent,
                id: 'past-event',
                title: 'Elapsed calendar event',
                allDay: false,
                state: 'ended',
              ),
              TodayTimelineItem(
                kind: TodayTimelineKind.focusSession,
                id: 'abandoned',
                title: 'Abandoned Focus',
                allDay: false,
                state: 'abandoned',
              ),
            ],
          ),
          canExecute: true,
          actions: TodayOverviewActions(
            onAddEvening: () {},
            onAddMorning: () {},
            onOpenPreparationPlan: (id) => openedPlan = id,
            onStartPreparationFocus: (id) => startedBlock = id,
          ),
        ),
      );
      expect(find.text('Preparation 0'), findsNothing);
      expect(find.text('Preparation 3'), findsOneWidget);
      expect(find.text('Preparation 4'), findsNothing);
      expect(find.byTooltip('Start focus').hitTestable(), findsNothing);
      await _reveal(tester, 'Preparation 1');
      final planIcon = find.byTooltip('Open plan').first;
      final focusIcon = find.byTooltip('Start focus').first;
      expect(tester.getCenter(planIcon).dy, tester.getCenter(focusIcon).dy);
      await tester.tap(planIcon);
      await tester.pumpAndSettle();
      expect(openedPlan, 'plan-1');
      expect(focusIcon.hitTestable(), findsNothing);
      await _reveal(tester, 'Preparation 1');
      expect(startedBlock, isNull);
      await tester.tap(focusIcon);
      expect(startedBlock, 'block-1');
      await tester.ensureVisible(find.text('Show all (7)'));
      await tester.tap(find.text('Show all (7)'));
      await tester.pumpAndSettle();
      expect(find.text('Preparation 5'), findsOneWidget);
      expect(find.text('Elapsed calendar event'), findsOneWidget);
      expect(find.text('Abandoned Focus'), findsOneWidget);
      await tester.ensureVisible(find.text('Completed (1)'));
      await tester.tap(find.text('Completed (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Preparation 0'), findsOneWidget);
      await _reveal(tester, 'Preparation 0');
      await tester.ensureVisible(find.byTooltip('Open plan').last);
      await tester.tap(find.byTooltip('Open plan').last);
      expect(openedPlan, 'plan-0');
      expect(tester.takeException(), isNull);
    },
  );

  for (final days in [0, 1, 3650]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('streak $days days fits 320px at text scale $scale', (
        tester,
      ) async {
        await _pump(
          tester,
          TodayOverviewSections(
            snapshot: _snapshot(streak: days),
            canExecute: true,
            actions: TodayOverviewActions(
              onAddEvening: () {},
              onAddMorning: () {},
              onOpenPreparationPlan: (_) {},
              onStartPreparationFocus: (_) {},
            ),
          ),
          size: const Size(320, 1200),
          textScaler: TextScaler.linear(scale),
          theme: AppTheme.dark,
        );
        final value = '$days ${days == 1 ? 'day' : 'days'}';
        final count = find.text(value);
        expect(count, findsOneWidget);
        expect(find.textContaining('consecutive'), findsNothing);
        final info = find.byTooltip('Show information about Check-in streak');
        final target = tester.getRect(info);
        expect(target.height, greaterThanOrEqualTo(44));
        expect(target.width, greaterThanOrEqualTo(44));
        expect(target.contains(tester.getCenter(count)), isTrue);
        expect(tester.getSemantics(info).label, 'Check-in streak, $value');
        if (scale == 1) {
          final flame = find.byIcon(AppIcons.localFireDepartmentOutlined);
          expect(
            tester.getCenter(flame).dy,
            closeTo(tester.getCenter(count).dy, 1),
          );
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'check-in keeps its saved day, streak help and Day plan actions',
    (tester) async {
      var morning = 0;
      for (final width in [320.0, 390.0, 1360.0]) {
        await _pump(
          tester,
          TodayOverviewSections(
            snapshot: _snapshot(),
            canExecute: true,
            latestCheckIn: AsyncData(
              DashboardCheckIn(
                entryDate: DateTime(2026, 7, 30),
                mood: 7,
                energy: 6,
                sleepHours: 7.5,
                sleepQuality: 8,
                stress: 3,
              ),
            ),
            actions: TodayOverviewActions(
              onAddEvening: () {},
              onAddMorning: () => morning++,
              onOpenPreparationPlan: (_) {},
              onStartPreparationFocus: (_) {},
            ),
          ),
          size: Size(width, 1200),
          theme: AppTheme.liquidGlass,
        );
        expect(find.text('(Jul 30, 2026)'), findsOneWidget);
        expect(find.text('3 days'), findsOneWidget);
        final date = tester.getRect(find.text('(Jul 30, 2026)'));
        final streak = tester.getRect(find.text('3 days'));
        expect(date.bottom, lessThan(tester.getTopLeft(find.text('Mood')).dy));
        if (width < 1200) {
          expect(streak.bottom, lessThan(date.top));
        } else {
          expect(streak.right, lessThan(date.left));
        }
        final help = find.byTooltip('Show information about Check-in streak');
        await tester.tap(help);
        await tester.pumpAndSettle();
        expect(find.textContaining('48 hours'), findsOneWidget);
        expect(
          tester.getSize(find.textContaining('48 hours')).width,
          greaterThan(200),
        );
        await tester.tap(
          find.byTooltip('Hide information about Check-in streak'),
        );
        await tester.pumpAndSettle();
        final schedule = find.text('Day plan');
        await tester.ensureVisible(schedule);
        await tester.pumpAndSettle();
        final toggle = find.byTooltip('Show information about Day plan');
        final bounds = tester.getRect(toggle);
        expect(bounds.width, greaterThan(44));
        expect(bounds.height, greaterThanOrEqualTo(44));
        expect(
          tester.getSemantics(schedule),
          isSemantics(
            isFocusable: true,
            hasLongPressAction: true,
            label: 'Day plan',
            hint: 'Show information about Day plan',
            isButton: true,
            hasTapAction: true,
            hasExpandedState: true,
            isExpanded: false,
          ),
        );
        await tester.tapAt(bounds.centerLeft + const Offset(2, 0));
        await tester.pumpAndSettle();
        expect(
          find.text("Today's scheduled time blocks, in order."),
          findsOneWidget,
        );
        final openHeading = tester.getSemantics(schedule);
        expect(openHeading.label, 'Day plan');
        expect(openHeading.hint, 'Hide information about Day plan');
        expect(openHeading.rect.size, bounds.size);
        expect(
          tester
              .getSemantics(
                find.byTooltip("Show information about Today's progress"),
              )
              .label,
          "Today's progress, 2/4 completed",
        );
        await tester.tap(find.byTooltip('Hide information about Day plan'));
        await tester.pumpAndSettle();
        expect(
          find.text("Today's scheduled time blocks, in order."),
          findsNothing,
        );
        await _reveal(tester, 'Morning check-in');
        await tester.tap(find.text('Saved'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(morning, 3);
    },
  );

  testWidgets(
    '320px progress and streak controls stay distinct at double text size',
    (tester) async {
      await _pump(
        tester,
        TodayOverviewSections(
          snapshot: _snapshot(),
          canExecute: true,
          actions: TodayOverviewActions(
            onAddMorning: () {},
            onAddEvening: () {},
            onOpenPreparationPlan: (_) {},
            onStartPreparationFocus: (_) {},
          ),
        ),
        theme: AppTheme.liquidGlass,
        size: const Size(320, 1200),
        textScaler: const TextScaler.linear(2),
      );
      final heading = find.byTooltip("Show information about Today's progress");
      final streak = find.byTooltip('Show information about Check-in streak');
      final target = tester.getRect(heading);
      expect(
        target.contains(tester.getCenter(find.text('2/4 completed'))),
        isTrue,
      );
      expect(target.overlaps(tester.getRect(streak)), isFalse);
      await tester.tap(heading);
      await tester.pumpAndSettle();
      expect(find.textContaining('Skipped habits'), findsOneWidget);
      expect(find.textContaining('48 hours'), findsNothing);
      expect(streak, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Today summary precedes capture and agenda actions', (
    tester,
  ) async {
    var morningCalls = 0;
    String? openedPlan;
    await _pump(
      tester,
      TodayOverviewSections(
        snapshot: _snapshot(
          timeline: [
            TodayTimelineItem(
              kind: TodayTimelineKind.preparation,
              id: 'block-1',
              title: 'Mathematics',
              allDay: false,
              startsAt: DateTime(2026, 7, 31, 9),
              endsAt: DateTime(2026, 7, 31, 10),
              planId: 'plan-1',
              state: 'upcoming',
              plannedMinutes: 60,
            ),
          ],
        ),
        canExecute: true,
        latestCheckIn: AsyncData(
          DashboardCheckIn(
            entryDate: DateTime(2026, 7, 30),
            mood: 7,
            energy: 6,
            sleepHours: 7.5,
            sleepQuality: 8,
            stress: 3,
          ),
        ),
        actions: TodayOverviewActions(
          onAddEvening: () {},
          onAddMorning: () => morningCalls += 1,
          onOpenPreparationPlan: (value) => openedPlan = value,
          onStartPreparationFocus: (_) {},
        ),
      ),
    );

    expect(find.text('3 days'), findsOneWidget);
    expect(find.text('2/4 completed'), findsOneWidget);
    expect(find.text('Day plan'), findsOneWidget);
    expect(find.text('Last check-in'), findsOneWidget);
    expect(find.text('(Jul 30, 2026)'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('beat-yesterday')),
        matching: find.byType(ExpansionTile),
      ),
      findsNothing,
    );
    expect(find.textContaining('Mood'), findsOneWidget);
    expect(find.textContaining('Energy'), findsOneWidget);
    expect(find.text('Sleep'), findsOneWidget);
    expect(find.textContaining('Sleep quality'), findsOneWidget);
    expect(find.textContaining('Stress'), findsOneWidget);

    expect(
      tester.getBottomLeft(find.byKey(const ValueKey('beat-yesterday'))).dy,
      lessThan(tester.getTopLeft(find.text('Morning check-in')).dy),
    );

    await _reveal(tester, 'Morning check-in');
    await tester.tap(find.text('Saved'));
    await _reveal(tester, 'Mathematics');
    await tester.tap(find.byTooltip('Open plan'));

    expect(morningCalls, 1);
    expect(openedPlan, 'plan-1');
  });

  testWidgets(
    'streak and progress failures plus latest-check-in loading stay visible without opening information',
    (tester) async {
      const current = TodaySourceState(status: TodaySourceStatus.current);
      await _pump(
        tester,
        TodayOverviewSections(
          snapshot: _snapshot(
            progress: null,
            sourceStates: const TodaySourceStates(
              checkIns: TodaySourceState(
                status: TodaySourceStatus.unavailable,
                message: 'Saved check-ins are temporarily unavailable.',
              ),
              tasks: current,
              habits: current,
              setupCommitments: current,
              preparation: current,
              calendarEvents: current,
              focusSessions: current,
              planner: current,
            ),
          ),
          canExecute: true,
          latestCheckIn: const AsyncLoading<DashboardCheckIn?>(),
          actions: TodayOverviewActions(
            onAddEvening: () {},
            onAddMorning: () {},
            onOpenPreparationPlan: (_) {},
            onStartPreparationFocus: (_) {},
          ),
        ),
        settle: false,
      );

      expect(find.text('Unavailable'), findsOneWidget);
      expect(
        find.text('Saved check-ins are temporarily unavailable.'),
        findsOneWidget,
      );
      expect(find.text('Loading latest check-in…'), findsOneWidget);
      expect(find.text('Progress unavailable'), findsOneWidget);
      expect(find.text('Morning check-in'), findsOneWidget);
      expect(find.text('Evening check-in'), findsOneWidget);
      expect(find.textContaining('48 hours'), findsNothing);
      expect(find.textContaining('Skipped habits'), findsNothing);
    },
  );

  testWidgets('whole missed preparation row opens its exact scheduled block', (
    tester,
  ) async {
    String? startedBlock;
    await _pump(
      tester,
      TodayOverviewSections(
        snapshot: _snapshot(
          timeline: [
            TodayTimelineItem(
              kind: TodayTimelineKind.preparation,
              id: 'block-1',
              title: 'Missed mathematics block',
              allDay: false,
              startsAt: DateTime(2026, 7, 30, 9),
              endsAt: DateTime(2026, 7, 30, 10),
              planId: 'plan-1',
              blockId: 'block-1',
              state: 'missed',
              plannedMinutes: 60,
            ),
          ],
        ),
        canExecute: true,
        actions: TodayOverviewActions(
          onAddEvening: () {},
          onAddMorning: () {},
          onOpenPreparationPlan: (_) {},
          onStartPreparationFocus: (value) => startedBlock = value,
        ),
      ),
    );

    await _reveal(tester, 'Missed mathematics block');
    expect(startedBlock, isNull);
    expect(find.byTooltip('Start focus').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Missed mathematics block'));
    expect(startedBlock, 'block-1');
  });

  testWidgets(
    'mouse and keyboard show only the current Day plan actions and activate directly',
    (tester) async {
      var morning = 0;
      var evening = 0;
      String? started;
      await _pump(
        tester,
        TodayOverviewSections(
          snapshot: _snapshot(
            timeline: [
              TodayTimelineItem(
                kind: TodayTimelineKind.preparation,
                id: 'b1',
                title: 'Systems',
                blockId: 'systems-block',
                planId: 'plan',
                allDay: false,
                plannedMinutes: 45,
                state: 'upcoming',
                startsAt: DateTime(2026, 7, 31, 9),
                endsAt: DateTime(2026, 7, 31, 9, 45),
              ),
            ],
          ),
          canExecute: true,
          actions: TodayOverviewActions(
            onAddMorning: () => morning++,
            onAddEvening: () => evening++,
            onOpenPreparationPlan: (_) {},
            onStartPreparationFocus: (id) => started = id,
          ),
        ),
        size: const Size(1360, 960),
        theme: AppTheme.liquidGlass,
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      final saved = find.text('Saved');
      final title = find.text('Systems');
      final focus = find.byTooltip('Start focus');
      final bounds = tester.getRect(title);
      expect(_opacity(tester, saved), 0);
      expect(focus.hitTestable(), findsNothing);
      await mouse.moveTo(tester.getCenter(find.text('Morning check-in')));
      await tester.pumpAndSettle();
      expect(_opacity(tester, saved), 1);
      expect(morning, 0);
      await tester.tap(find.text('Morning check-in'));
      await tester.pumpAndSettle();
      expect(morning, 0);
      await mouse.moveTo(bounds.center);
      await tester.pumpAndSettle();
      expect(tester.getRect(title), bounds);
      expect(_opacity(tester, saved), 0);
      expect(focus.hitTestable(), findsOneWidget);
      await mouse.moveTo(tester.getCenter(focus));
      await tester.pumpAndSettle();
      await mouse.down(tester.getCenter(focus));
      await mouse.up();
      await tester.pumpAndSettle();
      expect(started, 'systems-block');
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(focus.hitTestable(), findsNothing);
      await mouse.moveTo(bounds.center);
      await tester.pumpAndSettle();
      expect(focus.hitTestable(), findsOneWidget);
      for (var i = 0; i < 10 && _opacity(tester, saved) == 0; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(_opacity(tester, saved), 1);
      expect(focus.hitTestable(), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(morning, 1);
      expect(evening, 0);
    },
  );

  testWidgets(
    '320px reduced motion reveals the plan without changing the target',
    (tester) async {
      String? opened;
      await _pump(
        tester,
        TodayOverviewSections(
          snapshot: _snapshot(
            timeline: [
              TodayTimelineItem(
                id: 'm',
                blockId: 'schedule',
                planId: 'plan',
                title: 'Maths',
                kind: TodayTimelineKind.preparation,
                state: 'upcoming',
                allDay: false,
                startsAt: DateTime(2026, 8, 1, 8),
                endsAt: DateTime(2026, 8, 1, 9),
              ),
            ],
          ),
          canExecute: true,
          actions: TodayOverviewActions(
            onAddMorning: () {},
            onAddEvening: () {},
            onOpenPreparationPlan: (id) => opened = id,
            onStartPreparationFocus: (id) => opened = id,
          ),
        ),
        size: const Size(320, 1300),
        disableAnimations: true,
        textScaler: const TextScaler.linear(2),
      );
      await _reveal(tester, 'Maths');
      expect(opened, isNull);
      await tester.tap(find.byTooltip('Open plan'));
      await tester.pumpAndSettle();
      expect(opened, 'plan');
      await _reveal(tester, 'Maths');
      await tester.tap(find.byTooltip('Start focus'));
      await tester.pumpAndSettle();
      expect(opened, 'schedule');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('whole Focus and Task rows navigate with exact identities', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: SingleChildScrollView(
              child: TodayOverviewSections(
                snapshot: _snapshot(
                  timeline: [
                    TodayTimelineItem(
                      kind: TodayTimelineKind.focusSession,
                      id: 'focus-session-42',
                      title: 'Running focus',
                      allDay: false,
                      startsAt: DateTime(2026, 7, 31, 9),
                      endsAt: DateTime(2026, 7, 31, 10),
                      state: 'active',
                    ),
                    TodayTimelineItem(
                      kind: TodayTimelineKind.taskBlock,
                      id: 'planner-block-7',
                      title: 'Planned reading',
                      allDay: false,
                      startsAt: DateTime(2026, 7, 31, 11),
                      endsAt: DateTime(2026, 7, 31, 11, 30),
                      taskId: 'task-7',
                      plannedMinutes: 30,
                    ),
                  ],
                ),
                canExecute: true,
                actions: TodayOverviewActions(
                  onAddEvening: () {},
                  onAddMorning: () {},
                  onOpenPreparationPlan: (_) {},
                  onStartPreparationFocus: (_) {},
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.deepWork,
          builder: (context, state) =>
              Scaffold(body: Text(state.uri.queryParameters.toString())),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Running focus'));
    await tester.pumpAndSettle();
    await _reveal(tester, 'Running focus');
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(find.textContaining('session_id: focus-session-42'), findsOneWidget);

    router.go('/');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Planned reading'));
    await tester.pumpAndSettle();
    await _reveal(tester, 'Planned reading');
    await tester.tap(find.byTooltip('Start focus'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('source_kind: planner_task_block'),
      findsOneWidget,
    );
    expect(
      find.textContaining('source_block_id: planner-block-7'),
      findsOneWidget,
    );
  });

  for (final width in [390.0, 1100.0]) {
    testWidgets('All tasks use compact completion and keep restore at $width', (
      tester,
    ) async {
      PlanItem task(String id, String status) => PlanItem(
        id: id,
        title: id,
        priority: 'high',
        isCompleted: status == 'done',
        status: status,
      );
      var completed = '';
      var focused = '';
      var plannerOpened = false;
      final restored = <String>[];
      await _pump(
        tester,
        TodayTaskSections(
          snapshot: _snapshot(
            todayTasks: const [],
            allTasks: [
              task('Open task', 'todo'),
              task('Finished task', 'done'),
              task('Cancelled task', 'cancelled'),
            ],
          ),
          commands: TodayCommandState.initial(),
          canExecute: true,
          visibility: const TodayTaskVisibility(
            showAll: true,
            showCompleted: true,
            showCancelled: true,
          ),
          actions: TodayTaskActions(
            onOpenPlanner: () => plannerOpened = true,
            onComplete: (task) => completed = task.id,
            onRestore: (task) => restored.add(task.id),
            onStartFocus: (task) => focused = task.id,
            onToggleAll: () {},
            onToggleCompleted: () {},
            onToggleCancelled: () {},
          ),
        ),
        size: Size(width, 1600),
      );
      final group = find.byKey(const ValueKey('today-all-tasks'));
      expect(
        find.byKey(const ValueKey('dashboard-expansion-control-All tasks')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: group, matching: find.text('Tasks')),
        findsNothing,
      );
      final complete = find.byTooltip('Complete task Open task');
      expect(
        find.descendant(
          of: complete,
          matching: find.byIcon(AppIcons.radioButtonUnchecked),
        ),
        findsOneWidget,
      );
      expect(
        tester.getCenter(complete).dx,
        lessThan(tester.getTopLeft(find.text('Open task')).dx),
      );
      expect(
        find.descendant(of: group, matching: find.byIcon(AppIcons.check)),
        findsNothing,
      );
      await tester.tap(complete);
      await tester.tap(find.byTooltip('Focus on Open task'));
      await tester.tap(find.byTooltip('Restore task Finished task'));
      await tester.tap(find.byTooltip('Restore task Cancelled task'));
      await tester.tap(
        find.descendant(of: group, matching: find.byTooltip('Open Planner')),
      );
      expect(completed, 'Open task');
      expect(focused, 'Open task');
      expect(restored, ['Finished task', 'Cancelled task']);
      expect(plannerOpened, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('320px managed tasks align both actions with ordinary tasks', (
    tester,
  ) async {
    const managed = PlanItem(
      id: 'plan',
      title: 'Review lecture notes',
      priority: 'high',
      isCompleted: false,
      status: 'todo',
      source: 'deadline-plan-v1',
      deadlinePlanId: 'plan',
    );
    const ordinary = PlanItem(
      id: 'task',
      title: 'Return books',
      priority: 'low',
      isCompleted: false,
      status: 'todo',
    );
    final calls = <String>[];
    await _pump(
      tester,
      TodayTaskSections(
        snapshot: _snapshot(
          todayTasks: const [ordinary],
          allTasks: const [managed],
        ),
        commands: TodayCommandState.initial(),
        canExecute: true,
        visibility: const TodayTaskVisibility(
          showAll: true,
          showCompleted: false,
          showCancelled: false,
        ),
        actions: TodayTaskActions(
          onOpenPlanner: () {},
          onComplete: (task) => calls.add('open ${task.id}'),
          onRestore: (_) {},
          onStartFocus: (task) => calls.add('focus ${task.id}'),
          onToggleAll: () {},
          onToggleCompleted: () {},
          onToggleCancelled: () {},
        ),
      ),
      theme: AppTheme.liquidGlass,
      size: const Size(320, 1600),
      textScaler: const TextScaler.linear(2),
    );
    final focus = find.byTooltip('Focus on ${managed.title}');
    final open = find.byTooltip('Open preparation plan');
    final axis = tester
        .getCenter(find.byTooltip('Focus on ${ordinary.title}'))
        .dx;
    expect(tester.getCenter(focus).dx, axis);
    expect(tester.getCenter(open).dx, axis);
    expect(
      tester.getRect(focus).bottom,
      lessThanOrEqualTo(tester.getRect(open).top),
    );
    expect(find.byTooltip('Complete task ${managed.title}'), findsNothing);
    await tester.ensureVisible(open);
    await tester.tap(focus);
    await tester.tap(open);
    expect(calls, ['focus plan', 'open plan']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Task sections expose only their typed action boundary', (
    tester,
  ) async {
    var completedTaskId = '';
    var focusedTaskId = '';
    var toggleAllCalls = 0;
    const task = PlanItem(
      id: 'task-1',
      title: 'Write summary',
      priority: 'high',
      isCompleted: false,
      status: 'todo',
    );
    await _pump(
      tester,
      TodayTaskSections(
        snapshot: _snapshot(todayTasks: const [task], allTasks: const [task]),
        commands: TodayCommandState.initial(),
        canExecute: true,
        visibility: const TodayTaskVisibility(
          showAll: false,
          showCompleted: false,
          showCancelled: false,
        ),
        actions: TodayTaskActions(
          onOpenPlanner: () {},
          onComplete: (value) => completedTaskId = value.id,
          onRestore: (_) {},
          onStartFocus: (value) => focusedTaskId = value.id,
          onToggleAll: () => toggleAllCalls += 1,
          onToggleCompleted: () {},
          onToggleCancelled: () {},
        ),
      ),
    );

    final allTasks = find.byKey(
      const ValueKey('dashboard-expansion-control-All tasks'),
    );
    expect(
      tester.getCenter(allTasks).dx,
      greaterThan(tester.getTopRight(find.text('Tasks')).dx),
    );
    final complete = find.byTooltip('Complete task Write summary');
    expect(
      find.descendant(
        of: complete,
        matching: find.byIcon(AppIcons.radioButtonUnchecked),
      ),
      findsOneWidget,
    );
    expect(
      tester.getCenter(complete).dx,
      lessThan(tester.getTopLeft(find.text('Write summary')).dx),
    );
    expect(find.byIcon(AppIcons.check), findsNothing);
    await tester.tap(find.byTooltip('Focus on Write summary'));
    expect(focusedTaskId, 'task-1');
    await tester.tap(complete);
    await tester.tap(
      find.byKey(const ValueKey('dashboard-expansion-control-All tasks')),
    );

    expect(completedTaskId, 'task-1');
    expect(toggleAllCalls, 1);
  });

  testWidgets('Habit section renders optimistic outcome and delegates undo', (
    tester,
  ) async {
    var undoneHabitId = '';
    const habit = TodayHabit(
      id: 'habit-1',
      title: 'Read',
      cadence: 'daily',
      cadenceLabel: 'Daily',
      weeklyCompleted: 0,
      weeklyTarget: 1,
      setupManaged: false,
    );
    final commands = TodayCommandState.initial().copyWith(
      habitOutcomeOverrides: const {'habit-1': 'completed'},
    );
    await _pump(
      tester,
      TodayHabitSection(
        snapshot: _snapshot(todayHabits: const [habit]),
        commands: commands,
        canExecute: true,
        actions: TodayHabitActions(
          onSetOutcome: (_, __) {},
          onUndo: (value) => undoneHabitId = value.id,
        ),
      ),
    );

    expect(find.byTooltip('Undo outcome'), findsOneWidget);
    expect(find.byTooltip('Complete'), findsNothing);
    await tester.tap(find.byTooltip('Undo outcome'));
    expect(undoneHabitId, 'habit-1');
  });

  testWidgets(
    'weekly review is direct and capability-gated while accordions stay independent',
    (tester) async {
      var weeklyReviewCalls = 0;
      final state = DashboardSupportingState(
        canUseWeeklyReview: true,
        fullWeek: null,
      );
      final actions = DashboardSupportingActions(
        onToggleFullWeek: () {},
        onOpenWeeklyReview: () => weeklyReviewCalls += 1,
        onRetryFullWeek: () {},
        onFullWeekAction: (_) {},
      );

      await _pump(
        tester,
        DashboardSupportingSections(
          fullWeekExpanded: false,
          state: state,
          actions: actions,
        ),
      );

      expect(find.text('Weekly review'), findsOneWidget);
      expect(find.byTooltip('Look back at last week.'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('today-info-control-Weekly review')),
        findsNothing,
      );
      await tester.tap(find.text('Weekly review'));
      expect(weeklyReviewCalls, 1);

      await _pump(
        tester,
        DashboardSupportingSections(
          fullWeekExpanded: false,
          state: DashboardSupportingState(
            canUseWeeklyReview: false,
            fullWeek: null,
          ),
          actions: actions,
        ),
      );
      expect(
        find.byKey(const ValueKey('dashboard-weekly-review')),
        findsNothing,
      );
      expect(find.text('Weekly review'), findsNothing);
    },
  );

  testWidgets('Full week Preparation row exposes its typed action', (
    tester,
  ) async {
    DashboardFullWeekAction? selectedAction;
    final fullWeek = dashboardFullWeekFixture(
      items: [
        dashboardFullWeekTimedItem(
          id: 'block-1',
          category: DashboardFullWeekCategory.preparation,
          localDate: DateTime.utc(2026, 8, 5),
          title: 'Algorithms exam',
          status: DashboardFullWeekItemStatus.completed,
          action: const DashboardFullWeekAction(
            kind: DashboardFullWeekActionKind.openPreparationPlan,
            targetId: 'plan-1',
          ),
        ),
      ],
    );
    await _pump(
      tester,
      DashboardSupportingSections(
        fullWeekExpanded: true,
        state: DashboardSupportingState(
          canUseWeeklyReview: false,
          fullWeek: AsyncData(fullWeek),
        ),
        actions: DashboardSupportingActions(
          onToggleFullWeek: () {},
          onOpenWeeklyReview: () {},
          onRetryFullWeek: () {},
          onFullWeekAction: (value) => selectedAction = value,
        ),
      ),
    );

    await tester.ensureVisible(find.text('Algorithms exam'));
    await tester.tap(find.text('Algorithms exam'));

    expect(selectedAction?.targetId, 'plan-1');
    expect(
      selectedAction?.kind,
      DashboardFullWeekActionKind.openPreparationPlan,
    );
  });

  testWidgets('Full week reports each unavailable source without hiding days', (
    tester,
  ) async {
    final fullWeek = dashboardFullWeekFixture(
      sourceStates: DashboardFullWeekSourceStates(
        setup: DashboardFullWeekSourceState(
          name: 'setup',
          label: 'Setup',
          status: DashboardFullWeekSourceStatus.unavailable,
          message: 'Setup commitments are unavailable.',
        ),
        preparation: dashboardFullWeekCurrentSources.preparation,
        calendar: dashboardFullWeekCurrentSources.calendar,
        focus: dashboardFullWeekCurrentSources.focus,
        tasks: dashboardFullWeekCurrentSources.tasks,
        habits: dashboardFullWeekCurrentSources.habits,
        fixedCommitments: dashboardFullWeekCurrentSources.fixedCommitments,
      ),
    );
    await _pump(
      tester,
      DashboardSupportingSections(
        fullWeekExpanded: true,
        state: DashboardSupportingState(
          canUseWeeklyReview: false,
          fullWeek: AsyncData(fullWeek),
        ),
        actions: DashboardSupportingActions(
          onToggleFullWeek: () {},
          onOpenWeeklyReview: () {},
          onRetryFullWeek: () {},
          onFullWeekAction: (_) {},
        ),
      ),
    );

    expect(
      find.text('Setup: Setup commitments are unavailable.'),
      findsOneWidget,
    );
    expect(find.text('No items from available sources.'), findsOneWidget);
    expect(find.text('Nothing scheduled.'), findsNothing);
  });

  testWidgets('Full week mobile pager shows one day and moves with arrows', (
    tester,
  ) async {
    final projection = dashboardFullWeekFixture(
      localToday: DateTime.utc(2026, 8, 3),
    );

    await _pump(
      tester,
      DashboardFullWeekAgenda(projection: projection, onAction: (_) {}),
      size: const Size(432, 800),
    );
    expect(
      find.byKey(const ValueKey('dashboard-full-week-day-pager')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('dashboard-full-week-day-2026-08-03')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('dashboard-full-week-day-2026-08-04')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('dashboard-full-week-next')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('dashboard-full-week-day-2026-08-04')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('dashboard-full-week-day-2026-08-03')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Full week switches to seven columns only at the 208px threshold',
    (tester) async {
      final projection = dashboardFullWeekFixture(
        localToday: DateTime.utc(2026, 8, 3),
      );
      const threshold =
          dashboardFullWeekMinimumWebCardWidth * 7 +
          dashboardFullWeekDayGap * 6;

      await _pump(
        tester,
        DashboardFullWeekAgenda(projection: projection, onAction: (_) {}),
        size: const Size(threshold + 32, 800),
      );
      expect(
        find.byKey(const ValueKey('dashboard-full-week-day-strip')),
        findsNothing,
      );
      expect(
        tester
            .getSize(
              find.byKey(const ValueKey('dashboard-full-week-day-2026-08-03')),
            )
            .width,
        dashboardFullWeekMinimumWebCardWidth,
      );

      await _pump(
        tester,
        DashboardFullWeekAgenda(projection: projection, onAction: (_) {}),
        size: const Size(threshold + 31, 800),
      );
      expect(
        find.byKey(const ValueKey('dashboard-full-week-day-pager')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dashboard-full-week-day-strip')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Full week mobile pager starts on today and stays in week bounds',
    (tester) async {
      final sundayProjection = dashboardFullWeekFixture(
        localToday: DateTime.utc(2026, 8, 9),
      );
      await _pump(
        tester,
        DashboardFullWeekAgenda(projection: sundayProjection, onAction: (_) {}),
        size: const Size(432, 800),
      );
      expect(
        find.byKey(const ValueKey('dashboard-full-week-day-2026-08-09')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('dashboard-full-week-next')),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const ValueKey('dashboard-full-week-prev')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dashboard-full-week-day-2026-08-08')),
        findsOneWidget,
      );

      final mondayProjection = dashboardFullWeekFixture(
        localToday: DateTime.utc(2026, 8, 3),
      );
      await _pump(
        tester,
        DashboardFullWeekAgenda(
          key: const ValueKey('monday-agenda'),
          projection: mondayProjection,
          onAction: (_) {},
        ),
        size: const Size(432, 800),
      );
      expect(
        find.byKey(const ValueKey('dashboard-full-week-day-2026-08-03')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('dashboard-full-week-prev')),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('dashboard-full-week-next')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('dashboard-full-week-day-2026-08-04')),
        findsOneWidget,
      );
    },
  );

  testWidgets('dense Full week stays uncut at 320px and 200 percent text', (
    tester,
  ) async {
    final items = List.generate(
      7,
      (index) => dashboardFullWeekTimedItem(
        id: 'dense-$index',
        category: DashboardFullWeekCategory.values[index],
        localDate: DateTime.utc(2026, 8, 5),
        title: 'Dense agenda item $index with full readable text',
      ),
    );
    await _pump(
      tester,
      DashboardFullWeekAgenda(
        projection: dashboardFullWeekFixture(items: items),
        onAction: (_) {},
      ),
      size: const Size(320, 900),
      textScaler: const TextScaler.linear(2),
    );

    for (var index = 0; index < items.length; index++) {
      expect(
        find.text('Dense agenda item $index with full readable text'),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Full week delegates every server-approved action identity', (
    tester,
  ) async {
    final actions = [
      const DashboardFullWeekAction(
        kind: DashboardFullWeekActionKind.startPreparationFocus,
        targetId: 'preparation-block',
        sourceKind: 'deadline_plan_block',
      ),
      const DashboardFullWeekAction(
        kind: DashboardFullWeekActionKind.startTaskFocus,
        targetId: 'task-block',
        sourceKind: 'planner_task_block',
      ),
      const DashboardFullWeekAction(
        kind: DashboardFullWeekActionKind.resumeFocus,
        targetId: 'active-focus',
      ),
      const DashboardFullWeekAction(
        kind: DashboardFullWeekActionKind.reflectFocus,
        targetId: 'terminal-focus',
      ),
      const DashboardFullWeekAction(
        kind: DashboardFullWeekActionKind.openPreparationPlan,
        targetId: 'completed-plan',
      ),
      DashboardFullWeekAction(
        kind: DashboardFullWeekActionKind.openHabit,
        targetId: 'habit-today',
        localDate: DateTime.utc(2026, 8, 5),
      ),
    ];
    const categories = [
      DashboardFullWeekCategory.preparation,
      DashboardFullWeekCategory.task,
      DashboardFullWeekCategory.focus,
      DashboardFullWeekCategory.focus,
      DashboardFullWeekCategory.preparation,
      DashboardFullWeekCategory.habit,
    ];
    final items = List.generate(
      actions.length,
      (index) => dashboardFullWeekTimedItem(
        id: actions[index].targetId,
        category: categories[index],
        localDate: DateTime.utc(2026, 8, 5),
        title: 'Agenda action $index',
        action: actions[index],
      ),
    );
    final selected = <DashboardFullWeekAction>[];
    await _pump(
      tester,
      DashboardFullWeekAgenda(
        projection: dashboardFullWeekFixture(items: items),
        onAction: selected.add,
      ),
      size: const Size(900, 1400),
    );

    for (var index = 0; index < actions.length; index++) {
      await tester.tap(find.text('Agenda action $index'));
    }
    expect(selected.map((action) => action.targetId), [
      'preparation-block',
      'task-block',
      'active-focus',
      'terminal-focus',
      'completed-plan',
      'habit-today',
    ]);
  });
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  List<Override> providerOverrides = const [],
  bool settle = true,
  Size size = const Size(900, 1400),
  TextScaler textScaler = TextScaler.noScaling,
  ThemeData? theme,
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: providerOverrides,
      child: MaterialApp(
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: textScaler,
            disableAnimations: disableAnimations,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  }
}

DashboardSnapshot _snapshot({
  List<PlanItem> todayTasks = const [],
  List<PlanItem> allTasks = const [],
  List<TodayHabit> todayHabits = const [],
  List<TodayTimelineItem> timeline = const [],
  TodayProgress? progress = const TodayProgress(completed: 2, total: 4),
  TodaySourceStates? sourceStates,
  int streak = 3,
}) {
  return DashboardSnapshot(
    origin: DashboardOrigin.account,
    loadedAt: DateTime(2026, 7, 31, 9),
    latestCheckIn: null,
    checkInStreakDays: 3,
    todayPlan: allTasks,
    scheduleDays: const [],
    localDate: DateTime(2026, 7, 31),
    checkIns: TodayCheckIns(
      morningSaved: true,
      eveningSaved: false,
      completedDaysStreak: streak,
    ),
    progress: progress,
    todayTasks: todayTasks,
    todayHabits: todayHabits,
    timeline: timeline,
    sourceStates: sourceStates,
    isTodayOverview: true,
  );
}
