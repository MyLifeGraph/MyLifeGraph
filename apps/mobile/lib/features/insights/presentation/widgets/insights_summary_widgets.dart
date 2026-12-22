part of '../pages/insights_page.dart';

class _InsightsLoadError extends StatelessWidget {
  const _InsightsLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(AppIcons.cloudOffOutlined, size: 36),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Could not load account insights.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Check your connection and try loading Insights again.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(AppIcons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InsightsViewToggle extends StatelessWidget {
  const _InsightsViewToggle({required this.selected, required this.onChanged});

  final _InsightsView selected;
  final ValueChanged<_InsightsView> onChanged;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: AppLiquidGlass.binaryPicker(
        context,
        SegmentedButton<_InsightsView>(
          key: const Key('insights-view-toggle'),
          expandedInsets: EdgeInsets.zero,
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            side: BorderSide.none,
            padding: const EdgeInsets.all(AppSpacing.sm),
          ),
          segments: [
            ButtonSegment(
              value: _InsightsView.overview,
              label: const Text('Overview'),
              icon: MediaQuery.textScalerOf(context).scale(14) <= 18
                  ? const Icon(AppIcons.insightsOutlined, size: 18)
                  : null,
            ),
            ButtonSegment(
              value: _InsightsView.advanced,
              label: const Text('Advanced'),
              icon: MediaQuery.textScalerOf(context).scale(14) <= 18
                  ? const Icon(AppIcons.tuneOutlined, size: 18)
                  : null,
            ),
          ],
          selected: {selected},
          onSelectionChanged: (values) => onChanged(values.single),
        ),
      ),
    ),
  );
}

class _SparseInsightsHome extends StatelessWidget {
  const _SparseInsightsHome({
    required this.view,
    required this.overview,
    required this.showAdvanced,
    required this.onViewChanged,
    required this.advancedPane,
    required this.onPaneSelected,
    required this.skillsetCard,
    required this.watchCard,
    required this.windowSelector,
    required this.isMobile,
    required this.report,
    required this.onRefresh,
    required this.readFailed,
  });

  final _InsightsView view;
  final Widget? overview;
  final bool showAdvanced;
  final ValueChanged<_InsightsView> onViewChanged;
  final _AdvancedPane advancedPane;
  final ValueChanged<_AdvancedPane> onPaneSelected;
  final Widget skillsetCard;
  final Widget? watchCard;
  final Widget windowSelector;
  final bool isMobile;
  final CorrelationReport report;
  final Future<void> Function() onRefresh;
  final bool readFailed;

  @override
  Widget build(BuildContext context) {
    final measured = report.metrics.isEmpty
        ? 'No comparable signal has enough data in this window yet.'
        : '${report.metrics.single.label} is available, but a relationship needs a second measured signal.';
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: onRefresh,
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
                    _InsightsHeader(isMobile: isMobile, onRefresh: onRefresh),
                    SizedBox(height: isMobile ? AppSpacing.lg : AppSpacing.xl),
                    _InsightsViewToggle(
                      selected: view,
                      onChanged: onViewChanged,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (readFailed) _InsightsLoadError(onRetry: onRefresh),
                    if (overview != null) overview!,
                    if (showAdvanced)
                      Visibility(
                        key: const ValueKey(_InsightsView.advanced),
                        visible: view == _InsightsView.advanced,
                        maintainState: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _AdvancedPaneTabs(
                              selected: advancedPane,
                              onSelected: onPaneSelected,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (advancedPane != _AdvancedPane.discovered &&
                                advancedPane != _AdvancedPane.past) ...[
                              windowSelector,
                              const SizedBox(height: AppSpacing.md),
                            ],
                            if (advancedPane == _AdvancedPane.skillset)
                              skillsetCard
                            else if (advancedPane == _AdvancedPane.past)
                              const PeriodComparisonCard()
                            else if (advancedPane ==
                                    _AdvancedPane.topPatterns &&
                                watchCard != null)
                              watchCard!
                            else
                              _InsightsPanel(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Not enough signals yet',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(measured),
                                  ],
                                ),
                              ),
                          ],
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
}

class _InsightsHeader extends StatelessWidget {
  const _InsightsHeader({required this.isMobile, required this.onRefresh});

