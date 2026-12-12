import 'dart:math' as math;
import 'dart:typed_data';

import '../entities/correlation.dart';

class CorrelationAnalyzer {
  const CorrelationAnalyzer();

  static const minimumSampleSize = 7;
  static const matureSampleSize = 14;

  CorrelationReport analyze({
    required int windowDays,
    required List<CorrelationDataPoint> points,
    List<CorrelationMetric> metrics = correlationMetrics,
    bool checkInEvidence = false,
  }) {
    final sortedPoints = points.toList(growable: false)
      ..sort((a, b) => a.date.compareTo(b.date));
    // Read each day once per signal. Missing entries keep their row index
    // so each pair still uses exactly its own shared days, in date order.
    final availableMetrics = <CorrelationMetric>[];
    final columns = <Float64List>[];
    for (final metric in metrics) {
      final column = Float64List(sortedPoints.length);
      var measured = false;
      for (var row = 0; row < sortedPoints.length; row++) {
        final value = sortedPoints[row].values[metric.id];
        if (value != null && value.isFinite) {
          column[row] = value;
          measured = true;
        } else {
          column[row] = double.nan;
        }
      }
      if (measured) {
        availableMetrics.add(metric);
        columns.add(column);
      }
    }
    final results = <CorrelationResult>[];

    for (var i = 0; i < availableMetrics.length; i++) {
      for (var j = i + 1; j < availableMetrics.length; j++) {
        results.add(
          _analyzePair(
            metricA: availableMetrics[i],
            metricB: availableMetrics[j],
            a: columns[i],
            b: columns[j],
            checkInDays: checkInEvidence ? sortedPoints : null,
          ),
        );
      }
    }

    return CorrelationReport(
      windowDays: windowDays,
      metrics: availableMetrics.toList(growable: false),
      points: sortedPoints,
      results: results,
      isCheckInFallback: checkInEvidence,
      checkInPoints: checkInEvidence ? sortedPoints : const [],
    );
  }

  List<MetricPairValues> pairValues({
    required List<CorrelationDataPoint> points,
    required String metricAId,
    required String metricBId,
  }) {
    if (const CorrelationPairPolicy().isBlocked(metricAId, metricBId)) {
      return const [];
    }
    return points
        .map((point) {
          final valueA = point.values[metricAId];
          final valueB = point.values[metricBId];
          if (valueA == null ||
              valueB == null ||
              !valueA.isFinite ||
              !valueB.isFinite) {
            return null;
          }
          return MetricPairValues(
            date: point.date,
            metricAValue: valueA,
            metricBValue: valueB,
          );
        })
        .nonNulls
        .toList(growable: false);
  }

  CorrelationResult _analyzePair({
    required CorrelationMetric metricA,
    required CorrelationMetric metricB,
    required Float64List a,
    required Float64List b,
    required List<CorrelationDataPoint>? checkInDays,
  }) {
    if (const CorrelationPairPolicy().isBlocked(metricA.id, metricB.id)) {
      return CorrelationResult(
        metricAId: metricA.id,
        metricBId: metricB.id,
        sampleSize: 0,
        isCheckInEvidence: checkInDays != null,
        status: CorrelationStatus.overlappingSignals,
        summary: 'Not compared · overlapping signals',
      );
    }

    final (count, coefficient) = _measure(a, b, 0, a.length);
    if (count < minimumSampleSize) {
      return CorrelationResult(
        metricAId: metricA.id,
        metricBId: metricB.id,
        sampleSize: count,
        isCheckInEvidence: checkInDays != null,
        status: CorrelationStatus.notEnoughData,
        summary:
            'Need at least $minimumSampleSize shared days to compare ${metricA.label} and ${metricB.label}.',
      );
    }

    if (coefficient == null) {
      return CorrelationResult(
        metricAId: metricA.id,
        metricBId: metricB.id,
        sampleSize: count,
        isCheckInEvidence: checkInDays != null,
        status: CorrelationStatus.notEnoughVariation,
        summary:
            '${metricA.label} and ${metricB.label} did not vary enough in this window.',
      );
    }

    final mature = checkInDays == null
        ? count >= matureSampleSize
        : _consistentCheckIns(checkInDays, a, b, count, coefficient);
    return CorrelationResult(
      metricAId: metricA.id,
      metricBId: metricB.id,
      sampleSize: count,
      coefficient: coefficient,
      isCheckInEvidence: checkInDays != null,
      status: mature
          ? CorrelationStatus.ready
          : CorrelationStatus.earlyEvidence,
      summary: _summary(metricA, metricB, coefficient),
    );
  }

  // Split by shared observations, not the midpoint of the whole calendar.
  // Reuse the ordered columns rather than constructing reports for both halves.
  bool _consistentCheckIns(
    List<CorrelationDataPoint> days,
    Float64List a,
    Float64List b,
    int count,
    double coefficient,
  ) {
    if (count < 28 || coefficient.abs() < .2) return false;
    var seen = 0;
    var first = 0;
    var middle = 0;
    var last = 0;
    for (var row = 0; row < a.length; row++) {
      if (a[row].isNaN || b[row].isNaN) continue;
      if (seen == 0) first = row;
      if (seen == count ~/ 2) middle = row;
      last = row;
      seen++;
    }
    if (days[last].date.difference(days[first].date).inDays < 27) return false;
    bool matches(double? value) =>
        value != null && value.abs() >= .2 && value.sign == coefficient.sign;
    return matches(_measure(a, b, first, middle).$2) &&
        matches(_measure(a, b, middle, last + 1).$2);
  }

  (int, double?) _measure(Float64List a, Float64List b, int start, int end) {
    var count = 0;
    var sumA = 0.0;
    var sumB = 0.0;
    for (var row = start; row < end; row++) {
      final x = a[row];
      final y = b[row];
      if (x.isNaN || y.isNaN) continue;
      count++;
      sumA += x;
      sumB += y;
    }
    if (count < minimumSampleSize) return (count, null);
    final meanA = sumA / count;
    final meanB = sumB / count;
    var numerator = 0.0;
    var sumSquaredA = 0.0;
    var sumSquaredB = 0.0;

    for (var row = start; row < end; row++) {
      final x = a[row];
      final y = b[row];
      if (x.isNaN || y.isNaN) continue;
      final diffA = x - meanA;
      final diffB = y - meanB;
      numerator += diffA * diffB;
      sumSquaredA += diffA * diffA;
      sumSquaredB += diffB * diffB;
    }

    final denominator = math.sqrt(sumSquaredA * sumSquaredB);
    return (
      count,
      denominator == 0 ? null : (numerator / denominator).clamp(-1, 1),
    );
  }

  String _summary(
    CorrelationMetric metricA,
    CorrelationMetric metricB,
    double coefficient,
  ) {
    final absValue = coefficient.abs();
    final direction = coefficient >= 0 ? 'move together' : 'move opposite';
    final strength = switch (absValue) {
      >= 0.7 => 'strongly',
      >= 0.4 => 'moderately',
      >= 0.2 => 'weakly',
      _ => 'only lightly',
    };

    return '${metricA.label} and ${metricB.label} $strength $direction in this window.';
  }
}
