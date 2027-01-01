import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_life_graph/core/navigation/app_routes.dart';
import 'package:my_life_graph/core/widgets/app_card.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/navigation/tab_preview.dart';
import 'package:my_life_graph/composition/today_command_providers.dart';
import 'package:my_life_graph/core/capabilities/app_surface_capabilities.dart';
import 'package:my_life_graph/features/auth/application/profile_local_date_source.dart';
import 'package:my_life_graph/composition/profile_local_date_providers.dart';
import 'package:my_life_graph/features/dashboard/domain/entities/dashboard_snapshot.dart';
import 'package:my_life_graph/features/dashboard/domain/entities/dashboard_full_week.dart';
import 'package:my_life_graph/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:my_life_graph/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:my_life_graph/features/dashboard/presentation/widgets/today_action_sections.dart';
import 'package:my_life_graph/features/dashboard/presentation/widgets/today_overview_sections.dart';
import 'package:my_life_graph/composition/dashboard_providers.dart';
import 'package:my_life_graph/composition/deadline_plan_providers.dart';
import 'package:my_life_graph/features/quick_action/domain/habit_v1.dart';
import 'package:my_life_graph/features/tasks/domain/executable_task.dart';

import 'support/ui_catalog_capture.dart';

import 'support/dashboard_full_week_fixture.dart';

class _ObservedTasks extends UnmodifiableListView<PlanItem> {
  _ObservedTasks(super.source);

  int reads = 0;

  @override
  PlanItem operator [](int index) {
    reads++;
    return super[index];
  }
}

