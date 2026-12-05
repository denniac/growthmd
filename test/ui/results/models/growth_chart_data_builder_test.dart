import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart'
    as chart;
import 'package:growthmd/features/measurement/domain/entities/growth_curve.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_chart_data_builder.dart';

/// One month of a curve, with the bands far enough apart to tell apart.
chart.GrowthPoint _point(double month, double value) =>
    chart.GrowthPoint(ageMonths: month, value: value);

List<GrowthCurveRow> _curve(List<double> medians) => [
  for (var month = 0; month < medians.length; month++)
    GrowthCurveRow(
      month: month.toDouble(),
      p3: medians[month] - 2,
      p15: medians[month] - 1,
      p50: medians[month],
      p85: medians[month] + 1,
      p97: medians[month] + 2,
    ),
];

/// Medians that climb the way a weight curve does, from 3 to 15 over two years.
List<double> _risingMedians(int months) => [
  for (var month = 0; month < months; month++) 3 + month * 0.5,
];

void main() {
  test('splits the curve into one band per reference', () {
    final data = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: _curve(_risingMedians(25)),
    );

    expect(data.p3, hasLength(25));
    expect(data.p15, hasLength(25));
    expect(data.p50, hasLength(25));
    expect(data.p85, hasLength(25));
    expect(data.p97, hasLength(25));
    expect(data.p50.first.ageMonths, 0);
    expect(data.p50.first.value, 3);
    expect(data.p50.last.ageMonths, 24);
    expect(data.p50.last.value, 15);
  });

  test('reads no band from another one', () {
    final data = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: _curve(_risingMedians(3)),
    );

    expect(data.p3.map((point) => point.value), [1, 1.5, 2]);
    expect(data.p97.map((point) => point.value), [5, 5.5, 6]);
  });

  test('covers the default age range whatever the curve stops at', () {
    final data = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: _curve(_risingMedians(12)),
    );

    expect(
      data.maxMonths,
      GrowthChartDataBuilder.defaultMaxMonths,
      reason: 'a curve that stops early is a shorter curve, not a shorter axis',
    );
  });

  test('grows the axis past the child, never past the curve', () {
    final rows = _curve(_risingMedians(31));

    final older = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: rows,
      patient: _point(30, 18),
    );

    expect(older.maxMonths, 30);
    expect(older.patient, isNotNull);
    expect(older.patient!.ageMonths, 30);
    expect(older.patient!.value, 18);
  });

  test('labels the axis as densely as the range allows', () {
    chart.GrowthChartData labelled(int months) =>
        GrowthChartDataBuilder.fromCurve(
          indicator: chart.GrowthChartIndicator.weight,
          rows: _curve(_risingMedians(months + 1)),
          patient: _point(months.toDouble(), 10),
        );

    expect(labelled(9).monthInterval, 1);
    expect(labelled(24).monthInterval, 1);
    expect(labelled(48).monthInterval, 2);
    expect(labelled(60).monthInterval, 3);
  });

  test('charts an indicator with no published row without failing', () {
    final data = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.headCircumference,
      rows: const [],
    );

    expect(data.p50, isEmpty);
    expect(data.patient, isNull);
    expect(data.maxMonths, GrowthChartDataBuilder.defaultMaxMonths);
  });

  test('spans the value axis over every band of the curve', () {
    // Two years of weight: P3 1 kg, P97 17 kg, labelled every 5 kg.
    final data = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: _curve(_risingMedians(25)),
    );

    expect(data.minValue, 0);
    expect(data.maxValue, 20);
  });

  test('rounds the value axis to the labels it prints', () {
    // A height band that reaches 118 cm must not be cut off by a 110 cm
    // ceiling, and the labels have to stay round numbers.
    final data = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.height,
      rows: [
        GrowthCurveRow(month: 0, p3: 45.6, p15: 48, p50: 50, p85: 52, p97: 54),
        GrowthCurveRow(
          month: 1,
          p3: 108,
          p15: 112,
          p50: 116,
          p85: 117,
          p97: 118.7,
        ),
      ],
    );

    expect(data.minValue, 40);
    expect(data.maxValue, 120);
  });

  test('joins every saved point of the child, oldest first', () {
    final data = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: _curve(_risingMedians(25)),
      trajectory: [_point(3, 5), _point(9, 7.5), _point(12, 8.2)],
    );

    expect(data.patientTrajectory.map((point) => point.ageMonths), [3, 9, 12]);
    expect(data.patientTrajectory.map((point) => point.value), [5, 7.5, 8.2]);
    expect(data.maxMonths, GrowthChartDataBuilder.defaultMaxMonths);
  });

  test('counts the trajectory when it reaches outside the band', () {
    final data = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: _curve(_risingMedians(25)),
      trajectory: [_point(3, 60), _point(40, 20)],
    );

    expect(data.maxMonths, 40);
    expect(data.maxValue, 60);
  });

  test('adds the opened round to the trajectory without duplicating it', () {
    final point = _point(9, 7.5);

    final once = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: _curve(_risingMedians(25)),
      patient: point,
      trajectory: [point],
    );
    final added = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: _curve(_risingMedians(25)),
      patient: point,
      trajectory: [_point(3, 5)],
    );

    expect(once.patientTrajectory, [point]);
    expect(added.patientTrajectory.map((point) => point.ageMonths), [3, 9]);
  });

  test('counts the patient when the child is outside the band', () {
    // A child under P3 is charted below the band on purpose: clipping the axis
    // at P3 would hide the very distance the reader came for.
    const rows = [
      GrowthCurveRow(
        month: 0,
        p3: 31.7,
        p15: 32.6,
        p50: 33.9,
        p85: 35.1,
        p97: 36.1,
      ),
      GrowthCurveRow(month: 1, p3: 38, p15: 39, p50: 40, p85: 41, p97: 42),
    ];

    final below = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.headCircumference,
      rows: rows,
      patient: _point(1, 28),
    );

    expect(below.minValue, 25, reason: 'the bands alone start at 30');

    final above = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.headCircumference,
      rows: rows,
      patient: _point(1, 57),
    );

    expect(above.maxValue, 60, reason: 'the bands alone stop at 45');
  });

  test('keeps the value axis plottable with nothing on it', () {
    final data = GrowthChartDataBuilder.fromCurve(
      indicator: chart.GrowthChartIndicator.weight,
      rows: const [],
    );

    expect(data.maxValue, greaterThan(data.minValue));
  });
}
