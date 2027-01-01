import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:my_life_graph/core/constants/app_radii.dart';

import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/capabilities/app_surface_capabilities.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/tab_preview.dart';
import '../../../../core/theme/app_feature_palette.dart';
import '../../../../core/theme/app_liquid_glass.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../domain/entities/correlation.dart';
import '../../domain/entities/insight.dart';
import '../../domain/entities/personal_patterns.dart';
import '../../domain/entities/sleep_recommendation.dart';
import '../../domain/services/correlation_analyzer.dart';
import '../../domain/services/coaching_observation.dart';
import '../../domain/services/overview_observations.dart';
import '../../../optimization/domain/entities/skillset_profile.dart';
import 'package:my_life_graph/composition/optimization_providers.dart';
import 'package:my_life_graph/composition/widgets/app_header_actions.dart';
import '../providers/insights_providers.dart';
import '../widgets/insights_skillset_card.dart';
import '../widgets/period_comparison_card.dart';
import '../../../../composition/skillset_providers.dart';
import '../../domain/entities/skillset_observations.dart';

part '../widgets/watch_patterns.dart';
part '../widgets/insights_exploration_widgets.dart';
part '../widgets/insights_summary_widgets.dart';

Future<void> _refreshInsights(WidgetRef ref) async {
  final demo = ref.read(appSurfaceCapabilitiesProvider).isLocalDemo;
  try {
    await Future.wait<Object?>([
      ref.refresh(insightsProvider.future),
      ref.refresh(correlationReportProvider.future),
      ref.refresh(personalPatternsProvider.future),
      ref.refresh(sleepRecommendationProvider.future),
      if (demo) ref.refresh(skillsetProfileProvider.future),
    ]);
  } catch (_) {
    // Each affected panel retains its existing honest read-error state.
  }
}

class InsightsPage extends ConsumerWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insights = ref.watch(insightsProvider);
    final report = ref.watch(correlationReportProvider);
    final capabilities = ref.watch(appSurfaceCapabilitiesProvider);
    final showExampleSkillset = capabilities.isLocalDemo;
    final personalPatterns = ref.watch(personalPatternsProvider);
    final sleepRecommendation = ref.watch(sleepRecommendationProvider);
    final skillset = showExampleSkillset
        ? ref.watch(skillsetProfileProvider)
        : null;
    Future<void> retry() => _refreshInsights(ref);

    // Account notes belong to Discovered. Never hold a ready study or sleep
    // card behind that separate read, or claim a pending notes list is empty.
    if (!report.hasValue || (showExampleSkillset && !insights.hasValue)) {
      final failed =
          (insights.hasError && !insights.hasValue) ||
          (report.hasError && !report.hasValue);
      return AppPage(
        title: 'Insights',
        onRefresh: retry,
        compactHeader: true,
        actions: [
          AppHeaderActions(
            pageActions: [
              if (MediaQuery.sizeOf(context).width >= 600)
                _InsightsRefreshButton(onRefresh: retry),
            ],
          ),
        ],
        children: failed
            ? [_InsightsLoadError(onRetry: retry)]
            : const [TabProgress()],
      );
    }

    return _InsightsHome(
      insights: insights,
      report: report.requireValue,
      skillset: skillset,
      personalPatterns: personalPatterns,
      sleepRecommendation: sleepRecommendation,
      showPersonalPatterns: !showExampleSkillset,
      readFailed: insights.hasError || report.hasError,
    );
  }
}

class _InsightsHome extends ConsumerStatefulWidget {
  const _InsightsHome({
    required this.insights,
    required this.report,
    required this.skillset,
    required this.personalPatterns,
    required this.sleepRecommendation,
    required this.showPersonalPatterns,
    required this.readFailed,
  });

  final AsyncValue<List<Insight>> insights;
  final CorrelationReport report;
  final AsyncValue<SkillsetProfile>? skillset;
  final AsyncValue<PersonalPatterns?> personalPatterns;
  final AsyncValue<SleepRecommendation?> sleepRecommendation;
  final bool showPersonalPatterns;
  final bool readFailed;

  @override
  ConsumerState<_InsightsHome> createState() => _InsightsHomeState();
}

enum _AdvancedPane {
  compare,
  topPatterns,
  trend,
  skillset,
  past,
  matrix,
  discovered,
}

enum _InsightsView { overview, advanced }

