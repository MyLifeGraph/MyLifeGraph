import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_life_graph/composition/skillset_providers.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/capabilities/app_surface_capabilities.dart';
import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:my_life_graph/core/widgets/app_surface.dart';
import 'package:my_life_graph/core/widgets/app_backdrop.dart';
import 'package:my_life_graph/features/insights/domain/entities/correlation.dart';
import 'package:my_life_graph/features/insights/domain/entities/insight.dart';
import 'package:my_life_graph/features/insights/domain/entities/personal_patterns.dart';
import 'package:my_life_graph/features/insights/domain/entities/sleep_recommendation.dart';
import 'package:my_life_graph/features/insights/presentation/pages/insights_page.dart';
import 'package:my_life_graph/features/insights/presentation/widgets/insights_skillset_card.dart';
import 'package:my_life_graph/features/insights/presentation/providers/insights_providers.dart';
import 'package:my_life_graph/features/optimization/domain/entities/skillset_profile.dart';
import 'package:my_life_graph/composition/optimization_providers.dart';
import 'support/ui_catalog_capture.dart';
import 'checkin_correlations_test.dart' as checkin;

const _fingerprint =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

class _ObservedReport extends CorrelationReport {
  _ObservedReport({required super.metrics})
    : super(windowDays: 14, points: const [], results: const []);

  int rankings = 0;

  @override
  List<CorrelationResult> get rankedResults {
    rankings++;
    return super.rankedResults;
  }
}