void main() {
  if (captureUiCatalog) setUpAll(loadCatalogFonts);
  testWidgets('returning Today is read-only until its new snapshot arrives', (
    tester,
  ) async {
    final old = _todaySnapshot();
    final preview = TabPreview<DashboardSnapshot>(() => old.localDate!)
      ..remember(old, old.localDate);
    final next = Completer<DashboardSnapshot>();
    await _pumpDashboard(tester, snapshotFuture: next.future, preview: preview);
    TodayOverviewSections section() =>
        tester.widget(find.byType(TodayOverviewSections));
    expect(section().snapshot, same(old));
    expect(section().canExecute, isFalse);
    expect(find.byTooltip('Complete task Due task'), findsNothing);
    expect(find.byTooltip('Focus on Due task'), findsNothing);
    expect(find.text('Skip'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CircularProgressIndicator && widget.value == null,
      ),
      findsNothing,
    );
    final fresh = _todaySnapshot();
    next.complete(fresh);
    await tester.pumpAndSettle();
    expect(section().snapshot, same(fresh));
    expect(section().canExecute, isTrue);
    expect(find.byTooltip('Complete task Due task'), findsOneWidget);
    expect(find.byTooltip('Focus on Due task'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(preview.current, same(fresh));
  });

  testWidgets('failed return drops the Today preview and shows Retry', (
    tester,
  ) async {
    final old = _todaySnapshot();
    final preview = TabPreview<DashboardSnapshot>(() => old.localDate!)
      ..remember(old, old.localDate);
    final next = Completer<DashboardSnapshot>();
    await _pumpDashboard(tester, snapshotFuture: next.future, preview: preview);
    next.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard unavailable'), findsOneWidget);
    expect(preview.current, isNull);
  });

  testWidgets(
    'Today reads full task history once on expansion and never while closed',
    (tester) async {
      final tasks = _ObservedTasks([
        for (var i = 0; i < 250; i++)
          PlanItem(
            id: 'history-$i',
            title: 'Archived $i',
            priority: 'low',
            isCompleted: i.isEven,
            status: i.isEven ? 'done' : 'cancelled',
          ),
      ]);
      await _pumpDashboard(tester, snapshot: _todaySnapshot(allTasks: tasks));
      final initial = tasks.reads;
      await _tapExpansion(tester, const ValueKey('today-all-tasks'));
      final expanded = tasks.reads;
      await _tapExpansion(tester, const ValueKey('today-all-tasks'));
      expect(
        [initial, expanded - initial, tasks.reads - expanded],
        [0, tasks.length, 0],
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('secondary Today reads leave the task list intact', (
    tester,
  ) async {
    var healthReads = 0;
    await _pumpDashboard(
      tester,
      onHealthLoad: () => healthReads++,
      capabilities: const AppSurfaceCapabilities(
        isLocalDemo: false,
        canUseSyncedHabits: true,
        canUseSyncedExecution: true,
        canUseDeadlinePlanner: true,
      ),
    );
    final tasks = find.byType(TodayTaskSections);
    final container = ProviderScope.containerOf(tester.element(tasks));
    final before = tester.widget(tasks);
    await container.refresh(
      dashboardLatestCheckInProvider(DateTime(2026, 7, 21)).future,
    );
    await tester.pumpAndSettle();
    expect(tester.widget(tasks), same(before));
    await container.refresh(examPlanHealthProvider.future);
    await tester.pumpAndSettle();
    expect(healthReads, 2);
    expect(tester.widget(tasks), same(before));
  });

  testWidgets('task disclosure only updates its own section', (tester) async {
    await _pumpDashboard(
      tester,
      snapshot: _todaySnapshot(),
      capabilities: const AppSurfaceCapabilities(
        isLocalDemo: false,
        canUseSyncedHabits: true,
        canUseSyncedExecution: true,
        canUseWeeklyReview: true,
      ),
    );
    await _expandSchedule(tester);
    final button = find.byKey(
      const ValueKey('dashboard-expansion-control-All tasks'),
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    final overview = find.byType(TodayOverviewSections);
    final original = tester.widget(overview);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(tester.widget(overview), same(original));
  });

  testWidgets(
    'Today pull refreshes account reads without opening lazy week or mutating',
    (tester) async {
      final repository = _CountingDashboardRepository(_todaySnapshot());
      var weekReads = 0;
      final refresh = _RecordingProjectionRefresh();
      await _pumpDashboard(
        tester,
        size: const Size(390, 844),
        dashboardRepository: repository,
        projectionRefresh: refresh,
        onFullWeekLoad: () => weekReads++,
      );
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, 320),
      );
      await tester.pumpAndSettle();
      expect(repository.calls, 1);
      expect(weekReads, 0);
      expect(refresh.targetDates, isEmpty);
      expect(find.text('Saved; Today could not reload.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('demo Today pull avoids account command repository', (
    tester,
  ) async {
    final repository = _CountingDashboardRepository(_todaySnapshot());
    await _pumpDashboard(
      tester,
      size: const Size(390, 844),
      dashboardRepository: repository,
      capabilities: const AppSurfaceCapabilities(
        isLocalDemo: true,
        canUseSyncedHabits: false,
      ),
    );
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, 320),
    );
    await tester.pumpAndSettle();
    expect(repository.calls, 0);
    expect(find.text('Saved; Today could not reload.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'All tasks filters dated and undated without changing saved tasks',
    (tester) async {
      final dated = PlanItem(
        id: 'dated',
        title: 'Dated task',
        priority: 'low',
        isCompleted: false,
        status: 'todo',
        source: 'manual',
        deadline: DateTime(2026, 8, 1),
      );
      const undated = PlanItem(
        id: 'undated',
        title: 'Undated task',
        priority: 'low',
        isCompleted: false,
        status: 'todo',
        source: 'manual',
      );
      await _pumpDashboard(
        tester,
        snapshot: _todaySnapshot(allTasks: [dated, undated]),
      );
      await _tapExpansion(tester, const ValueKey('today-all-tasks'));
      expect(find.text('Dated task'), findsOneWidget);
      expect(find.text('Undated task'), findsOneWidget);
      await tester.ensureVisible(find.widgetWithText(FilterChip, 'Dated'));
      await tester.tap(find.widgetWithText(FilterChip, 'Dated'));
      await tester.pumpAndSettle();
      expect(find.text('Dated task'), findsNothing);
      expect(find.text('Undated task'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilterChip, 'Dated'));
      await tester.tap(find.widgetWithText(FilterChip, 'Undated'));
      await tester.pumpAndSettle();
      expect(find.text('Dated task'), findsOneWidget);
      expect(find.text('Undated task'), findsNothing);
    },
  );
  for (final width in [1200.0, 1600.0]) {
    testWidgets('desktop glass aligns day plan and empty lists at $width', (
      tester,
    ) async {
      await _pumpDashboard(
        tester,
        size: Size(width, 1200),
        theme: AppTheme.liquidGlass,
        snapshot: _todaySnapshot(
          timeline: const [],
          todayTasks: const [],
          todayHabits: const [],
          progress: const TodayProgress(completed: 0, total: 2),
          savedCheckIns: false,
        ),
      );
      if (captureUiCatalog) {
        await captureCatalog(tester, 'today-empty-${width.toInt()}');
      }
      final agenda = tester.getRect(find.text('Day plan'));
      final activities = tester.getRect(find.text('Tasks & habits'));
      expect(agenda.top, activities.top);
      expect(agenda.right, lessThan(activities.left));
      expect(
        tester.getTopLeft(find.byType(CircularProgressIndicator)).dx,
        agenda.left,
      );
      expect(find.byType(AppCard), findsNothing);
      expect(find.text('0 days'), findsOneWidget);
      expect(find.text('0/2 completed'), findsOneWidget);
      expect(find.text('No events today'), findsOneWidget);
      expect(find.text('No tasks or habits due today.'), findsOneWidget);
      expect(find.text('Add'), findsNWidgets(2));
      expect(find.text('Add event'), findsOneWidget);
      await _tapInfo(tester, 'Day plan');
      expect(find.textContaining('scheduled time blocks'), findsOneWidget);
      await _tapExpansion(tester, const ValueKey('today-all-tasks'));
      expect(find.text('Future task'), findsOneWidget);
      expect(find.text('Add event'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('desktop glass keeps a full day readable with saved metrics', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      size: const Size(1200, 1600),
      theme: AppTheme.liquidGlass,
      latestCheckIn: DashboardCheckIn(
        entryDate: DateTime(2026, 7, 21),
        mood: 8,
        energy: 7,
        stress: 4,
        sleepHours: 7.5,
        sleepQuality: 9,
      ),
    );
    expect(find.text('Sleep'), findsOneWidget);
    expect(find.text('7.5 h'), findsOneWidget);
    expect(find.text('6 days'), findsOneWidget);
    if (captureUiCatalog) await captureCatalog(tester, 'today-filled');
    final meter = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(meter.value, closeTo(4 / 7, 0.0001));
    expect(find.text('4/7 completed'), findsOneWidget);
    expect(find.text('Add event'), findsNothing);
    expect(find.text('Lecture'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop Today aligns the week links under both columns', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      size: const Size(1800, 2200),
      capabilities: const AppSurfaceCapabilities(
        isLocalDemo: false,
        canUseSyncedHabits: true,
        canUseSyncedExecution: true,
        canUseWeeklyReview: true,
      ),
    );
    final overview = tester.getRect(find.byType(TodayOverviewSections));
    final activities = tester.getRect(
      find.byKey(const ValueKey('today-activities')),
    );
    final week = tester.getRect(
      find.byKey(const ValueKey('dashboard-full-week')),
    );
    final expand = tester.getRect(
      find.byKey(const ValueKey('dashboard-expansion-control-Full week')),
    );
    final review = tester.getRect(
      find.byKey(const ValueKey('dashboard-weekly-review')),
    );
    expect(overview.width, 1080);
    expect(week.width, overview.width);
    expect(week.left, overview.left);
    expect(week.top, greaterThan(overview.bottom));
    expect(activities.right, overview.right);
    expect(expand.left, greaterThan(activities.left));
    expect(expand.right, lessThan(review.left));
    expect(expand.center.dy, review.center.dy);
    expect(review.right, week.right);
  });

  testWidgets('guest Today makes zero Exam Plan Health reads', (tester) async {
    var healthReads = 0;
    await _pumpDashboard(
      tester,
      snapshot: DashboardSnapshot.empty(
        origin: DashboardOrigin.localDemo,
        loadedAt: DateTime(2026, 7, 21, 10),
      ),
      capabilities: const AppSurfaceCapabilities(
        isLocalDemo: true,
        canUseSyncedHabits: false,
        canUseDeadlinePlanner: true,
      ),
      onHealthLoad: () => healthReads += 1,
    );

    expect(healthReads, 0);
    expect(find.byKey(const ValueKey('today-exam-plan-health')), findsNothing);
  });

  testWidgets(
    'Today opens with progress, the day plan, activity lists and week links',
    (tester) async {
      await _pumpDashboard(
        tester,
        snapshot: _todaySnapshot(),
        capabilities: const AppSurfaceCapabilities(
          isLocalDemo: false,
          canUseSyncedHabits: true,
          canUseSyncedExecution: true,
          canUseWeeklyReview: true,
        ),
      );

      await _expandSchedule(tester);
      await tester.ensureVisible(find.text('Completed (1)'));
      await tester.tap(find.text('Completed (1)'));
      await tester.pumpAndSettle();
      expect(find.text("Today's decision"), findsNothing);
      expect(find.text('6 days'), findsOneWidget);
      expect(find.text('4/7 completed'), findsOneWidget);
      expect(find.text('Day plan'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Edit Morning check-in. Saved today.'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Edit Evening check-in. Saved today.'),
        findsOneWidget,
      );
      expect(find.text('Setup commitment'), findsOneWidget);
      expect(find.text('Preparation'), findsOneWidget);
      expect(find.text('20/50 min'), findsOneWidget);
      expect(find.text('Calendar'), findsNWidgets(2));
      expect(find.text('Completed · 30 min'), findsOneWidget);
      expect(
        find.byTooltip('Review Focus session').hitTestable(),
        findsNothing,
      );
      expect(find.text('Tasks'), findsOneWidget);
      expect(find.text('Habits'), findsOneWidget);
      expect(find.text('1/2 done'), findsOneWidget);
      expect(find.text('More'), findsNothing);
      expect(find.text('Weekly review'), findsOneWidget);
      expect(find.text('Recommendations'), findsNothing);
      expect(find.text('Decision feedback history'), findsNothing);
      await _ensureExpansionVisible(
        tester,
        const ValueKey('dashboard-full-week'),
      );
      expect(find.text('Full week'), findsOneWidget);
      expect(find.text('7-day preparation load'), findsNothing);
      expect(find.text('No saved check-in yet.'), findsOneWidget);

      Offset center(String label) => tester.getCenter(find.text(label));
      expect(center('6 days').dy, center('4/7 completed').dy);
      expect(center('4/7 completed').dx, lessThan(center('6 days').dx));
      final positions = [
        '4/7 completed',
        'Day plan',
        'Morning check-in',
        'Lecture',
        'Essay focus',
        'Evening check-in',
        'Tasks',
        'Habits',
        'Full week',
      ].map((label) => center(label).dy).toList();
      expect(positions, orderedEquals([...positions]..sort()));
      expect(center('Full week').dy, center('Weekly review').dy);
      expect(center('Full week').dx, lessThan(center('Weekly review').dx));
    },
  );

  testWidgets(
    'heading explanations start hidden and open and close independently',
    (tester) async {
      await _pumpDashboard(
        tester,
        snapshot: _todaySnapshot(),
        capabilities: const AppSurfaceCapabilities(
          isLocalDemo: false,
          canUseSyncedHabits: true,
          canUseSyncedExecution: true,
          canUseWeeklyReview: true,
        ),
      );

      const disclosures = <String, String>{
        'Check-in streak':
            'Both check-ins count as one day. Catch up within 48 hours after the day ends to keep your streak.',
        'Today\'s progress':
            'Includes both check-ins, today\'s tasks and habits, and confirmed preparation blocks. Skipped habits do not count as completed.',
        'Day plan': 'Today\'s scheduled time blocks, in order.',
        'Tasks': 'Due, overdue, in progress or completed today.',
        'Habits': 'Repeating activities for today.',
      };

      for (final description in disclosures.values) {
        expect(find.text(description), findsNothing);
      }
      expect(find.text('Look back at last week.'), findsNothing);
      expect(find.byTooltip('Look back at last week.'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('today-info-control-Weekly review')),
        findsNothing,
      );

      for (final entry in disclosures.entries) {
        await _tapInfo(tester, entry.key);
        expect(find.text(entry.value), findsOneWidget, reason: entry.key);
        await _tapInfo(tester, entry.key);
        expect(find.text(entry.value), findsNothing, reason: entry.key);
      }

      expect(find.text('Future task'), findsNothing);
      await _tapExpansion(tester, const ValueKey('today-all-tasks'));
      expect(find.text('All tasks'), findsOneWidget);
      expect(find.text('Tasks'), findsOneWidget);
      for (final topic in ['Today', 'All tasks', 'Full week']) {
        expect(find.byKey(ValueKey('today-info-control-$topic')), findsNothing);
      }

      await _tapInfo(tester, 'Check-in streak');
      await _tapInfo(tester, 'Today\'s progress');
      expect(find.text(disclosures['Check-in streak']!), findsOneWidget);
      expect(find.text(disclosures['Today\'s progress']!), findsOneWidget);
      await _tapInfo(tester, 'Check-in streak');
      expect(find.text(disclosures['Check-in streak']!), findsNothing);
      expect(find.text(disclosures['Today\'s progress']!), findsOneWidget);
    },
  );

  testWidgets(
    'holding either week link shows its explanation without opening or reading',
    (tester) async {
      var fullWeekLoads = 0;
      await _pumpDashboard(
        tester,
        snapshot: _todaySnapshot(),
        capabilities: const AppSurfaceCapabilities(
          isLocalDemo: false,
          canUseSyncedHabits: true,
          canUseSyncedExecution: true,
          canUseWeeklyReview: true,
        ),
        onFullWeekLoad: () => fullWeekLoads += 1,
      );

      await _ensureExpansionVisible(
        tester,
        const ValueKey('dashboard-full-week'),
      );
      for (final (label, explanation) in [
        ('Weekly review', 'Look back at last week.'),
        ('Full week', 'Your Monday–Sunday schedule in your account timezone.'),
      ]) {
        final tip = find.text(explanation, findRichText: true);
        expect(tip, findsNothing);
        await tester.longPress(find.text(label));
        await tester.pumpAndSettle();
        expect(tip, findsOneWidget);
        expect(fullWeekLoads, 0);
        expect(tester.takeException(), isNull);
        Tooltip.dismissAllToolTips();
        await tester.pumpAndSettle();
      }

      await _tapExpansion(tester, const ValueKey('dashboard-full-week'));

      expect(fullWeekLoads, 1);
    },
  );

  testWidgets(
    'Full week lazy failure retries only its own provider generation',
    (tester) async {
      var fullWeekLoads = 0;
      await _pumpDashboard(
        tester,
        snapshot: _todaySnapshot(),
        fullWeekLoader: () async {
          fullWeekLoads += 1;
          if (fullWeekLoads == 1) throw StateError('week offline');
          return dashboardFullWeekFixture(
            localToday: DateTime.utc(2026, 7, 21),
          );
        },
        capabilities: const AppSurfaceCapabilities(
          isLocalDemo: false,
          canUseSyncedHabits: true,
          canUseSyncedExecution: true,
        ),
      );

      expect(fullWeekLoads, 0);
      await _tapExpansion(tester, const ValueKey('dashboard-full-week'));
      expect(fullWeekLoads, 1);
      expect(find.text('Full week unavailable'), findsOneWidget);

      final retry = find.descendant(
        of: find.byKey(const ValueKey('dashboard-full-week')),
        matching: find.widgetWithText(TextButton, 'Retry'),
      );
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();

      expect(fullWeekLoads, 2);
      expect(find.text('Full week unavailable'), findsNothing);
      expect(
        find.byKey(const ValueKey('dashboard-full-week-day-pager')),
        findsOneWidget,
      );
    },
  );

  testWidgets('Full week Habit action fails closed after profile midnight', (
    tester,
  ) async {
    final habitAction = DashboardFullWeekAction(
      kind: DashboardFullWeekActionKind.openHabit,
      targetId: 'habit-1',
      localDate: DateTime.utc(2026, 7, 21),
    );
    await _pumpDashboard(
      tester,
      snapshot: _todaySnapshot(),
      fullWeek: dashboardFullWeekFixture(
        localToday: DateTime.utc(2026, 7, 21),
        items: [
          dashboardFullWeekTimedItem(
            id: 'habit-slot-1',
            category: DashboardFullWeekCategory.habit,
            localDate: DateTime.utc(2026, 7, 21),
            title: 'Evening walk',
            action: habitAction,
          ),
        ],
      ),
      profileDateSource: _FixedProfileDateSource(DateTime.utc(2026, 7, 22)),
    );

    await _tapExpansion(tester, const ValueKey('dashboard-full-week'));
    await tester.ensureVisible(find.text('Evening walk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Evening walk'));
    await tester.pumpAndSettle();

    expect(
      find.text('The day changed. Reload Full week before opening this habit.'),
      findsOneWidget,
    );
    expect(find.text('Habit completion'), findsNothing);
  });

  testWidgets('progress failure is honest while the usable agenda remains', (
    tester,
  ) async {
    final snapshot = _todaySnapshot(
      progress: null,
      sourceStates: _sourceStates(
        checkIns: const TodaySourceState(
          status: TodaySourceStatus.unavailable,
          message: 'Check-ins could not be loaded.',
        ),
        tasks: const TodaySourceState(
          status: TodaySourceStatus.unavailable,
          message: 'Tasks could not be loaded.',
        ),
      ),
      todayTasks: const [],
      allTasks: const [],
    );

    await _pumpDashboard(tester, snapshot: snapshot);

    expect(find.text('Progress unavailable'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('Check-ins could not be loaded.'), findsOneWidget);
    expect(find.text('Tasks unavailable'), findsOneWidget);
    expect(find.text('Lecture'), findsOneWidget);
    expect(find.text('Imported seminar'), findsNothing);
    await _expandSchedule(tester);
    expect(find.text('Imported seminar'), findsOneWidget);
    expect(find.bySemanticsLabel('Open Morning check-in'), findsOneWidget);
    expect(find.bySemanticsLabel('Open Evening check-in'), findsOneWidget);
    expect(find.text('Saved'), findsNothing);
    expect(find.text('No tasks or habits due today.'), findsNothing);
    expect(find.text('4/7 completed'), findsNothing);
    expect(
      find.text(
        'Includes both check-ins, today\'s tasks and habits, and confirmed preparation blocks. Skipped habits do not count as completed.',
      ),
      findsNothing,
    );
  });

  testWidgets('Full week remains lazy and independent from weekly review', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      snapshot: _todaySnapshot(),
      latestCheckIn: DashboardCheckIn(
        entryDate: DateTime(2026, 7, 21),
        mood: 7,
        energy: 8,
        sleepHours: 7.5,
        sleepQuality: 6,
        stress: 3,
        hasMorningCapture: true,
        hasEveningCapture: true,
      ),
      fullWeek: dashboardFullWeekFixture(
        localToday: DateTime.utc(2026, 7, 21),
        items: [
          dashboardFullWeekTimedItem(
            id: 'setup-1',
            category: DashboardFullWeekCategory.setup,
            localDate: DateTime.utc(2026, 7, 21),
            title: 'Full-week lecture',
            start: '10:00:00',
            end: '11:00:00',
          ),
        ],
      ),
      capabilities: const AppSurfaceCapabilities(
        isLocalDemo: false,
        canUseSyncedHabits: true,
        canUseSyncedExecution: true,
        canUseDeadlinePlanner: true,
        canUseWeeklyReview: true,
      ),
    );

    expect(find.text('Weekly review'), findsOneWidget);
    expect(find.text('Full-week lecture'), findsNothing);
    expect(
      find.byTooltip('Show information about Last check-in (Jul 21, 2026)'),
      findsOneWidget,
    );
    expect(find.text('Sleep'), findsOneWidget);
    expect(find.text('7.5 h'), findsOneWidget);
    expect(find.text('7-day preparation load'), findsNothing);

    await _tapExpansion(tester, const ValueKey('dashboard-full-week'));

    expect(find.text('Weekly review'), findsOneWidget);
    expect(find.text('Recommendations'), findsNothing);
    expect(find.text('Decision feedback history'), findsNothing);
    expect(find.text('Full week'), findsOneWidget);
    expect(find.text('Full-week lecture'), findsOneWidget);
  });

  testWidgets(
    'All tasks opens managed task details and routes to its plan or Focus',
    (tester) async {
      final snapshot = _todaySnapshot();
      final managed = snapshot.allTasks.singleWhere(
        (task) => task.isDeadlinePlanManaged,
      );
      final commands = _RecordingTaskCommands();
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: DashboardPage()),
          ),
          for (final path in [AppRoutes.preparationPlans, AppRoutes.deepWork])
            GoRoute(
              path: path,
              builder: (_, state) => Scaffold(body: Text(state.uri.toString())),
            ),
        ],
      );
      addTearDown(router.dispose);
      await _pumpDashboard(
        tester,
        snapshot: snapshot,
        taskCommands: commands,
        router: router,
        size: const Size(390, 844),
      );

      expect(find.text('Future task'), findsNothing);
      expect(find.text('Managed preparation task'), findsNothing);

      await _tapExpansion(tester, const ValueKey('today-all-tasks'));

      expect(find.text('Future task'), findsOneWidget);
      expect(find.text('Managed preparation task'), findsOneWidget);
      expect(find.text('Managed by a preparation plan'), findsOneWidget);
      expect(find.byTooltip('Complete task ${managed.title}'), findsNothing);
      await tester.ensureVisible(find.text(managed.title));
      await tester.pumpAndSettle();
      await tester.tap(find.text(managed.title));
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      Finder inSheet(String label) =>
          find.descendant(of: sheet, matching: find.text(label));
      expect(inSheet('Complete'), findsNothing);
      expect(inSheet('Focus'), findsOneWidget);
      await tester.tap(inSheet('Plan'));
      await tester.pumpAndSettle();
      expect(
        find.text('${AppRoutes.preparationPlans}?plan_id=${managed.id}'),
        findsOneWidget,
      );
      router.pop();
      await tester.pumpAndSettle();
      final focus = find.byTooltip('Focus on ${managed.title}');
      await tester.ensureVisible(focus);
      await tester.pumpAndSettle();
      await tester.tap(focus);
      await tester.pumpAndSettle();
      expect(
        find.text(
          '${AppRoutes.deepWork}?target_kind=task&target_id=${managed.id}',
        ),
        findsOneWidget,
      );
      expect(commands.completeCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'desktop task details delegate one completion for the selected task',
    (tester) async {
      final snapshot = _todaySnapshot();
      final commands = _RecordingTaskCommands();
      await _pumpDashboard(
        tester,
        size: const Size(1280, 960),
        snapshot: snapshot,
        taskCommands: commands,
      );
      await tester.tap(find.text('Due task'));
      await tester.pumpAndSettle();
      final dialog = find.byType(Dialog);
      expect(
        find.descendant(of: dialog, matching: find.text('Focus')),
        findsOneWidget,
      );
      expect(commands.completeCalls, 0);
      await tester.tap(
        find.descendant(of: dialog, matching: find.text('Complete')),
      );
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(commands.completedTaskIds, [snapshot.todayTasks.first.id]);
      expect(find.text('Task completed.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Planner blocks stay agenda-only and keep unique target progress',
    (tester) async {
      await _pumpDashboard(
        tester,
        snapshot: _todaySnapshot(
          timeline: [
            TodayTimelineItem(
              kind: TodayTimelineKind.taskBlock,
              id: '90000000-0000-4000-8000-000000000001',
              title: 'Due task',
              allDay: false,
              startsAt: DateTime(2026, 7, 21, 9),
              endsAt: DateTime(2026, 7, 21, 9, 30),
              plannedMinutes: 30,
              taskId: '10000000-0000-4000-8000-000000000001',
            ),
            TodayTimelineItem(
              kind: TodayTimelineKind.taskBlock,
              id: '90000000-0000-4000-8000-000000000002',
              title: 'Due task',
              allDay: false,
              startsAt: DateTime(2026, 7, 21, 10),
              endsAt: DateTime(2026, 7, 21, 10, 30),
              plannedMinutes: 30,
              taskId: '10000000-0000-4000-8000-000000000001',
            ),
            TodayTimelineItem(
              kind: TodayTimelineKind.habitSlot,
              id: '90000000-0000-4000-8000-000000000003',
              title: 'Read',
              allDay: false,
              startsAt: DateTime(2026, 7, 21, 11),
              endsAt: DateTime(2026, 7, 21, 11, 20),
              plannedMinutes: 20,
              habitId: '80000000-0000-4000-8000-000000000001',
            ),
            TodayTimelineItem(
              kind: TodayTimelineKind.manualCommitment,
              id: '90000000-0000-4000-8000-000000000004',
              title: 'Tutoring',
              allDay: false,
              startsAt: DateTime(2026, 7, 21, 12),
              endsAt: DateTime(2026, 7, 21, 13),
              commitmentId: '90000000-0000-4000-8000-000000000004',
            ),
          ],
        ),
      );

      await _expandSchedule(tester);
      expect(find.text('Task'), findsNWidgets(2));
      expect(find.text('Habit'), findsOneWidget);
      expect(find.text('Tutoring'), findsOneWidget);
      expect(find.text('Fixed commitment'), findsOneWidget);
      expect(find.text('4/7 completed'), findsOneWidget);
      expect(find.text('Due task'), findsNWidgets(3));
    },
  );

  testWidgets('small width and 200 percent text keep Today scrollable', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      snapshot: _todaySnapshot(),
      size: const Size(320, 760),
      textScaler: const TextScaler.linear(2),
    );

    await _tapInfo(tester, 'Tasks');
    await _tapExpansion(tester, const ValueKey('today-all-tasks'));

    await tester.ensureVisible(find.text('Habits'));
    await tester.pumpAndSettle();

    expect(find.text('Habits').hitTestable(), findsOneWidget);
    await _tapInfo(tester, 'Habits');
    expect(find.text('Repeating activities for today.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'durable Today task write locks stale projection and retry only reloads',
    (tester) async {
      final snapshot = _todaySnapshot();
      final taskCommands = _RecordingTaskCommands();
      final refresh = _RecordingProjectionRefresh();
      final repository = _FailOnceDashboardRepository(snapshot);

      await _pumpDashboard(
        tester,
        snapshot: snapshot,
        taskCommands: taskCommands,
        projectionRefresh: refresh,
        dashboardRepository: repository,
      );
      await tester.tap(find.byTooltip('Complete task Due task'));
      await tester.pumpAndSettle();

      expect(find.text('Saved; Today could not reload.'), findsWidgets);
      expect(taskCommands.completeCalls, 1);
      expect(refresh.targetDates, ['2026-07-21']);
      expect(find.byTooltip('Complete task Due task'), findsNothing);

      await tester.tap(find.text('Reload Today'));
      await tester.pumpAndSettle();

      expect(find.text('Reload Today'), findsNothing);
      expect(taskCommands.completeCalls, 1);
      expect(repository.calls, 2);
    },
  );

  testWidgets(
    'embedded habit write and refresh use the displayed profile date',
    (tester) async {
      final snapshot = _todaySnapshot(
        todayHabits: const [
          TodayHabit(
            id: '80000000-0000-4000-8000-000000000003',
            title: 'Profile-day habit',
            cadence: 'daily',
            cadenceLabel: 'Daily',
            weeklyCompleted: 0,
            weeklyTarget: 1,
            setupManaged: false,
          ),
        ],
      );
      final habitCommands = _RecordingHabitCommands();
      final refresh = _RecordingProjectionRefresh();

      await _pumpDashboard(
        tester,
        snapshot: snapshot,
        habitCommands: habitCommands,
        projectionRefresh: refresh,
        dashboardRepository: _StaticDashboardRepository(snapshot),
      );
      final complete = find.byTooltip('Complete');
      await tester.ensureVisible(complete);
      await tester.pumpAndSettle();
      await tester.tap(complete);
      await tester.pumpAndSettle();

      expect(habitCommands.targetDates.map(habitDateKey), ['2026-07-21']);
      expect(refresh.targetDates, ['2026-07-21']);
    },
  );

  testWidgets(
    'delayed completion shows the check and progress immediately, failure restores both',
    (tester) async {
      final commands = _RecordingTaskCommands()..gate = Completer<void>();
      await _pumpDashboard(tester, taskCommands: commands);
      await tester.tap(find.byTooltip('Complete task Due task'));
      await tester.pump();
      expect(find.byKey(const ValueKey('pending-Due task')), findsOneWidget);
      expect(find.text('5/7 completed'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is CircularProgressIndicator && w.value == null,
        ),
        findsNothing,
      );
      expect(find.byTooltip('Restore task Due task'), findsNothing);
      commands.gate!.completeError(const TaskCommandException('Not saved'));
      await tester.pumpAndSettle();
      expect(find.text('4/7 completed'), findsOneWidget);
      expect(find.byTooltip('Complete task Due task'), findsOneWidget);
      expect(find.text('Not saved'), findsOneWidget);
    },
  );

  testWidgets(
    'long press deletes only after confirmation and preserves the deletion on failed reload',
    (tester) async {
      final commands = _RecordingTaskCommands();
      await _pumpDashboard(
        tester,
        taskCommands: commands,
        dashboardRepository: _FailOnceDashboardRepository(_todaySnapshot()),
      );
      await tester.longPress(find.text('Due task'));
      await tester.pumpAndSettle();
      expect(find.text('Delete task?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(commands.removed, isEmpty);
      await tester.longPress(find.text('Due task'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(commands.removed, [_todaySnapshot().todayTasks.first.id]);
      expect(find.text('Due task'), findsNothing);
      expect(find.text('Reload Today'), findsOneWidget);
    },
  );

  testWidgets('dashboard load error never substitutes example content', (
    tester,
  ) async {
    await _pumpDashboard(
      tester,
      snapshotFuture: Future<DashboardSnapshot>(
        () => throw StateError('backend unavailable'),
      ),
    );

    expect(find.text('Dashboard unavailable'), findsOneWidget);
    expect(find.byType(TodayOverviewSections), findsNothing);
    expect(find.text('Day plan'), findsNothing);
  });
}

Future<void> _expandSchedule(WidgetTester tester) async {
  final showAll = find.text('Show all (4)');
  await tester.ensureVisible(showAll);
  await tester.tap(showAll);
  await tester.pumpAndSettle();
}

Future<void> _tapExpansion(WidgetTester tester, ValueKey<String> key) async {
  await _ensureExpansionVisible(tester, key);
  final title = _expansionTitle(key);
  final control = find.byKey(ValueKey('dashboard-expansion-control-$title'));
  await tester.tap(control);
  await tester.pumpAndSettle();
}

Future<void> _ensureExpansionVisible(
  WidgetTester tester,
  ValueKey<String> key,
) async {
  final title = _expansionTitle(key);
  final control = find.byKey(ValueKey('dashboard-expansion-control-$title'));
  await tester.scrollUntilVisible(
    control,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

String _expansionTitle(ValueKey<String> key) {
  final title = switch (key.value) {
    'dashboard-full-week' => 'Full week',
    'today-all-tasks' => 'All tasks',
    _ => throw StateError('Unknown expansion key ${key.value}.'),
  };
  return title;
}

Future<void> _tapInfo(WidgetTester tester, String topic) async {
  final control = find.byKey(ValueKey('today-info-control-$topic'));
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
  await tester.tap(control);
  await tester.pumpAndSettle();
}

Future<void> _pumpDashboard(
  WidgetTester tester, {
  GoRouter? router,
  TabPreview<DashboardSnapshot>? preview,
  DashboardSnapshot? snapshot,
  Future<DashboardSnapshot>? snapshotFuture,
  DashboardCheckIn? latestCheckIn,
  DashboardFullWeekProjection? fullWeek,
  Future<DashboardFullWeekProjection> Function()? fullWeekLoader,
  ThemeData? theme,
  Size size = const Size(900, 1500),
  TextScaler textScaler = TextScaler.noScaling,
  TodayTaskCommandPort? taskCommands,
  TodayHabitCommandPort? habitCommands,
  _RecordingProjectionRefresh? projectionRefresh,
  DashboardRepository? dashboardRepository,
  VoidCallback? onFullWeekLoad,
  VoidCallback? onHealthLoad,
  AppSurfaceCapabilities capabilities = const AppSurfaceCapabilities(
    isLocalDemo: false,
    canUseSyncedHabits: true,
    canUseSyncedExecution: true,
  ),
  ProfileLocalDateSource profileDateSource =
      const SessionProfileLocalDateSource(session: null),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  final value = snapshotFuture ?? Future.value(snapshot ?? _todaySnapshot());
  final displayedDate = snapshot?.localDate ?? DateTime(2026, 7, 21);
  final commandRepository =
      dashboardRepository ??
      _StaticDashboardRepository(snapshot ?? _todaySnapshot());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSurfaceCapabilitiesProvider.overrideWithValue(capabilities),
        profileLocalDateSourceProvider.overrideWithValue(profileDateSource),
        dashboardSnapshotProvider.overrideWith((ref) => value),
        examPlanHealthProvider.overrideWith((ref) async {
          onHealthLoad?.call();
          return null;
        }),
        dashboardLatestCheckInProvider(
          displayedDate,
        ).overrideWith((ref) => Future.value(latestCheckIn)),
        dashboardFullWeekProvider(displayedDate).overrideWith((ref) {
          onFullWeekLoad?.call();
          return fullWeekLoader?.call() ??
              Future.value(
                fullWeek ?? DashboardFullWeekProjection.empty(displayedDate),
              );
        }),
        todayCommandControllerProvider.overrideWith(
          (ref) => TodayCommandController(
            taskCommands: taskCommands,
            habitCommands: habitCommands,
            dashboardRepository: commandRepository,
            refreshAfterTask: projectionRefresh?.call ?? (_) async {},
            refreshAfterHabit: projectionRefresh?.call ?? (_) async {},
            onTodayReloaded: () {},
          ),
        ),
      ],
      child: router != null
          ? MaterialApp.router(routerConfig: router)
          : MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
              home: Scaffold(body: DashboardPage(preview: preview)),
            ),
    ),
  );
  if (preview == null) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

class _FixedProfileDateSource implements ProfileLocalDateSource {
  const _FixedProfileDateSource(this.value);

  final DateTime value;

  @override
  String? get timezoneName => 'Europe/Berlin';

  @override
  DateTime dateAt(DateTime instant) => value;

  @override
  String dateKeyAt(DateTime instant) => _key(value);

  @override
  DateTime today() => value;

  @override
  String todayKey() => _key(value);

  String _key(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

DashboardSnapshot _todaySnapshot({
  bool savedCheckIns = true,
  TodayProgress? progress = const TodayProgress(completed: 4, total: 7),
  TodaySourceStates? sourceStates,
  List<PlanItem>? todayTasks,
  List<PlanItem>? allTasks,
  List<TodayTimelineItem>? timeline,
  List<TodayHabit>? todayHabits,
}) {
  const due = PlanItem(
    id: '10000000-0000-4000-8000-000000000001',
    title: 'Due task',
    priority: 'high',
    isCompleted: false,
    status: 'todo',
    source: 'manual',
    todayReason: 'due_today',
  );
  const done = PlanItem(
    id: '10000000-0000-4000-8000-000000000002',
    title: 'Done task',
    priority: 'medium',
    isCompleted: true,
    status: 'done',
    source: 'manual',
    todayReason: 'completed_today',
  );
  const future = PlanItem(
    id: '10000000-0000-4000-8000-000000000003',
    title: 'Future task',
    priority: 'low',
    isCompleted: false,
    status: 'todo',
    source: 'manual',
  );
  const managed = PlanItem(
    id: '10000000-0000-4000-8000-000000000004',
    title: 'Managed preparation task',
    priority: 'medium',
    isCompleted: false,
    status: 'in_progress',
    source: 'deadline-plan-v1',
    deadlinePlanId: '10000000-0000-4000-8000-000000000004',
  );
  final selected = todayTasks ?? const [due, done];
  final all = allTasks ?? const [due, done, future, managed];
  return DashboardSnapshot(
    origin: DashboardOrigin.account,
    loadedAt: DateTime(2026, 7, 21, 10),
    latestCheckIn: null,
    checkInStreakDays: 6,
    todayPlan: all,
    scheduleDays: const [],
    localDate: DateTime(2026, 7, 21),
    timezone: 'Europe/Berlin',
    checkIns: TodayCheckIns(
      morningSaved: savedCheckIns,
      eveningSaved: savedCheckIns,
      completedDaysStreak: savedCheckIns ? 6 : 0,
    ),
    progress: progress,
    todayTasks: selected,
    timeline:
        timeline ??
        [
          TodayTimelineItem(
            kind: TodayTimelineKind.calendarEvent,
            id: '20000000-0000-4000-8000-000000000001',
            title: 'All-day event',
            allDay: true,
            startsOn: DateTime(2026, 7, 21),
            endsOn: DateTime(2026, 7, 22),
            sourceLabel: 'Studies',
          ),
          TodayTimelineItem(
            kind: TodayTimelineKind.setupCommitment,
            id: '30000000-0000-5000-8000-000000000001',
            title: 'Lecture',
            allDay: false,
            startsAt: DateTime(2026, 7, 21, 9),
            endsAt: DateTime(2026, 7, 21, 10),
          ),
          TodayTimelineItem(
            kind: TodayTimelineKind.preparation,
            id: '40000000-0000-4000-8000-000000000001',
            title: 'Mathematics',
            allDay: false,
            startsAt: DateTime(2026, 7, 21, 10),
            endsAt: DateTime(2026, 7, 21, 10, 50),
            planId: '50000000-0000-4000-8000-000000000001',
            blockId: '40000000-0000-4000-8000-000000000001',
            managedTaskId: '50000000-0000-4000-8000-000000000001',
            state: 'partial',
            plannedMinutes: 50,
            creditedTrackedMinutes: 20,
          ),
          TodayTimelineItem(
            kind: TodayTimelineKind.calendarEvent,
            id: '60000000-0000-4000-8000-000000000001',
            title: 'Imported seminar',
            allDay: false,
            startsAt: DateTime(2026, 7, 21, 11),
            endsAt: DateTime(2026, 7, 21, 12),
            sourceLabel: 'Studies',
          ),
          TodayTimelineItem(
            kind: TodayTimelineKind.focusSession,
            id: '70000000-0000-4000-8000-000000000001',
            title: 'Essay focus',
            allDay: false,
            startsAt: DateTime(2026, 7, 21, 12),
            endsAt: DateTime(2026, 7, 21, 12, 30),
            state: 'completed',
            actualMinutes: 30,
          ),
        ],
    todayHabits:
        todayHabits ??
        const [
          TodayHabit(
            id: '80000000-0000-4000-8000-000000000001',
            title: 'Read',
            cadence: 'daily',
            cadenceLabel: 'Daily',
            weeklyCompleted: 1,
            weeklyTarget: 1,
            setupManaged: false,
            outcome: 'completed',
          ),
          TodayHabit(
            id: '80000000-0000-4000-8000-000000000002',
            title: 'Exercise',
            cadence: 'weekly_target',
            cadenceLabel: '3 times per week',
            weeklyCompleted: 1,
            weeklyTarget: 3,
            setupManaged: true,
          ),
        ],
    sourceStates: sourceStates ?? _sourceStates(),
    isTodayOverview: true,
  );
}

TodaySourceStates _sourceStates({
  TodaySourceState checkIns = const TodaySourceState(
    status: TodaySourceStatus.current,
  ),
  TodaySourceState tasks = const TodaySourceState(
    status: TodaySourceStatus.current,
  ),
}) {
  const current = TodaySourceState(status: TodaySourceStatus.current);
  return TodaySourceStates(
    checkIns: checkIns,
    tasks: tasks,
    habits: current,
    setupCommitments: current,
    preparation: current,
    calendarEvents: current,
    focusSessions: current,
    planner: current,
  );
}

class _RecordingTaskCommands implements TodayTaskCommandPort {
  final completedTaskIds = <String>[];
  final removed = <String>[];
  Completer<void>? gate;

  @override
  Future<void> deleteTask(PlanItem task) async {
    removed.add(task.id);
  }

  int get completeCalls => completedTaskIds.length;

  @override
  Future<TaskUndoToken> completeTask(String taskId) async {
    completedTaskIds.add(taskId);
    await gate?.future;
    return TaskUndoToken(
      taskId: taskId,
      status: ExecutableTaskStatus.todo,
      deadline: null,
      completedAt: null,
      cancelledAt: null,
      expectedUpdatedAt: DateTime.utc(2026, 7, 21, 10),
    );
  }

  @override
  Future<TaskUndoToken> cancelTask(String taskId) => throw UnimplementedError();

  @override
  Future<ExecutableTask> createTask({
    required String taskId,
    required ExecutableTaskDraft draft,
  }) => throw UnimplementedError();

  @override
  Future<ExecutableTask> editTask({
    required String taskId,
    required ExecutableTaskDraft draft,
  }) => throw UnimplementedError();

  @override
  Future<TaskUndoToken> postponeTask({
    required String taskId,
    required DateTime newDeadline,
  }) => throw UnimplementedError();

  @override
  Future<ExecutableTask> restoreTask(String taskId) =>
      throw UnimplementedError();

  @override
  Future<ExecutableTask> undo(TaskUndoToken token) =>
      throw UnimplementedError();
}

class _RecordingHabitCommands implements TodayHabitCommandPort {
  final List<DateTime> targetDates = [];

  @override
  Future<void> setOutcome({
    required String habitId,
    required HabitOutcome outcome,
    required DateTime targetDate,
  }) async {
    targetDates.add(targetDate);
  }

  @override
  Future<void> undoOutcome({
    required String habitId,
    required DateTime targetDate,
  }) async {}
}

class _RecordingProjectionRefresh {
  final List<String> targetDates = [];

  Future<void> call(DateTime targetDate) async {
    targetDates.add(habitDateKey(targetDate));
  }
}

class _StaticDashboardRepository implements DashboardRepository {
  const _StaticDashboardRepository(this.snapshot);

  final DashboardSnapshot snapshot;

  @override
  Future<DashboardSnapshot> getSnapshot() async => snapshot;
}

class _CountingDashboardRepository implements DashboardRepository {
  _CountingDashboardRepository(this.snapshot);
  final DashboardSnapshot snapshot;
  int calls = 0;
  @override
  Future<DashboardSnapshot> getSnapshot() async {
    calls++;
    return snapshot;
  }
}

class _FailOnceDashboardRepository implements DashboardRepository {
  _FailOnceDashboardRepository(this.snapshot);

  final DashboardSnapshot snapshot;
  int calls = 0;

  @override
  Future<DashboardSnapshot> getSnapshot() async {
    calls += 1;
    if (calls == 1) {
      throw const DashboardUnavailableException(
        'Today reload failed after commit.',
      );
    }
    return snapshot;
  }
}
