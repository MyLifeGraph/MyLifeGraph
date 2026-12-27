import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/theme/app_visual_tokens.dart';
import 'package:my_life_graph/features/dashboard/domain/entities/dashboard_snapshot.dart';
import 'package:my_life_graph/features/dashboard/presentation/widgets/today_summary.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('InstrumentSans')
          ..addFont(rootBundle.load('assets/fonts/InstrumentSans-Medium.ttf'))
          ..addFont(
            rootBundle.load('assets/fonts/InstrumentSans-SemiBold.ttf'),
          ))
        .load();
  });

  for (final width in [320.0, 390.0, 1360.0]) {
    testWidgets(
      'one through five saved readings balance at ${width.toInt()}px',
      (tester) async {
        const expected = [
          ['8/10'],
          ['8/10', '7.5 h'],
          ['8/10', '7.5 h', '7/10'],
          ['6/10', '8/10', '7.5 h', '7/10'],
          ['6/10', '8/10', '4/10', '7.5 h', '7/10'],
        ];
        for (var count = 1; count <= expected.length; count++) {
          final readings = DashboardCheckIn(
            entryDate: _day,
            energy: 8,
            sleepHours: count >= 2 ? 7.5 : null,
            sleepQuality: count >= 3 ? 7 : null,
            mood: count >= 4 ? 6 : null,
            stress: count >= 5 ? 4 : null,
          );
          await _pump(
            tester,
            TodaySummary(snapshot: _snapshot(latest: readings)),
            width: width,
          );
          final values = expected[count - 1];
          expect(
            _rows(tester, values),
            count < 4
                ? [count]
                : count == 4
                ? [2, 2]
                : [3, 2],
          );
          expect(find.text('Mood'), count < 4 ? findsNothing : findsOneWidget);
          expect(
            find.text('Sleep quality'),
            count < 3 ? findsNothing : findsOneWidget,
          );
          expect(find.text('3/7 completed'), findsOneWidget);
          expect(find.text('6 days'), findsOneWidget);
          expect(
            find.byType(CircularProgressIndicator),
            width >= 1200 ? findsOneWidget : findsNothing,
          );
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets('extra metrics balance without an isolated final item', (
    tester,
  ) async {
    for (final count in [6, 7, 8]) {
      final metrics = <TodayMetric>[
        for (var index = 1; index <= count; index++)
          (
            label: 'Value $index',
            value: '$index/10',
            icon: AppIcons.boltOutlined,
            color: AppVisualTokens.liquidGlass.info,
          ),
      ];
      await _pump(tester, TodayMetricGrid(metrics: metrics), width: 320);
      expect(_rows(tester, metrics.map((item) => item.value)), switch (count) {
        6 => [3, 3],
        7 => [3, 2, 2],
        _ => [3, 3, 2],
      });
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'latest values, saved date and independent read states update in place',
    (tester) async {
      final source = StateProvider<AsyncValue<DashboardCheckIn?>>(
        (_) => const AsyncLoading(),
      );
      final latest = DashboardCheckIn(entryDate: _day, energy: 8);
      await _pump(
        tester,
        TodaySummary(
          snapshot: _snapshot(latest: latest),
          latestCheckInSource: source,
        ),
      );
      final state = ProviderScope.containerOf(
        tester.element(find.byType(TodaySummary)),
        listen: false,
      ).read(source.notifier);
      expect(find.text('Loading latest check-in…'), findsOneWidget);
      expect(find.text('Energy'), findsNothing);
      state.state = AsyncData(latest);
      await tester.pumpAndSettle();
      const date = 'Last check-in (Jul 21, 2026)';
      expect(find.text(date), findsNothing);
      final details = find.byTooltip('Show information about $date');
      expect(tester.getSemantics(details).label, contains(date));
      await tester.tap(details);
      await tester.pumpAndSettle();
      expect(find.text(date), findsOneWidget);

      state.state = AsyncData(
        DashboardCheckIn(entryDate: DateTime(2026, 7, 19), mood: 5),
      );
      await tester.pumpAndSettle();
      expect(find.text('Energy'), findsNothing);
      expect(find.text('Mood'), findsOneWidget);
      expect(find.text('(Jul 19, 2026)'), findsOneWidget);
      state.state = AsyncData(DashboardCheckIn(entryDate: _day));
      await tester.pumpAndSettle();
      expect(find.text('No core values saved.'), findsOneWidget);
      state.state = const AsyncData(null);
      await tester.pumpAndSettle();
      expect(find.text('No saved check-in yet.'), findsOneWidget);
      state.state = AsyncError(StateError('read failed'), StackTrace.current);
      await tester.pumpAndSettle();
      expect(find.text('Latest check-in unavailable.'), findsOneWidget);
      expect(find.text('3/7 completed'), findsOneWidget);
      expect(find.text('6 days'), findsOneWidget);
      expect(find.byType(TodayMetricGrid), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'large counts and 200% text keep the same controls in every theme',
    (tester) async {
      for (final id in AppThemeId.values) {
        await _pump(
          tester,
          TodaySummary(
            snapshot: _snapshot(
              latest: DashboardCheckIn(
                entryDate: _day,
                mood: 6,
                energy: 8,
                sleepHours: 7.5,
                sleepQuality: 7,
                stress: 4,
              ),
              progress: const TodayProgress(completed: 140, total: 230),
              days: 3650,
            ),
          ),
          width: 320,
          theme: id,
          scale: 2,
        );
        expect(find.text('140/230 completed'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(find.text('3650 days'), findsOneWidget);
        expect(find.text('Sleep quality'), findsOneWidget);
        for (final topic in ['Check-in streak', "Today's progress"]) {
          final target = find.byTooltip('Show information about $topic');
          expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
          await tester.tap(target);
          await tester.pumpAndSettle();
        }
        expect(find.textContaining('48 hours'), findsOneWidget);
        expect(find.textContaining('Skipped habits'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );
}

List<int> _rows(WidgetTester tester, Iterable<String> labels) {
  final counts = <int, int>{};
  for (final label in labels) {
    final y = tester.getTopLeft(find.text(label)).dy.round();
    counts[y] = (counts[y] ?? 0) + 1;
  }
  return counts.values.toList();
}

final _day = DateTime(2026, 7, 21);

DashboardSnapshot _snapshot({
  required DashboardCheckIn latest,
  TodayProgress progress = const TodayProgress(completed: 3, total: 7),
  int days = 6,
}) => DashboardSnapshot(
  origin: DashboardOrigin.localDemo,
  loadedAt: _day,
  localDate: _day,
  latestCheckIn: latest,
  checkInStreakDays: days,
  todayPlan: const [],
  scheduleDays: const [],
  checkIns: TodayCheckIns(
    morningSaved: true,
    eveningSaved: false,
    completedDaysStreak: days,
  ),
  progress: progress,
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 390,
  double scale = 1,
  AppThemeId theme = AppThemeId.liquidGlass,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.resolve(theme),
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 1400),
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: width >= 1200 ? 150 : 16,
              ),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
