import '../entities/correlation.dart';
import '../entities/personal_patterns.dart';
import 'correlation_analyzer.dart';

/// Additive display fallback. Never changes learned timing or backend evidence.
CorrelationReport checkInCorrelationReport(
  PersonalPatterns report, {
  required int windowDays,
  CorrelationAnalyzer analyzer = const CorrelationAnalyzer(),
}) {
  if (report.status == PersonalPatternsStatus.disabled) {
    return analyzer.analyze(windowDays: windowDays, points: const []);
  }
  final metrics = [
    ...correlationMetrics.where(
      (m) => const {
        'sleep_hours',
        'sleep_quality',
        'energy_level',
        'mood_score',
        'stress_level',
      }.contains(m.id),
    ),
    const CorrelationMetric(
      id: 'sport_activity',
      label: 'Sport',
      unit: '/2',
      category: 'Movement',
      higherIsPositive: true,
      role: CorrelationMetricRole.factor,
    ),
    const CorrelationMetric(
      id: 'social_activity',
      label: 'Social activity',
      unit: '/2',
      category: 'Behavior',
      higherIsPositive: true,
      role: CorrelationMetricRole.factor,
    ),
    const CorrelationMetric(
      id: 'study_motivation',
      label: 'Study motivation',
      unit: '/2',
      category: 'Mind',
      higherIsPositive: true,
      role: CorrelationMetricRole.outcome,
    ),
  ];
  DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  final end = day(report.window.localEndsOn);
  final start = end.subtract(
    Duration(days: normalizeInsightsWindowDays(windowDays) - 1),
  );
  final earliest = day(report.window.localStartsOn);
  // A repeated date is excluded entirely, regardless of observation order.
  final groups = <DateTime, CorrelationDataPoint?>{};
  for (final p in report.skillsetPoints) {
    if (p.date.hour != 0 ||
        p.date.minute != 0 ||
        p.date.second != 0 ||
        p.date.millisecond != 0 ||
        p.date.microsecond != 0) {
      continue;
    }
    final d = day(p.date);
    if (d.isBefore(start) || d.isBefore(earliest) || d.isAfter(end)) {
      continue;
    }
    groups[d] = groups.containsKey(d) ? null : p;
  }
  final points = <CorrelationDataPoint>[];
  for (final entry in groups.entries) {
    final point = entry.value;
    if (point == null) continue;
    final values = <String, double>{};
    for (final metric in metrics) {
      final value = point.values[metric.id];
      if (_valid(metric.id, value)) values[metric.id] = value!;
    }
    points.add(CorrelationDataPoint(date: entry.key, values: values));
  }
  final fallback = analyzer.analyze(
    windowDays: windowDays,
    points: points,
    metrics: metrics,
    checkInEvidence: true,
  );
  if (report.correlationPoints.isEmpty) return fallback;
  final original = analyzer.analyze(
    windowDays: windowDays,
    points: report.correlationDataPoints(windowDays: windowDays),
  );
  final combined = [...original.results];
  for (final candidate in fallback.results) {
    final previous = original.resultFor(
      candidate.metricAId,
      candidate.metricBId,
    );
    // Preserve every computable legacy comparison, including early evidence.
    // Never blend differently selected Focus/check-in observations in one pair.
    if (previous?.isReady == true) continue;
    if (previous != null &&
        !candidate.isReady &&
        candidate.sampleSize <= previous.sampleSize) {
      continue;
    }
    if (previous != null) combined.remove(previous);
    combined.add(candidate);
  }
  return CorrelationReport(
    windowDays: windowDays,
    metrics: [
      ...original.metrics,
      ...fallback.metrics.where(
        (m) => !original.metrics.any((v) => v.id == m.id),
      ),
    ],
    points: original.points,
    results: combined,
    checkInPoints: fallback.points,
  );
}

bool _valid(String id, double? value) =>
    value != null &&
    value.isFinite &&
    (id == 'sleep_hours'
        ? value > 0 && value <= 24
        : const {
            'sport_activity',
            'social_activity',
            'study_motivation',
          }.contains(id)
        ? value >= 0 && value <= 2 && value == value.truncateToDouble()
        : value >= 1 && value <= 10);
