import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/features/planner/domain/planner.dart';
import 'package:my_life_graph/features/planner/presentation/widgets/planner_dialogs.dart';
import 'package:my_life_graph/features/planner/presentation/widgets/planner_sections.dart';

import 'support/ui_catalog_capture.dart';

void main() {
  if (captureUiCatalog) setUpAll(loadCatalogFonts);
  final day = DateTime.now().toUtc().add(const Duration(days: 7));
  const zone = 'Asia/Tokyo';

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> launch(WidgetTester t, Widget page) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 812);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.liquidGlass,
          home: Scaffold(body: page),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  for (final mode in ['none', 'day', 'clock', 'clear']) {
    testWidgets('manual task $mode stays outside automatic planning', (
      t,
    ) async {
      PlannerTaskDraft? saved;
      await launch(
        t,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              saved = await showDialog<PlannerTaskDraft>(
                context: context,
                builder: (_) =>
                    const PlannerTaskDialog(initial: null, timezone: zone),
              );
            },
            child: const Text('New task'),
          ),
        ),
      );
      await tap(t, find.text('New task'));
      await t.enterText(
        find.byKey(const ValueKey('planner-task-title')),
        'Return library books',
      );
      if (mode != 'none') {
        await tap(t, find.text('Add date'));
        Navigator.of(
          t.element(find.byType(DatePickerDialog)),
        ).pop(DateTime(day.year, day.month, day.day));
        await t.pumpAndSettle();
        expect(find.byType(TimePickerDialog), findsNothing);
        expect(find.text('Due by 23:59 · Asia/Tokyo'), findsOneWidget);
        if (mode != 'day') {
          await tap(t, find.text('Add time'));
          Navigator.of(
            t.element(find.byType(TimePickerDialog)),
          ).pop(const TimeOfDay(hour: 8, minute: 15));
          await t.pumpAndSettle();
          expect(find.text('08:15'), findsOneWidget);
          if (mode == 'clear') {
            await tap(t, find.byTooltip('Remove time'));
            expect(find.text('Add time'), findsOneWidget);
            await tap(t, find.byTooltip('Remove date'));
            expect(find.text('Add date'), findsOneWidget);
          }
        }
      }
      if (captureUiCatalog && mode == 'clock') {
        await captureCatalog(t, 'manual-task');
      }
      expect(find.text('Total minutes *'), findsNothing);
      await tap(t, find.text('Review task'));
      expect(saved!.estimatedMinutes, isNull);
      expect(saved!.preferredSessionMinutes, isNull);
      expect(saved!.useStudyRhythm, isFalse);
      expect(saved!.deadlineAt?.toUtc(), switch (mode) {
        'day' => DateTime.utc(day.year, day.month, day.day, 14, 59),
        'clock' => DateTime.utc(day.year, day.month, day.day - 1, 23, 15),
        _ => null,
      });
    });
  }

  testWidgets(
    'unscheduled appointment explicitly becomes a task and keeps location',
    (t) async {
      PlannerTaskDraft? task;
      await launch(
        t,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final result = await showDialog<PlannerCommitmentDraft>(
                context: context,
                builder: (_) => PlannerCommitmentDialog(
                  initial: null,
                  timezone: zone,
                  onUntimed: (v) => task = v,
                ),
              );
              expect(result, isNull);
            },
            child: const Text('Open'),
          ),
        ),
      );
      await tap(t, find.text('Open'));
      await t.enterText(
        find.byKey(const ValueKey('planner-commitment-title')),
        'Meet Mia',
      );
      expect(find.text('Starts *'), findsOneWidget);
      if (captureUiCatalog) await captureCatalog(t, 'manual-event');
      await tap(t, find.text('Add location'));
      await t.enterText(find.byType(TextField).last, 'Café');
      await tap(t, find.text('No fixed time'));
      expect(find.text('Starts *'), findsNothing);
      expect(task, isNull);
      await tap(t, find.text('Review as task'));
      expect(task!.title, 'Meet Mia');
      expect(task!.description, 'Café');
      expect(task!.deadlineAt, isNull);
    },
  );

  testWidgets(
    'deadline is visible even on an empty day in profile time and opens the right task',
    (t) async {
      final task = PlannerUnscheduledTask(
        id: 'a',
        title: 'Return books',
        reason: 'missing_scheduling_inputs',
        expectedUpdatedAt: DateTime.utc(2026),
        description: null,
        priority: 'low',
        estimatedMinutes: null,
        deadlineAt: DateTime.utc(2027, 1, 1, 23, 30),
        preferredSessionMinutes: null,
        useStudyRhythm: false,
      );
      PlannerUnscheduledTask? selected;
      await launch(
        t,
        SingleChildScrollView(
          child: PlannerSevenDaySection(
            timezone: zone,
            days: [
              PlannerDay(localDate: DateTime(2027, 1, 2), items: const []),
            ],
            dueTasks: [task],
            onItemTap: (_) => fail('not a reserved interval'),
            onDue: (value) => selected = value,
          ),
        ),
      );
      expect(find.text('Return books'), findsOneWidget);
      expect(find.textContaining('08:30'), findsOneWidget);
      await tap(t, find.text('Return books'));
      expect(selected, same(task));
      await tap(t, find.byKey(const ValueKey('planner-seven-days-list')));
      expect(find.text('Return books'), findsOneWidget);
    },
  );
}