// UI-only choices for this app session, like the shared Insights window.
// No account data or authentication dependency belongs in these preferences.
final _insightsViewProvider = StateProvider<_InsightsView>(
  (_) => _InsightsView.overview,
);
final _advancedPaneProvider = StateProvider<_AdvancedPane>(
  (_) => _AdvancedPane.compare,
);

class _InsightsHomeState extends ConsumerState<_InsightsHome> {
  // Mount expensive panes on demand, then keep their controls and scroll
  // positions alive while refreshing them with the current report.
  final _visited = <_InsightsView>{};
  void _selectView(_InsightsView value) => setState(() {
    ref.read(_insightsViewProvider.notifier).state = value;
  });

  void _selectPane(_AdvancedPane value) => setState(() {
    ref.read(_advancedPaneProvider.notifier).state = value;
  });

  String _metricAId = 'sleep_hours';
  String _metricBId = 'useful_progress';
  final Set<String> _trendMetricIds = {'sleep_hours', 'useful_progress'};
  Future<void>? _refreshing;

  Future<void> _refresh() => _refreshing ??= _refreshInsights(
    ref,
  ).whenComplete(() => _refreshing = null);

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(_insightsViewProvider);
    _visited.add(view);
    final windowDays = ref.watch(insightsWindowDaysProvider);
    final isMobile = MediaQuery.sizeOf(context).width < 620;
    final sparse = widget.report.metrics.length < 2;
    final overview = _visited.contains(_InsightsView.overview)
        ? _overview(view: view, isMobile: isMobile, sparse: sparse)
        : null;
    // Overview already owns a compact source-error card. Advanced must also
    // disclose failures hidden behind its retained derived correlation report.
    final readFailed =
        widget.readFailed ||
        (view == _InsightsView.advanced &&
            widget.showPersonalPatterns &&
            widget.personalPatterns.hasError);
    if (sparse) {
      final pane = ref.watch(_advancedPaneProvider);
      final showAdvanced = _visited.contains(_InsightsView.advanced);
      return _SparseInsightsHome(
        view: view,
        overview: overview,
        watchCard: _watchCard(windowDays, showBars: true),
        showAdvanced: showAdvanced,
        onViewChanged: _selectView,
        advancedPane: pane,
        onPaneSelected: _selectPane,
        skillsetCard: pane == _AdvancedPane.skillset && showAdvanced
            ? _skillsetCard()
            : const SizedBox.shrink(),
        windowSelector: _windowSelector(
          isMobile: isMobile,
          windowDays: windowDays,
        ),
        isMobile: isMobile,
        report: widget.report,
        onRefresh: _refresh,
        readFailed: readFailed,
      );
    }
    _ensureSelectedMetricsExist();
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                isMobile ? AppSpacing.md : AppSpacing.lg,
                isMobile ? AppSpacing.md : AppSpacing.lg,
                isMobile ? AppSpacing.md : AppSpacing.lg,
                AppSpacing.xl,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _InsightsHeader(isMobile: isMobile, onRefresh: _refresh),
                    SizedBox(height: isMobile ? AppSpacing.lg : AppSpacing.xl),
                    _InsightsViewToggle(selected: view, onChanged: _selectView),
                    const SizedBox(height: AppSpacing.md),
                    if (readFailed) _InsightsLoadError(onRetry: _refresh),
                    if (overview != null) overview,
                    if (_visited.contains(_InsightsView.advanced))
                      Visibility(
                        key: const ValueKey(_InsightsView.advanced),
                        visible: view == _InsightsView.advanced,
                        maintainState: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _advancedChildren(
                            isMobile: isMobile,
                            windowDays: windowDays,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _overview({
    required _InsightsView view,
    required bool isMobile,
    required bool sparse,
  }) {
    final spacing = sparse || isMobile ? AppSpacing.md : AppSpacing.lg;
    // Both fallbacks use the same snapshot. Keep this lazy and scoped to
    // this build so a refresh or consent change cannot reuse old evidence.
    final patterns = widget.personalPatterns;
    final report = patterns.valueOrNull;
    late final observations = report == null
        ? null
        : overviewObservations(report);
    // A sparse report refreshes all inputs together. A populated report
    // retries just the failed source and keeps the remaining cards in place.
    return Visibility(
      key: const ValueKey(_InsightsView.overview),
      visible: view == _InsightsView.overview,
      maintainState: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showPersonalPatterns) ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final panels = [
                  _PersonalStudyPatternCard(
                    patterns: patterns,
                    fallback: () => observations?.study,
                    onRetry: sparse
                        ? _refresh
                        : () => ref.invalidate(personalPatternsProvider),
                  ),

                  _SleepRecommendationCard(
                    value: widget.sleepRecommendation,
                    patterns: patterns,
                    fallback: () => observations?.sleep,
                    onRetry: sparse
                        ? _refresh
                        : () => ref.invalidate(sleepRecommendationProvider),
                  ),
                ];
                if (constraints.maxWidth >= 820 &&
                    MediaQuery.textScalerOf(context).scale(16) < 24) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: panels.first),
                      SizedBox(width: spacing),
                      Expanded(child: panels.last),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    panels.first,
                    SizedBox(height: spacing),
                    panels.last,
                  ],
                );
              },
            ),
            if (_watchCard(ref.watch(insightsWindowDaysProvider))
                case final card?)
              card,
          ] else
            _CoachingObservationCard(
              observation: const CoachingObservationBuilder().build(
                widget.report,
              ),
            ),
          SizedBox(height: spacing),
          if (widget.skillset != null) ...[
            _SkillsetProfileCard(
              skillset: widget.skillset!,
              onRetry: sparse
                  ? _refresh
                  : () => ref.invalidate(skillsetProfileProvider),
            ),
            if (!sparse) SizedBox(height: spacing),
          ],
        ],
      ),
    );
  }

  List<Widget> _advancedChildren({
    required bool isMobile,
    required int windowDays,
  }) {
    final pane = ref.watch(_advancedPaneProvider);
    return [
      _AdvancedPaneTabs(selected: pane, onSelected: _selectPane),
      const SizedBox(height: AppSpacing.md),
      if (const {
        _AdvancedPane.topPatterns,
        _AdvancedPane.trend,
        _AdvancedPane.skillset,
        _AdvancedPane.matrix,
      }.contains(pane)) ...[
        _windowSelector(isMobile: isMobile, windowDays: windowDays),
        const SizedBox(height: AppSpacing.md),
      ],
      switch (pane) {
        _AdvancedPane.compare => Column(
          children: [
            _controlsPanel(isMobile: isMobile, windowDays: windowDays),
            const SizedBox(height: AppSpacing.md),
            _CorrelationCard(
              metricA: widget.report.metricById(_metricAId),
              metricB: widget.report.metricById(_metricBId),
              result: widget.report.resultFor(_metricAId, _metricBId),
              values: const CorrelationAnalyzer().pairValues(
                points: widget.report.pointsForPair(_metricAId, _metricBId),
                metricAId: _metricAId,
                metricBId: _metricBId,
              ),
              isMobile: isMobile,
              onExpandWindow: windowDays >= maximumInsightsWindowDays
                  ? null
                  : () => ref.read(insightsWindowDaysProvider.notifier).state =
                        insightsWindowDayOptions.firstWhere(
                          (days) => days > windowDays,
                        ),
            ),
          ],
        ),
        _AdvancedPane.topPatterns => _TopPatternsCard(
          report: widget.report,
          isMobile: isMobile,
        ),
        _AdvancedPane.trend => _trendOverlayCard(isMobile: isMobile),
        _AdvancedPane.skillset => _skillsetCard(),
        _AdvancedPane.past => const PeriodComparisonCard(),
        _AdvancedPane.matrix => _correlationMatrixCard(isMobile: isMobile),
        _AdvancedPane.discovered =>
          widget.insights.hasValue
              ? _DiscoveredPatternsCard(
                  insights: widget.insights.requireValue,
                  isMobile: isMobile,
                )
              : widget.insights.hasError
              ? const SizedBox.shrink() // The page already exposes Retry.
              : const TabProgress(),
      },
      if (pane == _AdvancedPane.topPatterns)
        if (_watchCard(windowDays, showBars: true) case final card?) card,
    ];
  }

  Widget _windowSelector({required bool isMobile, required int windowDays}) =>
      _WindowSelector(
        value: windowDays,
        compact: isMobile,
        onChanged: (days) =>
            ref.read(insightsWindowDaysProvider.notifier).state = days,
      );

  Widget? _watchCard(int days, {bool showBars = false}) {
    final patterns = widget.personalPatterns.asData?.value;
    if (!widget.showPersonalPatterns ||
        patterns == null ||
        patterns.status == PersonalPatternsStatus.disabled) {
      return null;
    }
    final rows = patterns.watchAssociations
        .where((item) => item.days == days)
        .toList();
    if (rows.isEmpty) return null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: _WatchPatterns(days: days, rows: rows, showBars: showBars),
    );
  }

  Widget _skillsetCard() => InsightsSkillsetCard(
    report:
        widget.showPersonalPatterns &&
            widget.personalPatterns.valueOrNull?.supportsSkillsetCapture == true
        ? skillsetReport(
            widget.personalPatterns.requireValue!.skillsetPoints,
            widget.personalPatterns.requireValue!.window.localEndsOn,
            ref.watch(insightsWindowDaysProvider),
          )
        : widget.report,
    isDemo: !widget.showPersonalPatterns,
    selectedIds: ref.watch(skillsetDimensionsProvider),
    chartView: ref.watch(skillsetDisplayPreferencesProvider).chart,
    onChartChanged: (chart) => _saveSkillsetDisplay(
      ref.read(skillsetDisplayPreferencesProvider.notifier).selectChart(chart),
    ),
    onToggle: (id) {
      _saveSkillsetDisplay(
        ref.read(skillsetDisplayPreferencesProvider.notifier).toggle(id),
      );
    },
  );

  Future<void> _saveSkillsetDisplay(Future<bool> save) async {
    final saved = await save;
    if (!mounted || saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Selection changed, but could not be saved on this device.',
        ),
      ),
    );
  }

  Widget _controlsPanel({required bool isMobile, required int windowDays}) {
    return _ControlsPanel(
      isMobile: isMobile,
      windowDays: windowDays,
      metrics: widget.report.metrics,
      metricAId: _metricAId,
      metricBId: _metricBId,
      onWindowChanged: (value) {
        ref.read(insightsWindowDaysProvider.notifier).state = value;
      },
      onMetricAChanged: (value) {
        if (value == null) return;
        setState(() {
          _metricAId = value;
          if (_invalidPair) _metricBId = _fallbackMetricId(_metricAId);
        });
      },
      onMetricBChanged: (value) {
        if (value == null) return;
        setState(() {
          _metricBId = value;
          if (_invalidPair) _metricAId = _fallbackMetricId(_metricBId);
        });
      },
    );
  }

  Widget _trendOverlayCard({required bool isMobile}) {
    return _TrendOverlayCard(
      report: widget.report,
      selectedMetricIds: _trendMetricIds,
      onMetricToggled: (metricId) {
        setState(() {
          if (_trendMetricIds.contains(metricId)) {
            if (_trendMetricIds.length > 1) {
              _trendMetricIds.remove(metricId);
            }
          } else if (_trendMetricIds.every(
            (selected) =>
                !const CorrelationPairPolicy().isBlocked(selected, metricId),
          )) {
            _trendMetricIds.add(metricId);
          }
        });
      },
      isMobile: isMobile,
    );
  }

  Widget _correlationMatrixCard({required bool isMobile}) {
    return _CorrelationMatrixCard(
      report: widget.report,
      selectedMetricAId: _metricAId,
      selectedMetricBId: _metricBId,
      isMobile: isMobile,
      onPairSelected: (metricAId, metricBId) {
        setState(() {
          _metricAId = metricAId;
          _metricBId = metricBId;
        });
      },
    );
  }

  bool get _invalidPair =>
      _metricAId == _metricBId ||
      const CorrelationPairPolicy().isBlocked(_metricAId, _metricBId);

  void _ensureSelectedMetricsExist() {
    final metricIds = widget.report.metrics.map((metric) => metric.id).toSet();
    if (!metricIds.contains(_metricAId)) {
      _metricAId = widget.report.metrics.first.id;
    }
    if (!metricIds.contains(_metricBId) || _invalidPair) {
      _metricBId = _fallbackMetricId(_metricAId);
    }
    _trendMetricIds.removeWhere((id) => !metricIds.contains(id));
    if (_trendMetricIds.length < 2 &&
        !_trendMetricIds.contains(_metricBId) &&
        _trendMetricIds.every(
          (selected) =>
              !const CorrelationPairPolicy().isBlocked(selected, _metricBId),
        )) {
      _trendMetricIds.add(_metricBId);
    }
    if (_trendMetricIds.isEmpty) {
      _trendMetricIds.add(_metricAId);
      _trendMetricIds.add(_metricBId);
    }
  }

  String _fallbackMetricId(String pairedWith) {
    String? first;
    String? focus;
    for (final metric in widget.report.metrics) {
      final id = metric.id;
      if (id == pairedWith ||
          const CorrelationPairPolicy().isBlocked(id, pairedWith)) {
        continue;
      }
      if (id == 'useful_progress') return id;
      if (id == 'focus_minutes') focus = id;
      first ??= id;
    }
    return focus ?? first ?? widget.report.metrics.first.id;
  }
}