  final bool isMobile;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return AppPageHeading(
      title: Text(
        'Insights',
        style: isMobile
            ? Theme.of(context).textTheme.headlineMedium
            : Theme.of(context).textTheme.headlineLarge,
      ),
      actions: AppHeaderActions(
        pageActions: [
          if (MediaQuery.sizeOf(context).width >= 600)
            _InsightsRefreshButton(onRefresh: onRefresh),
        ],
      ),
    );
  }
}

class _InsightsRefreshButton extends StatelessWidget {
  const _InsightsRefreshButton({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Refresh correlations',
      onPressed: () {
        AppHeaderActions.dismissForAction(context);
        onRefresh();
      },
      icon: const Icon(AppIcons.refresh),
    );
  }
}

class _OverviewObservationContent extends StatelessWidget {
  const _OverviewObservationContent({
    required this.heading,
    required this.icon,
    required this.observation,
    this.additionalDetails = const [],
    this.padding = const EdgeInsets.all(AppSpacing.md),
    required this.nextEvidence,
  });

  final String heading;
  final IconData icon;
  final OverviewObservation observation;
  final List<String> additionalDetails;
  final EdgeInsets padding;
  final String nextEvidence;

  @override
  Widget build(BuildContext context) {
    final early = observation.tier == OverviewObservationTier.preliminary;
    final supported = observation.tier == OverviewObservationTier.supported;
    final color = supported
        ? context.visualTokens.success
        : early
        ? context.visualTokens.attention
        : context.visualTokens.danger;
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  heading,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Tooltip(
                message: observation.label,
                child: Semantics(
                  label: observation.label,
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Tooltip.dismissAllToolTips();
                      showDialog<void>(
                        context: context,
                        builder: (context) => AlertDialog(
                          scrollable: true,
                          title: Row(
                            children: [
                              Icon(
                                supported
                                    ? AppIcons.checkCircleOutline
                                    : early
                                    ? AppIcons.warningAmberOutlined
                                    : AppIcons.infoOutline,
                                color: color,
                                size: 22,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(child: Text(observation.label)),
                            ],
                          ),
                          content: Text(
                            observation.isCorrelation
                                ? 'Based on: check-in data.\n${supported ? 'The association repeats in both time halves.' : 'Preliminary association.'}\n\n28 shared days and consistent results in both time halves are required for stronger evidence.\nAssociation does not prove cause.'
                                : early
                                ? 'Based on: ${observation.sourceLabel}.\nNot yet a reliable pattern.\n\nFor more reliable insights: $nextEvidence\nA supported comparison is also required.'
                                : 'General advice, not based on your data.\n\nNext: ${heading == 'SLEEP RECOMMENDATION' ? '7 valid days of sleep check-ins.' : '7 valid days of check-ins or Focus activity.'}\n${observation.missingSources.where((source) => heading != 'SLEEP RECOMMENDATION' || source.startsWith('Sleep history:')).join('\n')}',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Icon(
                      supported
                          ? AppIcons.checkCircleOutline
                          : early
                          ? AppIcons.warningAmberOutlined
                          : AppIcons.infoOutline,
                      size: 20,
                      color: color,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            observation.title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          LayoutBuilder(
            builder: (context, constraints) {
              final bullets = observation.bullets;
              final tiles =
                  bullets.length == 2 &&
                  !observation.isCorrelation &&
                  constraints.maxWidth >= 265 &&
                  MediaQuery.textScalerOf(context).scale(16) < 21 &&
                  bullets.every(
                    (b) => b.endsWith(' median') && b.contains(' · '),
                  );
              final metrics = [
                for (final bullet in bullets)
                  _OverviewMetricLine(
                    text: bullet,
                    isCorrelation: observation.isCorrelation,
                    tile: tiles,
                  ),
              ];
              if (tiles) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: metrics.first),
                          const SizedBox(width: 12),
                          Expanded(child: metrics.last),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Median · ${observation.observedDays} observed days',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.visualTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final metric in metrics)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: metric,
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${observation.label}${early || supported ? ' · ${observation.observedDays} observed days' : ''}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1),
          ExpansionTile(
            title: const Text('Details'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
            children: [
              _ObservationDetailRow(
                icon: AppIcons.stackedBarChartOutlined,
                title: 'Based on',
                value: early || supported
                    ? '${observation.sourceLabel} · ${observation.observedDays} observed days'
                    : 'General guidance · not your data',
              ),
              if (!supported)
                _ObservationDetailRow(
                  icon: AppIcons.infoOutline,
                  title: 'For more reliable insights',
                  value: observation.isCorrelation
                      ? '28 shared days and consistent results in both time halves.'
                      : early
                      ? nextEvidence
                      : heading == 'SLEEP RECOMMENDATION'
                      ? '7 valid days of sleep check-ins.'
                      : '7 valid days of check-ins or Focus activity.',
                ),
              _ObservationDetailRow(
                icon: AppIcons.descriptionOutlined,
                title: 'Interpretation',
                value: observation.isCorrelation
                    ? 'Association, not cause.'
                    : early
                    ? 'Observations, not a reliable pattern or cause.'
                    : 'General advice, not a personal finding.',
              ),
              const Divider(),
              ExpansionTile(
                title: const Text('Method & coverage'),
                leading: const Icon(AppIcons.infoOutline),
                tilePadding: EdgeInsets.zero,
                children: [
                  for (final detail in [
                    ...observation.details,
                    ...observation.missingSources,
                    ...additionalDetails,
                  ])
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Text(
                          detail,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                  for (final source in observation.sourceUrls)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        icon: const Icon(AppIcons.openInNew, size: 16),
                        label: Text(
                          source.contains('nhlbi')
                              ? 'Sleep guidance source'
                              : 'Study guidance source',
                        ),
                        onPressed: () async {
                          try {
                            if (!await launchUrl(
                              Uri.parse(source),
                              mode: LaunchMode.externalApplication,
                            )) {
                              throw StateError('Launch unavailable');
                            }
                          } catch (_) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Could not open source. Try again.',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewMetricLine extends StatelessWidget {
  const _OverviewMetricLine({
    required this.text,
    required this.isCorrelation,
    required this.tile,
  });
  final bool tile;

  final String text;
  final bool isCorrelation;

  // Presentation only: retain the complete authoritative summary, including
  // median/unit qualifiers. Unknown future copy remains readable without an icon.
  IconData? get icon {
    if (isCorrelation) return AppIcons.autoGraphOutlined;
    for (final metric in <String, IconData>{
      'Energy': AppIcons.boltOutlined,
      'Mood': AppIcons.moodOutlined,
      'Stress': AppIcons.selfImprovementOutlined,
      'Sleep duration': AppIcons.bedOutlined,
      'Sleep quality': AppIcons.starFourOutlined,
    }.entries) {
      if (text.startsWith('${metric.key} ·')) return metric.value;
    }
    if (text.contains(' terminal Focus sessions ·')) {
      return AppIcons.timerOutlined;
    }
    if (text.endsWith('% completed')) return AppIcons.taskAltOutlined;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final metricIcon = icon;
    if (metricIcon == null) return Text(text);
    if (tile) {
      final theme = Theme.of(context).textTheme;
      final tokens = context.visualTokens;
      final divider = text.indexOf(' · ');
      final label = text.substring(0, divider);
      final value = text.substring(divider + 3, text.length - ' median'.length);
      final color = switch (label) {
        'Energy' => tokens.info,
        'Mood' => tokens.success,
        'Sleep duration' => tokens.dataViolet,
        _ => tokens.brand,
      };
      return Semantics(
        label: text,
        excludeSemantics: true,
        child: Column(
          key: ValueKey('overview-metric-$text'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(metricIcon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: theme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
            Text(value, style: theme.titleLarge),
          ],
        ),
      );
    }
    return Row(
      key: ValueKey('overview-metric-$text'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Icon(
              metricIcon,
              size: 20,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _ObservationDetailRow extends StatelessWidget {
  const _ObservationDetailRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIconBadge(icon: icon),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              Text(value, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PersonalStudyPatternCard extends StatelessWidget {
  const _PersonalStudyPatternCard({
    required this.patterns,
    required this.fallback,
    required this.onRetry,
  });

  final OverviewObservation? Function() fallback;
  final AsyncValue<PersonalPatterns?> patterns;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _InsightsPanel(
      panelKey: const Key('personal-study-pattern-panel'),
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          container: true,
          label: 'Personal study pattern',
          child: patterns.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: AppSpacing.md),
                  Expanded(child: Text('Loading personal study pattern…')),
                ],
              ),
            ),
            error: (error, __) => Padding(
              key: const Key('personal-study-pattern-error'),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PERSONAL STUDY PATTERN',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Personal evidence is temporarily unavailable.',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Your Focus history is unchanged. Try loading the pattern '
                    'again.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(AppIcons.refresh),
                    label: const Text('Retry personal pattern'),
                  ),
                ],
              ),
            ),
            data: (value) {
              if (value == null) return const SizedBox.shrink();
              return _PersonalStudyPatternContent(
                patterns: value,
                fallback: fallback,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PersonalStudyPatternContent extends StatelessWidget {
  const _PersonalStudyPatternContent({
    required this.patterns,
    required this.fallback,
  });

  final OverviewObservation? Function() fallback;
  final PersonalPatterns patterns;

  @override
  Widget build(BuildContext context) {
    if (patterns.status != PersonalPatternsStatus.disabled &&
        patterns.patterns.isEmpty) {
      final observation = fallback();
      if (observation != null) {
        return _OverviewObservationContent(
          heading: 'PERSONAL STUDY PATTERN',
          icon: AppIcons.schoolOutlined,
          observation: observation,
          nextEvidence:
              'Rated Focus sessions (${patterns.sample.ratedSessions}/20), spanning at least 28 days.',
          additionalDetails: [
            patterns.summary,
            '${patterns.sample.ratedSessions} rated sessions · ${patterns.sample.ratedLocalDays} rated days · ${patterns.timezone} · 90-day window',
            ...patterns.limitations,
          ],
        );
      }
    }
    final status = switch (patterns.status) {
      PersonalPatternsStatus.disabled => 'Disabled',
      PersonalPatternsStatus.collecting => 'Collecting',
      PersonalPatternsStatus.emerging => 'Emerging',
      PersonalPatternsStatus.stable => 'Stable',
    };
    final coverage = (patterns.sample.ratingCoverage * 100).round();
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(
                AppIcons.schoolOutlined,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              Text(
                'PERSONAL STUDY PATTERN',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              AppStatusPill(
                label: status,
                icon: patterns.status == PersonalPatternsStatus.stable
                    ? AppIcons.checkCircleOutline
                    : AppIcons.warningAmberOutlined,
                tone: patterns.status == PersonalPatternsStatus.stable
                    ? AppStatusTone.success
                    : patterns.status == PersonalPatternsStatus.disabled
                    ? AppStatusTone.neutral
                    : AppStatusTone.attention,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            patterns.summary,
            key: const Key('personal-study-pattern-summary'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${patterns.sample.ratedSessions} rated sessions · $coverage% coverage · 90-day window',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
    if (patterns.status == PersonalPatternsStatus.disabled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${patterns.timezone} · '
                  '${patterns.sample.ratedLocalDays} rated days',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(patterns.limitations.first),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        ExpansionTile(
          key: const Key('personal-study-pattern-evidence'),
          title: const Text('Details'),
          subtitle: Text(
            '${patterns.timezone} · '
            '${patterns.sample.ratedLocalDays} rated days',
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          children: [
            if (patterns.patterns.isEmpty)
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'No comparison has enough observations to display yet.',
                ),
              )
            else
              for (final pattern in patterns.patterns)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pattern.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(pattern.summary),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${pattern.evidence.preferredCount} in '
                        '${pattern.evidence.preferredGroup} · '
                        '${pattern.evidence.comparisonCount} in '
                        '${pattern.evidence.comparisonGroup}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      for (final detail in pattern.evidence.details)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(
                            '• $detail',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
            const Divider(),
            for (final limitation in patterns.limitations)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    '• $limitation',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SleepRecommendationCard extends StatelessWidget {
  const _SleepRecommendationCard({
    required this.value,
    required this.patterns,
    required this.fallback,
    required this.onRetry,
  });

  final OverviewObservation? Function() fallback;
  final AsyncValue<SleepRecommendation?> value;
  final AsyncValue<PersonalPatterns?> patterns;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _InsightsPanel(
      panelKey: const Key('sleep-recommendation-panel'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Semantics(
        container: true,
        label: 'Sleep recommendation',
        child: value.when(
          loading: () => const Row(
            key: Key('sleep-recommendation-loading'),
            children: [
              SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: AppSpacing.md),
              Expanded(child: Text('Loading sleep recommendation…')),
            ],
          ),
          error: (error, __) => Column(
            key: const Key('sleep-recommendation-error'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SLEEP RECOMMENDATION',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Sleep evidence is temporarily unavailable.',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Your study pattern is unchanged. No fallback window was created.',
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(AppIcons.refresh),
                label: const Text('Retry sleep recommendation'),
              ),
            ],
          ),
          data: (recommendation) => recommendation == null
              ? const SizedBox.shrink()
              : _SleepRecommendationContent(
                  value: recommendation,
                  fallback: fallback,
                  patterns: !patterns.hasError && !patterns.isLoading
                      ? patterns.valueOrNull
                      : null,
                ),
        ),
      ),
    );
  }
}

class _SleepRecommendationContent extends StatelessWidget {
  const _SleepRecommendationContent({
    required this.value,
    required this.fallback,
    this.patterns,
  });

  final OverviewObservation? Function() fallback;
  final SleepRecommendation value;
  final PersonalPatterns? patterns;

  @override
  Widget build(BuildContext context) {
    if (value.status != SleepRecommendationStatus.disabled &&
        value.recommendation == null &&
        patterns != null &&
        patterns!.status != PersonalPatternsStatus.disabled) {
      final observation = fallback();
      if (observation != null) {
        return KeyedSubtree(
          key: Key('sleep-recommendation-${value.status.name}'),
          child: _OverviewObservationContent(
            heading: 'SLEEP RECOMMENDATION',
            icon: AppIcons.bedtimeOutlined,
            observation: observation,
            nextEvidence:
                'Morning check-in + rated Focus session on the same day (${value.eligibleFocusDays}/30 days).',
            padding: EdgeInsets.zero,
            additionalDetails: [value.summary, ...value.limitations],
          ),
        );
      }
    }
    final (status, tone) = switch (value.status) {
      SleepRecommendationStatus.disabled => ('Disabled', AppStatusTone.neutral),
      SleepRecommendationStatus.collecting => (
        'Collecting ${value.progress}',
        AppStatusTone.info,
      ),
      SleepRecommendationStatus.unstable => (
        'Unstable',
        AppStatusTone.attention,
      ),
      SleepRecommendationStatus.ready => ('Ready', AppStatusTone.success),
    };
    final ready = value.recommendation;
    return Column(
      key: Key('sleep-recommendation-${value.status.name}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(
              AppIcons.bedtimeOutlined,
              size: 18,
              color: Theme.of(context).colorScheme.primary,
            ),
            Text(
              'SLEEP RECOMMENDATION',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            AppStatusPill(
              label: status,
              tone: tone,
              icon: ready != null ? AppIcons.checkCircleOutline : null,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          ready == null
              ? 'No stable window yet'
              : 'Best-supported sleep window',
          key: const Key('sleep-recommendation-title'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (ready == null)
          Text(value.summary)
        else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final inline =
                  constraints.maxWidth < 600 &&
                  constraints.maxWidth >= 260 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 18;
              final metricWidth = constraints.maxWidth < 600
                  ? constraints.maxWidth
                  : (constraints.maxWidth - AppSpacing.md * 2) / 3;
              return Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                children: [
                  SizedBox(
                    width: metricWidth,
                    child: _SleepWindowMetric(
                      inline: inline,
                      value: ready.bedtime.label,
                      label: 'Sleep start',
                    ),
                  ),
                  SizedBox(
                    width: metricWidth,
                    child: _SleepWindowMetric(
                      inline: inline,
                      value: ready.wakeTime.label,
                      label: 'Wake time',
                    ),
                  ),
                  SizedBox(
                    width: metricWidth,
                    child: _SleepWindowMetric(
                      inline: inline,
                      value: ready.duration.label,
                      label: 'Duration',
                    ),
                  ),
                ],
              );
            },
          ),
          if (ready.warning == 'below_confirmed_sleep_target') ...[
            const SizedBox(height: AppSpacing.md),
            const AppSurface(
              key: Key('sleep-recommendation-warning'),
              variant: AppSurfaceVariant.warning,
              padding: EdgeInsets.all(AppSpacing.md),
              child: Text(
                'This observed duration is below your median confirmed sleep '
                'target. Your target has not been changed.',
              ),
            ),
          ],
        ],
        if (ready != null || value.limitations.isNotEmpty)
          ExpansionTile(
            title: const Text('Details'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
            children: [
              if (ready != null) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(value.summary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${ready.candidateDays} matching days compared with '
                    '${ready.comparisonDays} other eligible days · ${value.timezone}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ] else
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${value.eligibleFocusDays} eligible Focus days · '
                    '${value.validNights} valid nights · 90-day window',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              for (final limitation in value.limitations)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      '• $limitation',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _SleepWindowMetric extends StatelessWidget {
  const _SleepWindowMetric({
    required this.label,
    required this.value,
    required this.inline,
  });

  final String label;
  final String value;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final caption = Text(label, style: theme.textTheme.bodyMedium);
    final number = Text(
      value,
      textAlign: TextAlign.start,
      style: theme.textTheme.titleMedium,
    );
    return inline
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 100, child: caption),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: number),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [caption, number],
          );
  }
}

class _InsightsCardLabel extends StatelessWidget {
  const _InsightsCardLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ExcludeSemantics(
          child: Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
      ],
    );
  }
}

class _CoachingObservationCard extends StatelessWidget {
  const _CoachingObservationCard({required this.observation});

  final CoachingObservation observation;

  @override
  Widget build(BuildContext context) {
    final confidence = switch (observation.confidence) {
      ObservationConfidence.insufficient => 'Insufficient',
      ObservationConfidence.emerging => 'Emerging',
      ObservationConfidence.stronger => 'Stronger',
    };
    return _InsightsPanel(
      panelKey: const Key('insights-observation-panel'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _InsightsCardLabel(
            icon: AppIcons.lightbulbOutline,
            label: 'ONE OBSERVATION',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            observation.title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(observation.summary),
          const SizedBox(height: AppSpacing.sm),
          Chip(
            label: Text('$confidence confidence'),
            visualDensity: VisualDensity.compact,
          ),
          ExpansionTile(
            title: const Text('Details'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: AppSpacing.sm),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${observation.evidenceWindow} · ${observation.dataQuality}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (observation.experiment != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primaryContainer.withAlpha(90),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Text(observation.experiment!),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SkillsetProfileCard extends StatelessWidget {
  const _SkillsetProfileCard({required this.skillset, required this.onRetry});

  final AsyncValue<SkillsetProfile> skillset;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _InsightsPanel(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: skillset.when(
        loading: () => const Row(
          children: [
            SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(child: Text('Loading example skill profile…')),
          ],
        ),
        error: (error, __) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _InsightsCardLabel(
              icon: AppIcons.autoGraphOutlined,
              label: 'EXAMPLE SKILL PROFILE',
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Example skill profile unavailable.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'This optional example could not be loaded. Your saved activity '
              'is unchanged.',
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(AppIcons.refresh),
              label: const Text('Retry example'),
            ),
          ],
        ),
        data: (profile) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _InsightsCardLabel(
              icon: AppIcons.autoGraphOutlined,
              label: 'EXAMPLE SKILL PROFILE',
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${profile.primaryArchetype} · ${profile.overallScore} / 100',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Local demo for ${profile.userName} · example data only',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            if (profile.scores.isEmpty)
              const Text('No individual skill signals were stored.')
            else
              ...profile.scores.map(
                (score) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final description = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            score.name,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            score.signal,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      );
                      final stackScore =
                          constraints.maxWidth < 280 ||
                          MediaQuery.textScalerOf(context).scale(14) > 21;
                      if (stackScore) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            description,
                            const SizedBox(height: AppSpacing.xs),
                            Text('${score.score} / 100'),
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: description),
                          const SizedBox(width: AppSpacing.md),
                          Text('${score.score} / 100'),
                        ],
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