void main() {
  testWidgets('ready account cards do not wait for stored notes', (
    tester,
  ) async {
    final notes = Completer<List<Insight>>();
    final sleep = Completer<SleepRecommendation?>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _realSurfaceOverride(),
          _skillsetSelectionOverride(),
          insightsProvider.overrideWith((_) => notes.future),
          personalPatternsProvider.overrideWith(
            (_) async => _personalPatterns(),
          ),
          sleepRecommendationProvider.overrideWith((_) => sleep.future),
        ],
        child: const MaterialApp(home: Scaffold(body: InsightsPage())),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      find.byKey(const Key('personal-study-pattern-panel')),
      findsOneWidget,
    );
    expect(find.text('Loading sleep recommendation…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pump(const Duration(milliseconds: 280));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    sleep.complete(_sleepRecommendation(SleepRecommendationStatus.ready));
    await tester.pumpAndSettle();
    expect(find.text('Loading sleep recommendation…'), findsNothing);
    expect(find.text('Sleep start'), findsOneWidget);
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    final tab = find.byKey(const Key('insights-advanced-pane-discovered'));
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pump();
    expect(find.text('No stored patterns yet.'), findsNothing);
    notes.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load account insights.'), findsOneWidget);
    expect(find.text('No stored patterns yet.'), findsNothing);
    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();
    expect(find.text('Sleep start'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'optional watch data fails closed independently of the original report',
    () {
      final original = _personalPatterns();
      final parsed = _personalPatterns(
        watch: [
          {'pair': 'steps_mood', 'days': 14, 'count': 15, 'coefficient': 0.99},
          {'pair': 'bad', 'days': 14, 'count': 14, 'coefficient': 0.9},
          {
            'pair': 'rest_energy',
            'days': 14,
            'count': 14,
            'coefficient': double.nan,
          },
        ],
      );
      expect(parsed.watchAssociations, isEmpty);
      expect(parsed.evidenceFingerprint, original.evidenceFingerprint);
      expect(
        parsed.correlationPoints.length,
        original.correlationPoints.length,
      );
    },
  );
  for (final sparse in [true, false]) {
    testWidgets(
      'Watch observations are separate on Overview and Top patterns, sparse=$sparse',
      (tester) async {
        final report = _ObservedReport(
          metrics: sparse ? [] : correlationMetrics,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              _skillsetSelectionOverride(),
              _realSurfaceOverride(),
              insightsProvider.overrideWith((_) async => const []),
              correlationReportProvider.overrideWith((_) async => report),
              personalPatternsProvider.overrideWith(
                (_) async => _personalPatterns(
                  watch: [
                    {
                      'pair': 'steps_mood',
                      'days': 14,
                      'count': 14,
                      'coefficient': 0.75,
                      'consistent': true,
                    },
                    {
                      'pair': 'rest_energy',
                      'days': 14,
                      'count': 8,
                      'coefficient': -0.65,
                      'consistent': false,
                    },
                    {
                      'pair': 'steps_sleep',
                      'days': 30,
                      'count': 20,
                      'coefficient': 0.25,
                      'consistent': false,
                    },
                  ],
                ),
              ),
              sleepRecommendationProvider.overrideWith(
                (_) async =>
                    _sleepRecommendation(SleepRecommendationStatus.ready),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.liquidGlass,
              home: const Scaffold(body: InsightsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Steps & mood'), findsOneWidget);
        expect(find.textContaining('Consistent · 14 days'), findsOneWidget);
        expect(find.textContaining('Exploratory · 8 days'), findsOneWidget);
        expect(find.text('+0.75'), findsOneWidget);
        expect(find.text('−0.65'), findsOneWidget);
        expect(find.byIcon(AppIcons.footprints), findsOneWidget);
        expect(find.byIcon(AppIcons.heartbeat), findsOneWidget);
        final steps = find.byKey(const ValueKey('watch-bar-Steps & mood'));
        final resting = find.byKey(
          const ValueKey('watch-bar-Resting heart rate & energy'),
        );
        expect(steps, findsNothing);
        expect(resting, findsNothing);
        expect(find.textContaining('next night'), findsNothing);
        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Top patterns').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Top patterns').first);
        await tester.pumpAndSettle();
        expect(find.text('Steps & mood'), findsOneWidget);
        Iterable<double?> halves(Finder bar) => tester
            .widgetList<FractionallySizedBox>(
              find.descendant(
                of: bar,
                matching: find.byType(FractionallySizedBox),
              ),
            )
            .map((box) => box.widthFactor);
        expect(halves(steps), [0, .75]);
        expect(halves(resting), [.65, 0]);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 900);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpAndSettle();
        expect(find.text('−0.65'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final sparse in [true, false]) {
    testWidgets(
      'personal cards skip the unused example ranking, sparse=$sparse',
      (tester) async {
        final report = _ObservedReport(
          metrics: sparse ? [] : correlationMetrics,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              _skillsetSelectionOverride(),
              _realSurfaceOverride(),
              insightsProvider.overrideWith((_) async => const []),
              correlationReportProvider.overrideWith((_) async => report),
              personalPatternsProvider.overrideWith(
                (_) async => _personalPatterns(),
              ),
              sleepRecommendationProvider.overrideWith(
                (_) async =>
                    _sleepRecommendation(SleepRecommendationStatus.ready),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.liquidGlass,
              home: const Scaffold(body: InsightsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Overview'), findsOneWidget);
        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Overview'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(report.rankings, 0);
      },
    );
  }

  testWidgets(
    'Overview defers the first Advanced mount and retains it after visiting',
    (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: _loadedOverrides(),
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(body: InsightsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pane = find.byKey(
        const Key('insights-advanced-pane-trend'),
        skipOffstage: false,
      );
      expect(pane, findsNothing);
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      final visited = tester.element(pane);
      await tester.tap(find.text('Overview'));
      await tester.pumpAndSettle();
      expect(tester.element(pane), same(visited));
    },
  );

  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final theme in {
    'glass': AppTheme.liquidGlass,
    'dark': AppTheme.dark,
    'light': AppTheme.light,
    'space': AppTheme.space,
  }.entries) {
    for (final days in [7, 28]) {
      testWidgets(
        'check-in $days-day evidence with optional sparse Focus renders ${theme.key} at 320px/200%',
        (tester) async {
          tester.view.physicalSize = const Size(320, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          if (captureUiCatalog) await loadCatalogFonts();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                _realSurfaceOverride(),
                _skillsetSelectionOverride(),
                insightsProvider.overrideWith((ref) async => const []),
                personalPatternsProvider.overrideWith(
                  (ref) async => checkin.fixture(days, focus: days == 28),
                ),
                sleepRecommendationProvider.overrideWith(
                  (ref) async => _sleepRecommendation(
                    SleepRecommendationStatus.collecting,
                  ),
                ),
              ],
              child: MaterialApp(
                theme: theme.value,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!,
                ),
                home: const Scaffold(body: InsightsPage()),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Your sleep patterns'),
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          expect(
            find.text(
              days == 7
                  ? 'Early patterns · 7 observed days'
                  : 'Consistent observations · 28 observed days',
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          if (captureUiCatalog && theme.key == 'glass') {
            await captureCatalog(tester, 'checkin-only-$days-overview');
          }
          await tester.ensureVisible(find.text('Advanced'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Advanced'));
          await tester.pumpAndSettle();
          // Select a check-in pair even when sparse Focus metrics also exist.
          final scope = ProviderScope.containerOf(
            tester.element(find.byType(InsightsPage)),
          );
          final report = scope.read(correlationReportProvider).requireValue;
          expect(
            report.resultFor('sleep_hours', 'energy_level')!.isCheckInEvidence,
            isTrue,
          );
          if (days == 7) {
            final badge = find.byKey(
              const ValueKey('compare-correlation-badge'),
            );
            await tester.scrollUntilVisible(
              badge,
              150,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            await tester.tap(badge);
            await tester.pumpAndSettle();
            expect(
              find.textContaining('Based on: check-in data.'),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
            await tester.tap(find.text('Close'));
            await tester.pumpAndSettle();
          }
          await tester.scrollUntilVisible(
            find.text('Top patterns').first,
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Top patterns').first);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('90d'),
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('90d'));
          await tester.pumpAndSettle();
          final evidence = find.byTooltip(
            days == 7 ? 'Early patterns' : 'Consistent observations',
          );
          await tester.scrollUntilVisible(
            evidence,
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(evidence);
          await tester.pumpAndSettle();
          expect(
            find.textContaining('Based on: check-in data.'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          if (captureUiCatalog && theme.key == 'glass') {
            await captureCatalog(
              tester,
              'checkin-only-$days-advanced-explanation',
            );
          }
          await tester.tap(find.text('Close'));
          await tester.pumpAndSettle();
        },
      );
    }
  }
  for (final theme in {
    'glass': AppTheme.liquidGlass,
    'dark': AppTheme.dark,
    'light': AppTheme.light,
    'space': AppTheme.space,
  }.entries) {
    for (final mode in ['general', 'checkins', 'focus']) {
      testWidgets(
        'overview observations ${theme.key} $mode remain usable at 320px/200%',
        (tester) async {
          tester.view.physicalSize = const Size(320, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                _realSurfaceOverride(),
                _skillsetSelectionOverride(),
                insightsProvider.overrideWith((_) async => const []),
                correlationReportProvider.overrideWith(
                  (_) async => const CorrelationReport(
                    windowDays: 14,
                    metrics: [],
                    points: [],
                    results: [],
                  ),
                ),
                personalPatternsProvider.overrideWith(
                  (_) async => _earlyPatterns(mode),
                ),
                sleepRecommendationProvider.overrideWith(
                  (_) async => _sleepRecommendation(
                    SleepRecommendationStatus.collecting,
                  ),
                ),
              ],
              child: MaterialApp(
                theme: theme.value,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!,
                ),
                home: const Scaffold(body: InsightsPage()),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(
              mode == 'general'
                  ? 'Study guidance'
                  : mode == 'focus'
                  ? 'Your Focus activity'
                  : 'Your check-ins',
            ),
            findsOneWidget,
          );
          if (mode == 'checkins') {
            expect(find.text('Energy · 7/10 median'), findsOneWidget);
            for (final metric in {
              'Energy · 7/10 median': AppIcons.boltOutlined,
              'Mood · 8/10 median': AppIcons.moodOutlined,
              'Sleep duration · 7h 30m median': AppIcons.bedOutlined,
              'Sleep quality · 8/10 median': AppIcons.starFourOutlined,
            }.entries) {
              expect(
                find.descendant(
                  of: find.byKey(ValueKey('overview-metric-${metric.key}')),
                  matching: find.byIcon(metric.value),
                ),
                findsOneWidget,
              );
            }
          }
          if (mode == 'focus') {
            expect(
              find.text('14 terminal Focus sessions · 7 days'),
              findsOneWidget,
            );
          }
          final evidence = find
              .byWidgetPredicate(
                (widget) =>
                    widget is Tooltip &&
                    widget.message ==
                        (mode == 'general'
                            ? 'General guidance'
                            : 'Early observations'),
              )
              .first;
          final headingPosition = tester.getTopLeft(
            find.text('PERSONAL STUDY PATTERN'),
          );
          final evidencePosition = tester.getTopLeft(evidence);
          await tester.tap(evidence);
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          if (mode != 'general') {
            expect(
              find.textContaining(
                'Based on: ${mode == 'focus' ? 'Focus activity' : 'Check-in data'}.',
              ),
              findsOneWidget,
            );
            expect(find.textContaining('/20)'), findsOneWidget);
          } else {
            expect(
              find.textContaining('Check-in history: 0/7 days'),
              findsOneWidget,
            );
          }
          expect(
            find.textContaining(
              mode == 'general'
                  ? 'not based on your data'
                  : 'Not yet a reliable pattern',
            ),
            findsOneWidget,
          );
          await tester.ensureVisible(find.text('Close'));
          await tester.tap(find.text('Close'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);
          expect(
            tester.getTopLeft(find.text('PERSONAL STUDY PATTERN')),
            headingPosition,
          );
          expect(tester.getTopLeft(evidence), evidencePosition);
          await tester.scrollUntilVisible(
            find.byKey(const Key('sleep-recommendation-collecting')),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(
            find.text(
              mode == 'checkins' ? 'Your sleep observations' : 'Sleep guidance',
            ),
            findsOneWidget,
          );
          if (mode == 'checkins') {
            expect(find.text('Sleep duration · 7h 30m median'), findsOneWidget);
          }
          expect(find.text('Best-supported sleep window'), findsNothing);
          final details = find.descendant(
            of: find.byKey(const Key('sleep-recommendation-collecting')),
            matching: find.byType(ExpansionTile),
          );
          final detailsTitle = find.descendant(
            of: details,
            matching: find.text('Details'),
          );
          await tester.scrollUntilVisible(
            detailsTitle,
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(detailsTitle);
          await tester.pumpAndSettle();
          await tester.tap(detailsTitle);
          await tester.pumpAndSettle();
          final method = find.descendant(
            of: find.byKey(const Key('sleep-recommendation-collecting')),
            matching: find.text('Method & coverage'),
          );
          await tester.ensureVisible(method);
          await tester.pumpAndSettle();
          await tester.tap(method);
          await tester.pumpAndSettle();
          expect(
            find.text(
              mode == 'checkins'
                  ? 'Descriptive observations only; not a stable pattern or a causal conclusion.'
                  : 'General sleep habits, not a personal sleep recommendation.',
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  if (captureUiCatalog) {
    testWidgets('catalog compact Compare', (tester) async {
      await loadCatalogFonts();
      tester.view.physicalSize = const Size(390, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            _skillsetSelectionOverride(),
            _demoSurfaceOverride(),
            insightsProvider.overrideWith((_) async => const []),
            skillsetProfileProvider.overrideWith(
              (_) async => _skillsetProfile(),
            ),
            correlationReportProvider.overrideWith(
              (_) async => CorrelationReport(
                windowDays: 14,
                metrics: correlationMetrics,
                points: [
                  for (var i = 0; i < 14; i++)
                    CorrelationDataPoint(
                      date: DateTime(2026, 7, 1 + i),
                      values: {
                        'sleep_hours': 6 + i / 5,
                        'useful_progress': 2 + i / 5,
                      },
                    ),
                ],
                results: const [
                  CorrelationResult(
                    metricAId: 'sleep_hours',
                    metricBId: 'useful_progress',
                    sampleSize: 14,
                    coefficient: 1,
                    summary:
                        'Example data: longer sleep and higher rated progress appear together. Association does not prove cause.',
                  ),
                ],
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.liquidGlass,
            debugShowCheckedModeBanner: false,
            builder: (context, child) => AppBackdrop(child: child!),
            home: const Scaffold(body: InsightsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Advanced'));
      await captureCatalog(tester, 'compare');
      final details = find.byKey(const ValueKey('compare-method-details'));
      await tester.ensureVisible(details);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: details, matching: find.text('Details')),
      );
      await captureCatalog(tester, 'compare-details');
      expect(tester.takeException(), isNull);
    });
    for (final mode in ['general', 'checkins', 'focus']) {
      testWidgets('catalog overview observations $mode', (tester) async {
        tester.view.physicalSize = const Size(390, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await loadCatalogFonts();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              _realSurfaceOverride(),
              _skillsetSelectionOverride(),
              insightsProvider.overrideWith((_) async => const []),
              correlationReportProvider.overrideWith(
                (_) async => const CorrelationReport(
                  windowDays: 14,
                  metrics: [],
                  points: [],
                  results: [],
                ),
              ),
              personalPatternsProvider.overrideWith(
                (_) async => _earlyPatterns(mode),
              ),
              sleepRecommendationProvider.overrideWith(
                (_) async =>
                    _sleepRecommendation(SleepRecommendationStatus.collecting),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.liquidGlass,
              debugShowCheckedModeBanner: false,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: true),
                child: AppBackdrop(child: child!),
              ),
              home: const Scaffold(body: InsightsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await captureCatalog(tester, 'overview-$mode');
        // Capture the existing tooltip and disclosure; no new app interaction.
        final statusTooltip = find
            .byWidgetPredicate(
              (widget) =>
                  widget is Tooltip &&
                  widget.message ==
                      (mode == 'general'
                          ? 'General guidance'
                          : 'Early observations'),
            )
            .first;
        await tester.tap(statusTooltip);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await captureCatalog(tester, 'overview-$mode-explanation');
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        final sleepTooltip = find
            .descendant(
              of: find.byKey(const Key('sleep-recommendation-collecting')),
              matching: find.byType(Tooltip),
            )
            .first;
        await tester.ensureVisible(sleepTooltip);
        await tester.tap(sleepTooltip);
        await tester.pumpAndSettle();
        await captureCatalog(tester, 'overview-$mode-sleep-explanation');
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
        await tester.longPress(statusTooltip);
        await tester.pump(const Duration(milliseconds: 200));
        await captureCatalog(tester, 'overview-$mode-tooltip');
        Tooltip.dismissAllToolTips();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Details').first);
        await tester.pumpAndSettle();
        await captureCatalog(tester, 'overview-$mode-details');
        expect(tester.takeException(), isNull);
      });
    }
  }
  for (final scenario in ['stable-empty', 'pattern-error', 'sleep-disabled']) {
    testWidgets('Overview evidence remains independent: $scenario', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            _realSurfaceOverride(),
            _skillsetSelectionOverride(),
            insightsProvider.overrideWith((_) async => const []),
            correlationReportProvider.overrideWith(
              (_) async => const CorrelationReport(
                windowDays: 14,
                metrics: [],
                points: [],
                results: [],
              ),
            ),
            personalPatternsProvider.overrideWith((_) async {
              if (scenario == 'pattern-error') {
                throw StateError('controlled failure');
              }
              return _earlyPatterns(
                'checkins',
                status: scenario == 'stable-empty'
                    ? PersonalPatternsStatus.stable
                    : PersonalPatternsStatus.collecting,
              );
            }),
            sleepRecommendationProvider.overrideWith(
              (_) async => _sleepRecommendation(
                scenario == 'sleep-disabled'
                    ? SleepRecommendationStatus.disabled
                    : SleepRecommendationStatus.collecting,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.liquidGlass,
            home: const Scaffold(body: InsightsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (scenario == 'stable-empty') {
        expect(find.text('Your check-ins'), findsOneWidget);
        expect(find.text('Stable'), findsNothing);
        expect(find.text('Median · 7 observed days'), findsNWidgets(2));
      } else if (scenario == 'pattern-error') {
        expect(
          find.byKey(const Key('personal-study-pattern-error')),
          findsOneWidget,
        );
        expect(find.text('Your sleep observations'), findsNothing);
        expect(find.text('No stable window yet'), findsOneWidget);
      } else {
        expect(
          find.byKey(const Key('sleep-recommendation-disabled')),
          findsOneWidget,
        );
        expect(find.text('Your sleep observations'), findsNothing);
        expect(find.text('Disabled'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
  for (final failingRead in ['insights', 'correlations']) {
    for (final sparse in [true, false]) {
      for (final largeText in [false, true]) {
        testWidgets(
          'failed Insights pull keeps prior content and exposes retry: $failingRead sparse=$sparse largeText=$largeText',
          (tester) async {
            tester.view.physicalSize = Size(largeText ? 320 : 390, 844);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            var insightReads = 0;
            var reportReads = 0;
            final report = CorrelationReport(
              windowDays: 14,
              metrics: sparse ? const [] : correlationMetrics,
              points: const [],
              results: const [],
            );
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  _demoSurfaceOverride(),
                  _skillsetSelectionOverride(),
                  insightsProvider.overrideWith((_) async {
                    insightReads++;
                    if (failingRead == 'insights' && insightReads == 2) {
                      throw StateError('controlled refresh failure');
                    }
                    return const [];
                  }),
                  correlationReportProvider.overrideWith((_) async {
                    reportReads++;
                    if (failingRead == 'correlations' && reportReads == 2) {
                      throw StateError('controlled refresh failure');
                    }
                    return report;
                  }),
                  personalPatternsProvider.overrideWith((_) async => null),
                  sleepRecommendationProvider.overrideWith((_) async => null),
                  skillsetProfileProvider.overrideWith(
                    (_) async => _skillsetProfile(),
                  ),
                ],
                child: MaterialApp(
                  theme: AppTheme.liquidGlass,
                  home: const Scaffold(body: InsightsPage()),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(largeText ? 2 : 1),
                    ),
                    child: child!,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text('Advanced'));
            await tester.pumpAndSettle();
            final pageScroll = find
                .descendant(
                  of: find.byType(CustomScrollView).first,
                  matching: find.byType(Scrollable),
                )
                .first;
            tester.state<ScrollableState>(pageScroll).position.jumpTo(0);
            await tester.pumpAndSettle();
            final container = ProviderScope.containerOf(
              tester.element(find.byType(InsightsPage)),
            );
            final before = container
                .read(correlationReportProvider)
                .requireValue;

            await tester.drag(
              find.byType(CustomScrollView).first,
              const Offset(0, 320),
            );
            await tester.pumpAndSettle();

            expect(insightReads, 2);
            expect(reportReads, 2);
            expect(find.byType(RefreshProgressIndicator), findsNothing);
            expect(
              find.byKey(const Key('insights-view-toggle')),
              findsOneWidget,
            );
            expect(
              tester
                  .widget<SegmentedButton>(
                    find.byKey(const Key('insights-view-toggle')),
                  )
                  .selected
                  .single
                  .toString(),
              contains('advanced'),
            );
            expect(
              container.read(correlationReportProvider).valueOrNull,
              same(before),
            );
            expect(
              find.text('Could not load account insights.'),
              findsOneWidget,
            );
            expect(
              find.widgetWithText(OutlinedButton, 'Retry'),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);

            final retry = find.widgetWithText(OutlinedButton, 'Retry');
            await Scrollable.ensureVisible(
              tester.element(retry),
              alignment: .5,
            );
            await tester.pumpAndSettle();
            expect(retry.hitTestable(), findsOneWidget);
            await tester.tap(retry);
            await tester.pumpAndSettle();
            expect(insightReads, 3);
            expect(reportReads, 3);
            expect(find.text('Could not load account insights.'), findsNothing);
            expect(
              find.byKey(const Key('insights-view-toggle')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
  for (final sparse in [true, false]) {
    testWidgets(
      'mobile pull awaits Insights reads and retains filters; sparse=$sparse',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final pending = Completer<CorrelationReport>();
        var reads = 0, patternReads = 0, sleepReads = 0;
        final report = CorrelationReport(
          windowDays: 30,
          metrics: sparse ? const [] : correlationMetrics,
          points: const [],
          results: const [],
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              _demoSurfaceOverride(),
              _skillsetSelectionOverride(),
              insightsProvider.overrideWith((_) async => const []),
              correlationReportProvider.overrideWith(
                (_) async => ++reads == 1 ? report : pending.future,
              ),
              personalPatternsProvider.overrideWith((_) async {
                patternReads++;
                return null;
              }),
              sleepRecommendationProvider.overrideWith((_) async {
                sleepReads++;
                return null;
              }),
              skillsetProfileProvider.overrideWith(
                (_) async => _skillsetProfile(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.liquidGlass,
              home: const Scaffold(body: InsightsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byTooltip('Refresh correlations'), findsNothing);
        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, 320),
        );
        for (var i = 0; i < 10 && reads < 2; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(reads, 2);
        expect(patternReads, 2);
        expect(sleepReads, 2);
        expect(find.byType(RefreshProgressIndicator), findsOneWidget);
        pending.complete(report);
        await tester.pumpAndSettle();
        expect(find.byType(RefreshProgressIndicator), findsNothing);
        expect(
          tester
              .widget<SegmentedButton>(
                find
                    .byWidgetPredicate((widget) => widget is SegmentedButton)
                    .first,
              )
              .selected
              .single
              .toString(),
          contains('advanced'),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'sparse Compare advances the shared window without promising data',
    (tester) async {
      tester.view.physicalSize = const Size(360, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(
        overrides: [
          _skillsetSelectionOverride(),
          _demoSurfaceOverride(),
          insightsProvider.overrideWith((_) async => const []),
          skillsetProfileProvider.overrideWith((_) async => _skillsetProfile()),
          correlationReportProvider.overrideWith(
            (ref) async => CorrelationReport(
              windowDays: ref.watch(insightsWindowDaysProvider),
              metrics: correlationMetrics,
              points: const [],
              results: const [
                CorrelationResult(
                  metricAId: 'sleep_hours',
                  metricBId: 'useful_progress',
                  sampleSize: 3,
                  status: CorrelationStatus.notEnoughData,
                  summary: 'Need at least 7 shared days.',
                ),
              ],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(body: InsightsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      expect(find.text('Previous-night sleep (Recovery)'), findsWidgets);
      expect(find.text('Previous-night sleep · Recovery'), findsNothing);
      final expand = find.text('Longer period');
      await tester.ensureVisible(expand);
      final badge = tester.getRect(
        find.byKey(const ValueKey('compare-correlation-badge')),
      );
      expect(badge.width, lessThanOrEqualTo(360));
      expect(badge.top, lessThan(tester.getRect(expand).top));
      await tester.tap(expand);
      await tester.pumpAndSettle();
      expect(container.read(insightsWindowDaysProvider), 30);
      container.read(insightsWindowDaysProvider.notifier).state = 90;
      await tester.pumpAndSettle();
      expect(expand, findsNothing);
      expect(find.text('Need at least 7 shared days.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'Compare value stays compact across all windows at text scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final container = ProviderContainer(
          overrides: [
            _skillsetSelectionOverride(),
            _demoSurfaceOverride(),
            insightsProvider.overrideWith((_) async => const []),
            skillsetProfileProvider.overrideWith(
              (_) async => _skillsetProfile(),
            ),
            correlationReportProvider.overrideWith(
              (ref) async => CorrelationReport(
                windowDays: ref.watch(insightsWindowDaysProvider),
                metrics: correlationMetrics,
                points: const [],
                results: const [
                  CorrelationResult(
                    metricAId: 'sleep_hours',
                    metricBId: 'useful_progress',
                    sampleSize: 16,
                    coefficient: .65,
                    summary:
                        'These signals moderately move together in this window.',
                  ),
                ],
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.dark,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const Scaffold(body: InsightsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
        for (final days in [7, 14, 30, 90]) {
          container.read(insightsWindowDaysProvider.notifier).state = days;
          await tester.pumpAndSettle();
          final badgeFinder = find.byKey(
            const ValueKey('compare-correlation-badge'),
          );
          await tester.ensureVisible(badgeFinder);
          final badge = tester.getRect(badgeFinder);
          expect(find.text('0.65'), findsOneWidget);
          expect(badge.width, lessThanOrEqualTo(360));
          expect(find.text('Relationship'), findsOneWidget);
          final details = find.byKey(const ValueKey('compare-method-details'));
          await tester.ensureVisible(details);
          await tester.pumpAndSettle();
          await tester.tap(
            find.descendant(of: details, matching: find.text('Details')),
          );
          await tester.pumpAndSettle();
          expect(
            find.text('These signals moderately move together in this window.'),
            findsOneWidget,
          );
          await tester.tap(
            find.descendant(of: details, matching: find.text('Details')),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
  testWidgets('Top patterns marks negative coefficients and arrows red', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _demoSurfaceOverride(),
          insightsProvider.overrideWith((_) async => const []),
          skillsetProfileProvider.overrideWith((_) async => _skillsetProfile()),
          correlationReportProvider.overrideWith(
            (_) async => CorrelationReport(
              windowDays: 30,
              metrics: correlationMetrics,
              points: const [],
              results: const [
                CorrelationResult(
                  metricAId: 'sleep_hours',
                  metricBId: 'energy_level',
                  sampleSize: 20,
                  coefficient: -.8,
                  summary: 'Descriptive association',
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    final tab = find.byKey(const Key('insights-advanced-pane-topPatterns'));
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
    expect(find.text('Strong negative'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('-0.80')).style!.color,
      AppTheme.dark.colorScheme.error,
    );
    expect(
      tester.widget<Icon>(find.byIcon(AppIcons.trendingDown)).color,
      AppTheme.dark.colorScheme.error,
    );
    expect(tester.takeException(), isNull);
  });
  for (final sparse in [false, true]) {
    for (final width in [390.0, 1280.0]) {
      testWidgets(
        'Advanced windows are available across relevant tabs: sparse=$sparse width=$width',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final showPage = ValueNotifier(true);
          addTearDown(showPage.dispose);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                _skillsetSelectionOverride(),
                _demoSurfaceOverride(),
                insightsProvider.overrideWith((ref) async => const []),
                skillsetProfileProvider.overrideWith(
                  (ref) async => _skillsetProfile(),
                ),
                correlationReportProvider.overrideWith(
                  (ref) async => CorrelationReport(
                    windowDays: ref.watch(insightsWindowDaysProvider),
                    metrics: sparse ? [] : correlationMetrics,
                    points: const [],
                    results: const [],
                  ),
                ),
              ],
              child: MaterialApp(
                theme: AppTheme.dark,
                home: Scaffold(
                  body: ValueListenableBuilder<bool>(
                    valueListenable: showPage,
                    builder: (_, show, _) =>
                        show ? const InsightsPage() : const SizedBox(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Advanced'));
          await tester.tap(find.text('Advanced').hitTestable());
          await tester.pumpAndSettle();
          final container = ProviderScope.containerOf(
            tester.element(find.byType(InsightsPage)),
          );
          final strip = find.byKey(const Key('insights-advanced-pane-tabs'));
          final stripScroll = find.descendant(
            of: strip,
            matching: find.byType(SingleChildScrollView),
          );
          expect(
            tester.getTopLeft(stripScroll).dx,
            tester.getTopLeft(strip).dx + 4,
          );
          if (width == 390) {
            expect(find.byTooltip('More tabs'), findsOneWidget);
            expect(find.byTooltip('Previous tabs'), findsNothing);
            await tester.tap(find.byTooltip('More tabs'));
            await tester.pumpAndSettle();
            expect(find.byTooltip('Previous tabs'), findsOneWidget);
            expect(
              tester.getTopLeft(stripScroll).dx,
              tester.getTopRight(find.byTooltip('Previous tabs')).dx,
            );
            await tester.tap(find.byTooltip('Previous tabs'));
            await tester.pumpAndSettle();
            expect(find.byTooltip('Previous tabs'), findsNothing);
            expect(
              tester.getTopLeft(stripScroll).dx,
              tester.getTopLeft(strip).dx + 4,
            );
            for (
              var step = 0;
              step < 8 && find.byTooltip('More tabs').evaluate().isNotEmpty;
              step++
            ) {
              await tester.tap(find.byTooltip('More tabs'));
              await tester.pumpAndSettle();
            }
            expect(find.byTooltip('More tabs'), findsNothing);
            expect(
              tester.getTopRight(stripScroll).dx,
              tester.getTopRight(strip).dx - 4,
            );
            final scrollable = tester.state<ScrollableState>(
              find.descendant(
                of: stripScroll,
                matching: find.byType(Scrollable),
              ),
            );
            scrollable.position.jumpTo(0);
            await tester.pumpAndSettle();
            await tester.tap(find.byTooltip('More tabs'));
            await tester.pumpAndSettle();
            // One final click must reclaim the arrow's space, not require a
            // second click just to expose the last few pixels of Discovered.
            final position = tester
                .state<ScrollableState>(
                  find.descendant(
                    of: stripScroll,
                    matching: find.byType(Scrollable),
                  ),
                )
                .position;
            final step = (position.viewportDimension + 96) * .65;
            position.jumpTo(position.maxScrollExtent - step - 24);
            await tester.pumpAndSettle();
            await tester.tap(find.byTooltip('More tabs'));
            await tester.pumpAndSettle();
            expect(find.byTooltip('More tabs'), findsNothing);
            expect(
              tester
                  .getTopRight(
                    find.byKey(const Key('insights-advanced-pane-discovered')),
                  )
                  .dx,
              lessThanOrEqualTo(tester.getTopRight(stripScroll).dx + 1),
            );
          } else {
            expect(find.byTooltip('More tabs'), findsNothing);
            expect(find.byTooltip('Previous tabs'), findsNothing);
          }
          var selected = 14;
          for (final pane in [
            'compare',
            'topPatterns',
            'trend',
            'skillset',
            'matrix',
          ]) {
            final tab = find.byKey(Key('insights-advanced-pane-$pane'));
            await tester.ensureVisible(tab);
            await tester.pumpAndSettle();
            await tester.tap(tab);
            await tester.pumpAndSettle();
            expect(container.read(insightsWindowDaysProvider), selected);
            for (final days in [7, 14, 30, 90]) {
              expect(find.text('${days}d'), findsOneWidget);
            }
            if (pane == 'skillset') {
              expect(
                tester.getBottomLeft(find.text('7d')).dy,
                lessThan(
                  tester.getTopLeft(find.byType(InsightsSkillsetCard)).dy,
                ),
              );
            }
            selected = selected == 30 ? 90 : 30;
            final choice = find.text('${selected}d');
            await tester.ensureVisible(choice);
            await tester.pumpAndSettle();
            await tester.tap(choice);
            await tester.pumpAndSettle();
            expect(container.read(insightsWindowDaysProvider), selected);
          }
          final discovered = find.byKey(
            const Key('insights-advanced-pane-discovered'),
          );
          await tester.ensureVisible(discovered);
          await tester.pumpAndSettle();
          await tester.tap(discovered);
          await tester.pumpAndSettle();
          expect(find.text('30d'), findsNothing);
          final skillsetTab = find.byKey(
            const Key('insights-advanced-pane-skillset'),
          );
          await tester.ensureVisible(skillsetTab);
          await tester.pumpAndSettle();
          await tester.tap(skillsetTab);
          await tester.pumpAndSettle();
          showPage.value = false;
          await tester.pumpAndSettle();
          expect(find.byType(InsightsPage), findsNothing);
          showPage.value = true;
          await tester.pumpAndSettle();
          // Route state was disposed, but both view choices survive.
          expect(find.byType(InsightsSkillsetCard), findsOneWidget);
          expect(container.read(insightsWindowDaysProvider), selected);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  for (final sparse in [false, true]) {
    testWidgets(
      'Skillset tab is ordered and retains dimensions, sparse=$sparse',
      (tester) async {
        tester.view
          ..physicalSize = Size(sparse ? 320 : 1280, 960)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              _skillsetSelectionOverride(),
              _realSurfaceOverride(),
              insightsProvider.overrideWith((ref) async => const []),
              correlationReportProvider.overrideWith(
                (ref) async => CorrelationReport(
                  windowDays: 14,
                  metrics: sparse ? [] : correlationMetrics,
                  points: const [],
                  results: const [],
                ),
              ),
              personalPatternsProvider.overrideWith(
                (ref) async => _personalPatterns(),
              ),
              sleepRecommendationProvider.overrideWith(
                (ref) async =>
                    _sleepRecommendation(SleepRecommendationStatus.ready),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.dark,
              home: const Scaffold(body: InsightsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
        final tabs = find.byKey(const Key('insights-advanced-pane-tabs'));
        expect(
          tester
              .widgetList<Text>(
                find.descendant(of: tabs, matching: find.byType(Text)),
              )
              .map((text) => text.data),
          [
            'Compare',
            'Top patterns',
            'Trend overlay',
            'Skillset',
            'Past',
            'Matrix',
            'Discovered',
          ],
        );
        final skillsetTab = find.byKey(
          const Key('insights-advanced-pane-skillset'),
        );
        await tester.ensureVisible(skillsetTab);
        await tester.pumpAndSettle();
        await tester.tap(skillsetTab);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('skillset-empty')), findsOneWidget);
        await tester.ensureVisible(find.text('Dimensions (11)'));
        await tester.tap(find.text('Dimensions (11)'));
        await tester.pumpAndSettle();
        tester
            .widget<CheckboxListTile>(
              find.byKey(const ValueKey('skillset-select-mood')),
            )
            .onChanged!(false);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Overview'));
        await tester.tap(find.text('Overview'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
        expect(find.text('Dimensions (10)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final sparse in [false, true]) {
    testWidgets(
      'Overview and Advanced separate content at 320px, sparse=$sparse',
      (tester) async {
        tester.view
          ..physicalSize = const Size(320, 900)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              _skillsetSelectionOverride(),
              _realSurfaceOverride(),
              insightsProvider.overrideWith((ref) async => const []),
              correlationReportProvider.overrideWith(
                (ref) async => CorrelationReport(
                  windowDays: 14,
                  metrics: sparse ? [] : correlationMetrics,
                  points: const [],
                  results: const [],
                ),
              ),
              personalPatternsProvider.overrideWith(
                (ref) async => _personalPatterns(),
              ),
              sleepRecommendationProvider.overrideWith(
                (ref) async =>
                    _sleepRecommendation(SleepRecommendationStatus.ready),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.dark,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: const Scaffold(body: InsightsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('personal-study-pattern-panel')),
          findsOneWidget,
        );
        expect(find.text('Not enough signals yet'), findsNothing);
        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('personal-study-pattern-panel')),
          findsNothing,
        );
        expect(
          sparse
              ? find.text('Not enough signals yet')
              : find.byKey(const Key('insights-advanced-pane-compare')),
          findsOneWidget,
        );
        await tester.tap(find.text('Overview'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('personal-study-pattern-panel')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a single day in Trend shows a point without a trend line', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _loadedOverrides(
          points: [
            CorrelationDataPoint(
              date: DateTime.utc(2026, 9, 1),
              values: const {'sleep_hours': 7, 'energy_level': 4},
            ),
          ],
        ),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    final tab = find.byKey(const Key('insights-advanced-pane-trend'));
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
    final chart = find.byKey(const ValueKey('insights-trend-plot'));
    await tester.ensureVisible(chart);
    await tester.pumpAndSettle();
    final plot = tester.renderObject<RenderCustomPaint>(chart);
    expect(plot, paints..circle(radius: 2.7));
    expect(plot, isNot(paints..path()));
  });

  testWidgets('trend signal disclosure preserves order and selection rules', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1280, 960)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: _loadedOverrides(),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('insights-advanced-pane-trend')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('insights-advanced-pane-trend')));
    await tester.pumpAndSettle();
    final selector = find.byKey(const ValueKey('insights-trend-signals'));
    await tester.ensureVisible(selector);
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNothing);
    await tester.tap(find.text('Signals (2 selected)'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .map((tile) => (tile.title! as Text).data),
      correlationMetrics.map((metric) => metric.label),
    );
    CheckboxListTile signal(String id) => tester.widget<CheckboxListTile>(
      find.byKey(ValueKey('insights-trend-signal-$id')),
    );
    expect(signal('sleep_target_deviation_minutes').onChanged, isNull);
    signal('sleep_hours').onChanged!(false);
    await tester.pumpAndSettle();
    expect(signal('sleep_hours').value, isFalse);
    expect(signal('sleep_target_deviation_minutes').onChanged, isNotNull);
    signal('useful_progress').onChanged!(false);
    await tester.pumpAndSettle();
    expect(signal('useful_progress').value, isTrue);
    signal('stress_level').onChanged!(true);
    await tester.pumpAndSettle();
    expect(signal('stress_level').value, isTrue);
    expect(find.text('Signals (2 selected)'), findsOneWidget);
    await tester.ensureVisible(find.text('Overview'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNothing);
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(selector);
    await tester.pumpAndSettle();
    expect(signal('stress_level').value, isTrue);
    expect(signal('sleep_hours').value, isFalse);
    expect(find.text('Signals (2 selected)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact mobile matrix keeps full metric labels', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await (FontLoader('InstrumentSans')
          ..addFont(rootBundle.load('assets/fonts/InstrumentSans-Regular.ttf'))
          ..addFont(
            rootBundle.load('assets/fonts/InstrumentSans-SemiBold.ttf'),
          ))
        .load();
    await tester.pumpWidget(
      ProviderScope(
        overrides: _loadedOverrides(),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _openCorrelationMatrix(tester);
    for (final metric in correlationMetrics) {
      final column = find.byKey(
        ValueKey('insights-matrix-column-${metric.id}'),
      );
      final row = find.byKey(ValueKey('insights-matrix-row-${metric.id}'));
      expect(tester.getSize(column).width, 72);
      expect(tester.getSize(row), const Size(108, 64));
      _expectMatrixLabelFits(tester, column, metric.label);
      _expectMatrixLabelFits(tester, row, metric.label);
    }
    expect(tester.takeException(), isNull);
  });

  test('advanced metrics omit unversioned plan and habit reconstructions', () {
    final ids = correlationMetrics.map((candidate) => candidate.id).toSet();

    expect(ids, isNot(contains('planned_minutes')));
    expect(ids, isNot(contains('habit_completion_rate')));
    expect(ids, containsAll(['focus_quality', 'useful_progress']));
  });

  test('daily metric labels and evidence timing stay explicit', () {
    final byId = {for (final metric in correlationMetrics) metric.id: metric};

    expect(byId['sleep_hours']?.label, 'Previous-night sleep');
    expect(
      byId['sleep_hours']?.timing,
      CorrelationEvidenceTiming.previousNightOnLocalWakeDay,
    );
    expect(byId['sleep_quality']?.label, 'Previous-night sleep quality');
    expect(byId['sleep_target_deviation_minutes']?.label, 'Sleep shortfall');
    expect(byId['focus_minutes']?.label, 'Rated focus time');
    expect(byId['planned_focus_minutes']?.label, 'Planned focus time');
    expect(byId['focus_quality']?.label, 'Rated focus quality');
    expect(byId['useful_progress']?.label, 'Rated useful progress');
    expect(byId['focus_completion_rate']?.label, 'Rated session completion');
  });

  test('backend points aggregate in the profile-local response window', () {
    final patterns = _personalPatterns();

    final points = patterns.correlationDataPoints(windowDays: 14);

    expect(points, hasLength(1));
    expect(points.single.date, DateTime.utc(2026, 7, 25));
    expect(points.single.values['focus_minutes'], 65);
    expect(points.single.values['planned_focus_minutes'], 75);
    expect(points.single.values['focus_quality'], 3.5);
    expect(points.single.values['useful_progress'], 4.5);
    expect(points.single.values['sleep_target_deviation_minutes'], 15);
    expect(points.single.values, isNot(contains('planned_minutes')));
    expect(points.single.values, isNot(contains('habit_completion_rate')));
  });

  test('local demo sleep provider stops before its API dependency', () async {
    var apiDependencyReads = 0;
    final container = ProviderContainer(
      overrides: [
        _skillsetSelectionOverride(),
        _demoSurfaceOverride(),
        sleepRecommendationApiDataSourceProvider.overrideWith((ref) {
          apiDependencyReads += 1;
          throw StateError('The API dependency must remain untouched.');
        }),
      ],
    );
    addTearDown(container.dispose);

    final value = await container.read(sleepRecommendationProvider.future);

    expect(value, isNull);
    expect(apiDependencyReads, 0);
  });

  for (final status in [
    SleepRecommendationStatus.disabled,
    SleepRecommendationStatus.collecting,
    SleepRecommendationStatus.unstable,
    SleepRecommendationStatus.ready,
  ]) {
    testWidgets(
      'sleep recommendation renders ${status.name} at 320px and 200%',
      (tester) async {
        tester.view
          ..physicalSize = const Size(320, 900)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              _skillsetSelectionOverride(),
              _realSurfaceOverride(),
              insightsProvider.overrideWith((ref) async => const []),
              correlationReportProvider.overrideWith(
                (ref) async => const CorrelationReport(
                  windowDays: 14,
                  metrics: [],
                  points: [],
                  results: [],
                ),
              ),
              personalPatternsProvider.overrideWith(
                (ref) async => _personalPatterns(),
              ),
              sleepRecommendationProvider.overrideWith(
                (ref) async => _sleepRecommendation(status),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.dark,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: const Scaffold(body: InsightsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(Key('sleep-recommendation-${status.name}')),
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(
          find.byKey(Key('sleep-recommendation-${status.name}')),
          findsOneWidget,
        );
        if (status == SleepRecommendationStatus.ready) {
          expect(find.text('Best-supported sleep window'), findsOneWidget);
          expect(find.text('Sleep start'), findsOneWidget);
          expect(find.text('Wake time'), findsOneWidget);
          expect(find.text('Following local day'), findsNothing);
          expect(find.text('Duration'), findsOneWidget);
          expect(
            find.byKey(const Key('sleep-recommendation-warning')),
            findsOneWidget,
          );
        } else if (status == SleepRecommendationStatus.disabled) {
          expect(find.text('No stable window yet'), findsOneWidget);
        } else {
          expect(find.text('Sleep guidance'), findsOneWidget);
          expect(find.text('Keep a regular sleep routine.'), findsOneWidget);
          expect(find.text('General guidance'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('same-day sleep recommendation omits the wake-day caption', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _realSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: [],
              points: [],
              results: [],
            ),
          ),
          personalPatternsProvider.overrideWith(
            (ref) async => _personalPatterns(),
          ),
          sleepRecommendationProvider.overrideWith(
            (ref) async => _sleepRecommendation(
              SleepRecommendationStatus.ready,
              wakeDayOffset: 0,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('sleep-recommendation-ready')),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Same local day'), findsNothing);
    expect(find.text('Following local day'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sleep recommendation loading is readable at 320px and 200%', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final pending = Completer<SleepRecommendation?>();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _realSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: [],
              points: [],
              results: [],
            ),
          ),
          personalPatternsProvider.overrideWith(
            (ref) async => _personalPatterns(),
          ),
          sleepRecommendationProvider.overrideWith((ref) => pending.future),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const Key('sleep-recommendation-loading')),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Loading sleep recommendation…'), findsOneWidget);
    expect(tester.takeException(), isNull);
    pending.complete();
    await tester.pumpAndSettle();
  });

  for (final theme in {
    'light': AppTheme.light,
    'dark': AppTheme.dark,
    'space': AppTheme.space,
    'mobile': AppTheme.dark,
    'mobile-long': AppTheme.dark,
    'narrow-long': AppTheme.dark,
  }.entries) {
    testWidgets('ready sleep recommendation renders ${theme.key}', (
      tester,
    ) async {
      tester.view
        ..physicalSize = Size(
          theme.key.startsWith('mobile')
              ? 390
              : theme.key == 'narrow-long'
              ? 320
              : 1280,
          900,
        )
        ..devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            _skillsetSelectionOverride(),
            _realSurfaceOverride(),
            insightsProvider.overrideWith((ref) async => const []),
            correlationReportProvider.overrideWith(
              (ref) async => const CorrelationReport(
                windowDays: 14,
                metrics: [],
                points: [],
                results: [],
              ),
            ),
            personalPatternsProvider.overrideWith(
              (ref) async => _personalPatterns(),
            ),
            sleepRecommendationProvider.overrideWith(
              (ref) async => _sleepRecommendation(
                SleepRecommendationStatus.ready,
                longWindow: theme.key.endsWith('long'),
              ),
            ),
          ],
          child: MaterialApp(
            theme: theme.value,
            home: const Scaffold(body: InsightsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('sleep-recommendation-ready')),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('Best-supported sleep window'), findsOneWidget);
      expect(find.text('Sleep start'), findsOneWidget);
      if (theme.key.startsWith('mobile') || theme.key == 'narrow-long') {
        final recommendation = _sleepRecommendation(
          SleepRecommendationStatus.ready,
          longWindow: theme.key.endsWith('long'),
        ).recommendation!;
        final bedtime = recommendation.bedtime.label;
        if (theme.key != 'narrow-long') {
          expect(
            tester.getTopLeft(find.text('Sleep start')).dy,
            tester.getTopLeft(find.text(bedtime)).dy,
          );
        }
        final values = [
          bedtime,
          recommendation.wakeTime.label,
          recommendation.duration.label,
        ];
        for (final text in values) {
          final finder = find.text(text);
          expect(
            tester.getTopLeft(finder).dx,
            tester.getTopLeft(find.text(bedtime)).dx,
          );
          final paragraph = tester.renderObject<RenderParagraph>(finder);
          expect(paragraph.didExceedMaxLines, isFalse);
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: text.length),
          );
          expect(boxes, isNotEmpty);
          expect(
            boxes.every(
              (box) =>
                  box.left >= -0.1 &&
                  box.right <= paragraph.size.width + 0.1 &&
                  box.bottom <= paragraph.size.height + 0.1,
            ),
            isTrue,
          );
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sleep recommendation failure stays inside its own card', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _realSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: [],
              points: [],
              results: [],
            ),
          ),
          personalPatternsProvider.overrideWith(
            (ref) async => _personalPatterns(),
          ),
          sleepRecommendationProvider.overrideWith(
            (ref) async => throw StateError('sleep unavailable'),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.space,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('sleep-recommendation-error')),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(
      find.text('Sleep evidence is temporarily unavailable.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('personal-study-pattern-panel')),
      findsOneWidget,
    );
    expect(find.text('Could not load account insights.'), findsNothing);
  });

  testWidgets('keeps an account insight failure distinct from empty evidence', (
    tester,
  ) async {
    var insightLoads = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _demoSurfaceOverride(),
          insightsProvider.overrideWith((ref) async {
            insightLoads += 1;
            if (insightLoads == 1) {
              throw StateError('account read failed');
            }
            return const [];
          }),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: correlationMetrics,
              points: [],
              results: [],
            ),
          ),
          personalPatternsProvider.overrideWith(
            (ref) async => _personalPatterns(),
          ),
          skillsetProfileProvider.overrideWith(
            (ref) async => _skillsetProfile(),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: InsightsPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load account insights.'), findsOneWidget);
    expect(find.textContaining('try loading Insights again'), findsOneWidget);
    expect(find.text('ONE OBSERVATION'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load account insights.'), findsNothing);
    expect(find.text('ONE OBSERVATION'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Focused Builder · 82 / 100'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Focused Builder · 82 / 100'), findsOneWidget);
    expect(insightLoads, 2);
  });

  testWidgets('skillset failure stays visible and retries independently', (
    tester,
  ) async {
    var skillsetLoads = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _demoSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: correlationMetrics,
              points: [],
              results: [],
            ),
          ),
          personalPatternsProvider.overrideWith(
            (ref) async => _personalPatterns(),
          ),
          skillsetProfileProvider.overrideWith((ref) async {
            skillsetLoads += 1;
            if (skillsetLoads == 1) {
              throw StateError('skillset read failed');
            }
            return _skillsetProfile();
          }),
        ],
        child: const MaterialApp(home: Scaffold(body: InsightsPage())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Example skill profile unavailable.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Example skill profile unavailable.'), findsOneWidget);
    expect(
      find.textContaining('optional example could not be loaded'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Retry example'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry example'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Focused Builder · 82 / 100'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Focused Builder · 82 / 100'), findsOneWidget);
    expect(skillsetLoads, 2);
  });

  testWidgets('missing demo skillset remains an honest example error', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _demoSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: correlationMetrics,
              points: [],
              results: [],
            ),
          ),
          skillsetProfileProvider.overrideWith(
            (ref) async => throw const SkillsetProfileUnavailableException(
              'no generated row',
            ),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: InsightsPage())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Example skill profile unavailable.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Example skill profile unavailable.'), findsOneWidget);
    expect(
      find.text(
        'This optional example could not be loaded. Your saved activity is unchanged.',
      ),
      findsOneWidget,
    );
    expect(find.text('EXAMPLE SKILL PROFILE'), findsOneWidget);
    expect(find.text('Retry example'), findsOneWidget);
  });

  testWidgets('real account hides the unproduced skillset without loading it', (
    tester,
  ) async {
    var skillsetLoads = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _realSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: correlationMetrics,
              points: [],
              results: [],
            ),
          ),
          personalPatternsProvider.overrideWith(
            (ref) async => _personalPatterns(),
          ),
          skillsetProfileProvider.overrideWith((ref) async {
            skillsetLoads += 1;
            return _skillsetProfile();
          }),
        ],
        child: const MaterialApp(home: Scaffold(body: InsightsPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('EXAMPLE SKILL PROFILE'), findsNothing);
    expect(find.text('Focused Builder · 82 / 100'), findsNothing);
    expect(skillsetLoads, 0);
    expect(find.text('PERSONAL STUDY PATTERN'), findsOneWidget);
    expect(find.text('ONE OBSERVATION'), findsNothing);
  });

  testWidgets('real account shows stable personal evidence and limitations', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _realSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: [],
              points: [],
              results: [],
            ),
          ),
          personalPatternsProvider.overrideWith(
            (ref) async => _personalPatterns(),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: InsightsPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('personal-study-pattern-panel')),
      findsOneWidget,
    );
    expect(find.textContaining('stable baseline'), findsOneWidget);
    expect(find.text('Stable'), findsOneWidget);
    expect(
      find.text('20 rated sessions · 100% coverage · 90-day window'),
      findsOneWidget,
    );
    expect(find.text('ONE OBSERVATION'), findsNothing);

    await tester.ensureVisible(find.text('Details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('Focus timing'), findsOneWidget);
    expect(find.textContaining('observational associations'), findsOneWidget);
  });

  testWidgets('disabled personal analysis still names its evidence context', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _realSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: [],
              points: [],
              results: [],
            ),
          ),
          personalPatternsProvider.overrideWith(
            (ref) async => _disabledPersonalPatterns(),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: InsightsPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Disabled'), findsOneWidget);
    expect(find.textContaining('0 rated sessions'), findsOneWidget);
    expect(find.textContaining('0% coverage'), findsOneWidget);
    expect(find.textContaining('90-day window'), findsOneWidget);
    expect(find.text('Europe/Berlin · 0 rated days'), findsOneWidget);
    expect(
      find.text('Pattern analysis is turned off in Personal learning.'),
      findsOneWidget,
    );
  });

  testWidgets('personal pattern failure stays inside its compact card', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _realSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith(
            (ref) async => const CorrelationReport(
              windowDays: 14,
              metrics: [],
              points: [],
              results: [],
            ),
          ),
          personalPatternsProvider.overrideWith(
            (ref) async => throw StateError('patterns unavailable'),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: InsightsPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Personal evidence is temporarily unavailable.'),
      findsOneWidget,
    );
    expect(find.text('Could not load account insights.'), findsNothing);
    expect(
      find.textContaining('Your Focus history is unchanged'),
      findsOneWidget,
    );
  });

  testWidgets('light theme keeps panel styling and compact header actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: _loadedOverrides(),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final panel = tester.widget<AppSurface>(
      find.byKey(const Key('insights-observation-panel')),
    );
    final refreshButton = tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == 'Refresh correlations',
      ),
    );

    expect(panel.variant, AppSurfaceVariant.raised);
    expect(find.byKey(const Key('insights-header-description')), findsNothing);
    expect(refreshButton.onPressed, isNotNull);
  });

  testWidgets(
    'advanced exploration ends at 90 days and labels null confidence',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: _loadedOverrides(
            insights: const [
              Insight(
                id: 'insight-without-confidence',
                title: 'Stored pattern',
                summary: 'A stored observation without a confidence value.',
                confidence: null,
                tags: ['recovery'],
              ),
            ],
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: InsightsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Advanced'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Advanced'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Advanced').hitTestable());
      await tester.pumpAndSettle();

      for (final days in insightsWindowDayOptions) {
        await tester.scrollUntilVisible(
          find.text('${days}d').hitTestable(),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('${days}d'));
        await tester.pumpAndSettle();
        expect(
          ProviderScope.containerOf(
            tester.element(find.byType(InsightsPage)),
          ).read(insightsWindowDaysProvider),
          days,
        );
      }
      expect(find.text('180d'), findsNothing);
      expect(find.text('All'), findsNothing);
      await tester.ensureVisible(
        find.byKey(const Key('insights-advanced-pane-discovered')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('insights-advanced-pane-discovered')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Confidence not stored'), findsOneWidget);
      expect(find.text('Stored insights and previous notes'), findsOneWidget);
      expect(find.text('Stored insights and previous AI notes'), findsNothing);
    },
  );

  testWidgets(
    'every correlation-window switch keeps exploration open and scroll stable',
    (tester) async {
      final requestedWindows = <int>[];
      final pendingWindows = <int>[];
      final pendingReports = <Completer<CorrelationReport>>[];
      var isInitialRequest = true;

      CorrelationReport reportFor({
        required int windowDays,
        required int sampleSize,
        required String summary,
      }) => CorrelationReport(
        windowDays: windowDays,
        metrics: correlationMetrics,
        points: const [],
        results: [
          CorrelationResult(
            metricAId: 'sleep_hours',
            metricBId: 'useful_progress',
            sampleSize: sampleSize,
            coefficient: 0.42,
            summary: summary,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            _skillsetSelectionOverride(),
            _demoSurfaceOverride(),
            insightsProvider.overrideWith((ref) async => const []),
            correlationReportProvider.overrideWith((ref) {
              final windowDays = ref.watch(insightsWindowDaysProvider);
              requestedWindows.add(windowDays);
              if (isInitialRequest) {
                isInitialRequest = false;
                return Future.value(
                  reportFor(
                    windowDays: windowDays,
                    sampleSize: 14,
                    summary: 'Fourteen-day chart data.',
                  ),
                );
              }
              final pending = Completer<CorrelationReport>();
              pendingWindows.add(windowDays);
              pendingReports.add(pending);
              return pending.future;
            }),
            skillsetProfileProvider.overrideWith(
              (ref) async => _skillsetProfile(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: InsightsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Advanced'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('90d'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final scrollOffsetBefore = scrollable.position.pixels;
      expect(scrollOffsetBefore, greaterThan(0));
      expect(find.text('Trend overlay'), findsOneWidget);
      final methodTile = find.byKey(const ValueKey('compare-method-details'));
      await tester.ensureVisible(methodTile);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: methodTile, matching: find.text('Details')),
      );
      await tester.pumpAndSettle();
      scrollable.position.jumpTo(scrollOffsetBefore);
      await tester.pumpAndSettle();
      expect(find.text('Fourteen-day chart data.'), findsOneWidget);

      var visibleSummary = 'Fourteen-day chart data.';
      Future<void> selectWindow(int windowDays) async {
        final pendingBefore = pendingReports.length;
        await tester.tap(find.text('${windowDays}d'));
        await tester.pump();

        expect(requestedWindows.last, windowDays);
        expect(pendingReports, hasLength(pendingBefore + 1));
        expect(pendingWindows.last, windowDays);
        expect(find.text('Trend overlay'), findsOneWidget);
        expect(find.text(visibleSummary), findsOneWidget);
        expect(scrollable.position.pixels, closeTo(scrollOffsetBefore, 0.01));
        expect(
          tester
              .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
              .selected,
          {windowDays},
        );

        final nextSummary =
            'Window $windowDays chart data request ${pendingReports.length}.';
        pendingReports.last.complete(
          reportFor(
            windowDays: windowDays,
            sampleSize: 42,
            summary: nextSummary,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Trend overlay'), findsOneWidget);
        expect(find.text(nextSummary), findsOneWidget);
        expect(scrollable.position.pixels, closeTo(scrollOffsetBefore, 0.01));
        visibleSummary = nextSummary;
      }

      // Starting at 14d, this path exercises every directed switch between the
      // four available windows exactly once.
      for (final windowDays in [7, 30, 14, 90, 30, 7, 90, 14, 30, 90, 7, 14]) {
        await selectWindow(windowDays);
      }

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('matrix cells expose their metric pair, result, and selection', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    const report = CorrelationReport(
      windowDays: 14,
      metrics: [
        CorrelationMetric(
          id: 'sleep_hours',
          label: 'Sleep',
          unit: 'h',
          category: 'Recovery',
          higherIsPositive: true,
        ),
        CorrelationMetric(
          id: 'focus_minutes',
          label: 'Focus',
          unit: 'min',
          category: 'Work',
          higherIsPositive: true,
        ),
      ],
      points: [],
      results: [
        CorrelationResult(
          metricAId: 'sleep_hours',
          metricBId: 'focus_minutes',
          sampleSize: 14,
          coefficient: 0.42,
          summary: 'Stored deterministic result.',
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          _skillsetSelectionOverride(),
          _demoSurfaceOverride(),
          insightsProvider.overrideWith((ref) async => const []),
          correlationReportProvider.overrideWith((ref) async => report),
          skillsetProfileProvider.overrideWith(
            (ref) async => _skillsetProfile(),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: InsightsPage())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Advanced'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('insights-advanced-pane-matrix')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('insights-advanced-pane-matrix')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Correlation matrix'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    final cell = find.byKey(
      const ValueKey('insights-matrix-cell-sleep_hours-focus_minutes'),
    );
    await tester.ensureVisible(cell);
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(cell),
      matchesSemantics(
        label: 'Sleep and Focus correlation. 0.42. Moderate positive',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('overlapping matrix signals are neutral and not selectable', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: _loadedOverrides(),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _openCorrelationMatrix(tester);

    final cell = find.byKey(
      const ValueKey(
        'insights-matrix-cell-sleep_hours-sleep_target_deviation_minutes',
      ),
    );
    await tester.ensureVisible(cell);
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(cell),
      matchesSemantics(
        label:
            'Previous-night sleep and Sleep shortfall. '
            'Not compared · overlapping signals',
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    expect(find.text('Not compared\n· overlapping signals'), findsWidgets);
    semantics.dispose();
  });

  testWidgets('desktop correlation matrix keeps long axis labels readable', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1280, 960)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _loadedOverrides(),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _openCorrelationMatrix(tester);

    await tester.ensureVisible(
      find.byKey(const Key('insights-advanced-pane-trend')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('insights-advanced-pane-trend')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'Previous-night sleep is placed on the local wake and Focus day.',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Focus values include rated sessions only.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Each line is normalized relative to its own range.'),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const Key('insights-advanced-pane-matrix')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('insights-advanced-pane-matrix')));
    await tester.pumpAndSettle();

    const columnKey = ValueKey(
      'insights-matrix-column-sleep_target_deviation_minutes',
    );
    const rowKey = ValueKey(
      'insights-matrix-row-sleep_target_deviation_minutes',
    );
    final column = find.byKey(columnKey);
    final row = find.byKey(rowKey);

    expect(tester.getSize(column).width, greaterThanOrEqualTo(88));
    expect(tester.getSize(row).width, greaterThanOrEqualTo(196));
    _expectMatrixLabelFits(tester, column, 'Sleep shortfall');
    _expectMatrixLabelFits(tester, row, 'Sleep shortfall');

    final rowLeftBefore = tester.getTopLeft(row).dx;
    final horizontalScroll = find.descendant(
      of: find.byKey(const ValueKey('insights-correlation-matrix-grid')),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.right,
      ),
    );
    await tester.ensureVisible(horizontalScroll);
    await tester.pumpAndSettle();
    await tester.drag(horizontalScroll, const Offset(-480, 0));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(row).dx, rowLeftBefore);
    expect(tester.takeException(), isNull);
  });

  testWidgets('matrix labels remain complete at 320px and 200 percent text', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: _loadedOverrides(),
        child: MaterialApp(
          theme: AppTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(body: InsightsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _openCorrelationMatrix(tester);

    const columnKey = ValueKey(
      'insights-matrix-column-sleep_target_deviation_minutes',
    );
    const rowKey = ValueKey(
      'insights-matrix-row-sleep_target_deviation_minutes',
    );
    _expectMatrixLabelFits(tester, find.byKey(columnKey), 'Sleep shortfall');
    _expectMatrixLabelFits(tester, find.byKey(rowKey), 'Sleep shortfall');
    expect(tester.takeException(), isNull);
  });

  for (final textScale in [1.5, 2.0]) {
    testWidgets(
      'mobile pattern title and nullable confidence wrap at ${textScale}x',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const insight = Insight(
          id: 'responsive-null-confidence',
          title: 'A deliberately long stored pattern title for a small screen',
          summary: 'A stored observation without a confidence value.',
          confidence: null,
          tags: ['recovery'],
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: InsightsPatternTile(insight: insight, isMobile: true),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final title = find.byKey(
          const ValueKey('insight-pattern-title-responsive-null-confidence'),
        );
        final confidence = find.byKey(
          const ValueKey(
            'insight-pattern-confidence-responsive-null-confidence',
          ),
        );

        expect(title, findsOneWidget);
        expect(confidence, findsOneWidget);
        expect(
          tester.getTopLeft(confidence).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(title).dy),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Future<void> _openCorrelationMatrix(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Advanced'),
    240,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.text('Advanced'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Advanced'));
  await tester.pumpAndSettle();
  final matrixTab = find.byKey(const Key('insights-advanced-pane-matrix'));
  if (matrixTab.evaluate().isNotEmpty) {
    await tester.scrollUntilVisible(
      matrixTab,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final tabs = find.byKey(const Key('insights-advanced-pane-tabs'));
    if (tabs.evaluate().isNotEmpty) {
      await tester.dragUntilVisible(matrixTab, tabs, const Offset(-72, 0));
      await tester.pumpAndSettle();
    }
    await tester.tap(matrixTab);
    await tester.pumpAndSettle();
  }
  await tester.scrollUntilVisible(
    find.text('Correlation matrix'),
    240,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void _expectMatrixLabelFits(
  WidgetTester tester,
  Finder container,
  String label,
) {
  final textFinder = find.descendant(of: container, matching: find.text(label));
  final widget = tester.widget<Text>(textFinder);
  final context = tester.element(textFinder);
  final renderBox = tester.renderObject<RenderBox>(textFinder);
  final style = DefaultTextStyle.of(context).style.merge(widget.style);
  final painter = TextPainter(
    text: TextSpan(text: label, style: style),
    textDirection: Directionality.of(context),
    textScaler: widget.textScaler ?? MediaQuery.textScalerOf(context),
    maxLines: widget.maxLines,
  )..layout(maxWidth: renderBox.size.width);

  expect(widget.overflow, isNot(TextOverflow.ellipsis));
  expect(
    painter.didExceedMaxLines,
    isFalse,
    reason: '$label did not fit ${renderBox.size.width}px',
  );
}

Override _skillsetSelectionOverride() =>
    skillsetPreferenceScopeProvider.overrideWith((ref) => 'guest');

List<Override> _loadedOverrides({
  List<Insight> insights = const [],
  List<CorrelationDataPoint> points = const [],
}) => [
  _skillsetSelectionOverride(),
  _demoSurfaceOverride(),
  insightsProvider.overrideWith((ref) async => insights),
  correlationReportProvider.overrideWith(
    (ref) async => CorrelationReport(
      windowDays: 14,
      metrics: correlationMetrics,
      points: points,
      results: const [],
    ),
  ),
  skillsetProfileProvider.overrideWith((ref) async => _skillsetProfile()),
];

Override _demoSurfaceOverride() =>
    appSurfaceCapabilitiesProvider.overrideWithValue(
      const AppSurfaceCapabilities(
        isLocalDemo: true,
        canUseSyncedHabits: false,
      ),
    );

Override _realSurfaceOverride() =>
    appSurfaceCapabilitiesProvider.overrideWithValue(
      const AppSurfaceCapabilities(
        isLocalDemo: false,
        canUseSyncedHabits: true,
        canUseSyncedExecution: true,
      ),
    );

SkillsetProfile _skillsetProfile() => SkillsetProfile(
  userName: 'Alex',
  overallScore: 82,
  primaryArchetype: 'Focused Builder',
  scores: const [
    SkillScore(name: 'Recovery', score: 74, signal: 'Stable sleep'),
  ],
  updatedAt: DateTime.utc(2026, 7, 13, 10),
);

SleepRecommendation _sleepRecommendation(
  SleepRecommendationStatus status, {
  int wakeDayOffset = 1,
  bool longWindow = false,
}) {
  final statusCode = status.name;
  final ready = status == SleepRecommendationStatus.ready;
  final reason = switch (status) {
    SleepRecommendationStatus.disabled => 'analysis_disabled',
    SleepRecommendationStatus.collecting => 'insufficient_eligible_days',
    SleepRecommendationStatus.unstable => 'mixed_focus_outcomes',
    SleepRecommendationStatus.ready => 'ready',
  };
  return SleepRecommendation.fromJson({
    'contract_version': sleepRecommendationContractVersion,
    'status': statusCode,
    'reason': reason,
    'generated_at': '2026-07-30T12:00:00Z',
    'timezone': 'Europe/Berlin',
    'window': {
      'rolling_days': 90,
      'starts_at': '2026-05-01T12:00:00Z',
      'ends_at': '2026-07-30T12:00:00Z',
      'local_starts_on': '2026-05-01',
      'local_ends_on': '2026-07-30',
    },
    'sample': {
      'valid_nights': status == SleepRecommendationStatus.disabled ? 0 : 30,
      'eligible_focus_days': status == SleepRecommendationStatus.disabled
          ? 0
          : status == SleepRecommendationStatus.collecting
          ? 22
          : 30,
      'rated_sessions': status == SleepRecommendationStatus.disabled ? 0 : 34,
      'required_eligible_days': 30,
      'progress': status == SleepRecommendationStatus.disabled
          ? '0/30'
          : status == SleepRecommendationStatus.collecting
          ? '22/30'
          : '30/30',
    },
    'recommendation': ready
        ? {
            'bedtime': {
              'start_local_time': '22:45',
              'end_local_time': '23:15',
              'end_day_offset': 0,
              'width_minutes': 30,
            },
            'wake_time': {
              'start_local_time': longWindow ? '10:10' : '06:45',
              'end_local_time': longWindow ? '11:10' : '07:15',
              'end_day_offset': 0,
              'width_minutes': longWindow ? 60 : 30,
            },
            'duration': {
              'minimum_minutes': longWindow ? 610 : 465,
              'maximum_minutes': longWindow ? 670 : 495,
            },
            'wake_day_offset': wakeDayOffset,
            'raw_median_duration_minutes': longWindow ? 640 : 480,
            'median_confirmed_sleep_target_minutes': longWindow ? 660 : 510,
            'warning': 'below_confirmed_sleep_target',
            'evidence': {
              'candidate_days': 15,
              'comparison_days': 15,
              'morning_readiness_median_delta': 1.0,
              'sleep_quality_median_delta': 1.0,
              'morning_energy_median_delta': 1.0,
              'useful_progress_median_delta': 1.0,
              'focus_quality_median_delta': 0.0,
              'completion_rate_delta': 0.0,
              'consistent_in_both_halves': true,
            },
            'evidence_fingerprint': _fingerprint,
          }
        : null,
    'summary': ready
        ? 'This best-supported sleep window is associated with stronger mornings.'
        : status == SleepRecommendationStatus.disabled
        ? 'Sleep recommendation analysis is turned off.'
        : 'No stable window yet. Keep collecting comparable days.',
    'limitations': ready
        ? ['This is an observed association, not a causal claim.']
        : ['No recommendation is shown without stable evidence.'],
  });
}

PersonalPatterns _personalPatterns({
  List<Object>? watch,
}) => PersonalPatterns.fromJson({
  if (watch != null) 'watch_associations': watch,
  'contract_version': 'personal-patterns-v1',
  'status': 'stable',
  'generated_at': '2026-07-26T12:00:00Z',
  'timezone': 'Europe/Berlin',
  'window': {
    'rolling_days': 90,
    'starts_at': '2026-04-27T12:00:00Z',
    'ends_at': '2026-07-26T12:00:00Z',
    'local_starts_on': '2026-04-27',
    'local_ends_on': '2026-07-26',
  },
  'summary':
      'A stable baseline now covers 20 rated sessions. Morning sessions were associated with higher useful progress.',
  'sample': {
    'terminal_sessions': 20,
    'rated_sessions': 20,
    'rated_local_days': 20,
    'rating_coverage': 1.0,
    'first_rated_local_date': '2026-06-16',
    'last_rated_local_date': '2026-07-25',
  },
  'baseline': {
    'median_focus_quality': 4.0,
    'median_useful_progress': 4.0,
    'completion_rate': 0.9,
  },
  'patterns': [
    {
      'kind': 'focus_timing',
      'maturity': 'stable',
      'title': 'Focus timing',
      'summary':
          'Sessions starting 09:00–13:00 were associated with higher median useful progress.',
      'evidence': {
        'preferred_group': '09:00–13:00',
        'comparison_group': 'other daytime windows',
        'preferred_count': 10,
        'comparison_count': 10,
        'useful_progress_median_delta': 1.0,
        'focus_quality_median_delta': 0.0,
        'completion_rate_delta': 0.0,
        'details': [
          'Median useful progress 5.0 vs 4.0.',
          '10 preferred-window days and 10 comparison days.',
        ],
      },
    },
  ],
  'planner_preference': {
    'eligible': true,
    'reason': 'eligible',
    'window': '09-13',
    'window_label': '09:00–13:00',
    'evidence_count': 20,
    'evidence_starts_on': '2026-06-16',
    'evidence_ends_on': '2026-07-25',
    'evidence_fingerprint': _fingerprint,
  },
  'limitations': [
    'These are observational associations and do not show cause.',
    'Missing reflections are excluded rather than scored as zero.',
  ],
  'correlation_points': [
    {
      'local_date': '2026-07-25',
      'local_started_at': '2026-07-25T09:00:00+02:00',
      'focus_quality': 4,
      'useful_progress': 5,
      'planned_focus_minutes': 45,
      'actual_focus_minutes': 45,
      'completed': 1,
      'sleep_hours': 7.5,
      'sleep_target_deviation_minutes': -30,
      'sleep_quality': 7,
      'morning_energy': 6,
    },
    {
      'local_date': '2026-07-25',
      'local_started_at': '2026-07-25T14:00:00+02:00',
      'focus_quality': 3,
      'useful_progress': 4,
      'planned_focus_minutes': 30,
      'actual_focus_minutes': 20,
      'completed': 0,
      'sleep_hours': 7.5,
      'sleep_target_deviation_minutes': 15,
      'sleep_quality': 7,
      'morning_energy': 6,
    },
  ],
  'evidence_fingerprint': _fingerprint,
});

PersonalPatterns _earlyPatterns(
  String mode, {
  PersonalPatternsStatus status = PersonalPatternsStatus.collecting,
}) {
  final base = _disabledPersonalPatterns();
  return PersonalPatterns(
    status: status,
    summary: 'No rated Focus comparison yet.',
    timezone: base.timezone,
    window: base.window,
    sample: base.sample,
    baseline: null,
    patterns: const [],
    plannerPreference: base.plannerPreference,
    limitations: const ['Observations do not show cause.'],
    correlationPoints: const [],
    evidenceFingerprint: _fingerprint,
    skillsetPoints: mode == 'general'
        ? const []
        : [
            for (var i = 0; i < 7; i++)
              CorrelationDataPoint(
                date: DateTime.utc(2026, 7, 20 + i),
                values: mode == 'focus'
                    ? {'focus_count': 2, 'focus_completed': 1}
                    : {
                        'energy_level': 7,
                        'mood_score': 8,
                        'sleep_hours': 7.5,
                        'sleep_quality': 8,
                      },
              ),
          ],
  );
}

PersonalPatterns _disabledPersonalPatterns() => PersonalPatterns(
  status: PersonalPatternsStatus.disabled,
  summary: 'Personal pattern analysis is off.',
  timezone: 'Europe/Berlin',
  window: PersonalPatternsWindow(
    startsAt: DateTime.utc(2026, 4, 27, 12),
    endsAt: DateTime.utc(2026, 7, 26, 12),
    localStartsOn: DateTime.utc(2026, 4, 27),
    localEndsOn: DateTime.utc(2026, 7, 26),
  ),
  sample: const PersonalPatternsSample(
    terminalSessions: 0,
    ratedSessions: 0,
    ratedLocalDays: 0,
    ratingCoverage: 0,
    firstRatedLocalDate: null,
    lastRatedLocalDate: null,
  ),
  baseline: null,
  patterns: const [],
  plannerPreference: const LearnedPlannerPreference(
    eligible: false,
    reason: 'analysis_disabled',
    window: null,
    windowLabel: null,
    evidenceCount: 0,
  ),
  limitations: const ['Pattern analysis is turned off in Personal learning.'],
  correlationPoints: const [],
  evidenceFingerprint: null,
);
