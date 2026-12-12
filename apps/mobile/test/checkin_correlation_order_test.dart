import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/features/insights/domain/entities/correlation.dart';
import 'package:my_life_graph/features/insights/domain/services/checkin_correlations.dart';
import 'package:my_life_graph/features/insights/domain/services/correlation_analyzer.dart';

import 'checkin_correlations_test.dart' show fixture;

void main() {
  test('confidence uses the midpoint of each pair, even with missing days', () {
    const analyzer = CorrelationAnalyzer();
    final random = Random(2312);
    final expectedStatuses = <CorrelationStatus>{};
    for (final days in [7, 27, 28, 29, 42, 59, 90]) {
      final source = fixture(days);
      for (var i = 0; i < days; i++) {
        final values = source.skillsetPoints[i].values;
        if (i % 5 == 0) values.remove('energy_level');
        if (i % 7 != 0) values['mood_score'] = 1.0 + random.nextInt(10);
        if (i % 3 != 0) values['sleep_quality'] = 9.0 - i % 7;
        values['sport_activity'] = i < 15 ? 0 : (i % 3).toDouble();
        values['social_activity'] = 1;
      }
      source.skillsetPoints.shuffle(random);
      final report = checkInCorrelationReport(source, windowDays: 90);
      for (final result in report.results) {
        final metrics = report.metrics
            .where((m) => m.id == result.metricAId || m.id == result.metricBId)
            .toList();
        final pairs = report.points
            .where((p) => metrics.every((m) => p.values.containsKey(m.id)))
            .toList();
        CorrelationResult compare(List<CorrelationDataPoint> days) => analyzer
            .analyze(windowDays: 90, metrics: metrics, points: days)
            .results
            .single;
        final whole = compare(pairs);
        var expected = whole.status;
        if (whole.isReady) {
          final middle = pairs.length ~/ 2;
          final consistent =
              pairs.length >= 28 &&
              whole.coefficient!.abs() >= .2 &&
              [pairs.sublist(0, middle), pairs.sublist(middle)].every((half) {
                final value = compare(half).coefficient;
                return value != null &&
                    value.abs() >= .2 &&
                    value.sign == whole.coefficient!.sign;
              });
          expected = consistent
              ? CorrelationStatus.ready
              : CorrelationStatus.earlyEvidence;
        }
        expectedStatuses.add(expected);
        expect(
          result.status,
          expected,
          reason: '$days days, ${metrics.first.id} / ${metrics.last.id}',
        );
        expect(result.sampleSize, pairs.length);
        expect(result.coefficient, whole.coefficient);
        expect(result.summary, whole.summary);
        expect(result.isCheckInEvidence, isTrue);
      }
    }
    expect(
      expectedStatuses,
      containsAll([
        CorrelationStatus.ready,
        CorrelationStatus.earlyEvidence,
        CorrelationStatus.notEnoughVariation,
        CorrelationStatus.notEnoughData,
      ]),
    );
  });

  for (final count in [7, 28]) {
    for (final focus in [false, true]) {
      test(
        '$count check-in days, Focus=$focus: source ordering cannot change evidence',
        () {
          final source = fixture(count, focus: focus);
          final expected = checkInCorrelationReport(source, windowDays: 90);
          final random = Random(20261029);
          for (var trial = 0; trial < 40; trial++) {
            source.skillsetPoints.shuffle(random);
            final actual = checkInCorrelationReport(source, windowDays: 90);
            expect(actual.results.length, expected.results.length);
            for (final original in expected.results) {
              final result = actual.resultFor(
                original.metricAId,
                original.metricBId,
              )!;
              expect(
                result.sampleSize,
                original.sampleSize,
                reason: 'trial=$trial',
              );
              expect(result.status, original.status, reason: 'trial=$trial');
              expect(
                result.coefficient,
                original.coefficient == null
                    ? isNull
                    : closeTo(original.coefficient!, 1e-12),
              );
            }
            expect(
              actual.rankedResults.map((r) => [r.metricAId, r.metricBId]),
              expected.rankedResults.map((r) => [r.metricAId, r.metricBId]),
            );
          }
        },
      );
    }
  }
}
