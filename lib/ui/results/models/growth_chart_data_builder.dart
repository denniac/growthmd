import 'dart:math' as math;

import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_curve.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_chart_scales.dart';

/// Maps the WHO reference curves of one indicator into what the chart draws.
///
/// The bands come from [GrowthCurveRow]s the domain read out of the published
/// standards, so nothing here computes a percentile: the mapper only decides
/// how much of the reference the axes span — how many months, how much value,
/// and how densely each axis is labelled — which are choices about reading the
/// chart rather than about the child.
final class GrowthChartDataBuilder {
  const GrowthChartDataBuilder._();

  /// The age range a chart covers on its own, the two years the mockup charts.
  /// A child older than this widens the axis instead of being clipped by it.
  static const double defaultMaxMonths = 24;

  /// The most X labels a chart prints. The interval grows with the range so a
  /// five-year-old is labelled as sparsely as a two-year-old rather than
  /// printing sixty numbers on top of each other.
  static const int _maxLabels = 24;

  /// Builds the chart data of one indicator from the curve read for it.
  ///
  /// [patient] is the child's own scored point for the same indicator, or null
  /// when the round did not measure it: the curves still chart without it.
  static GrowthChartData fromCurve({
    required GrowthChartIndicator indicator,
    required List<GrowthCurveRow> rows,
    GrowthPoint? patient,
    List<GrowthPoint> trajectory = const [],
  }) {
    final lastCurveMonth = rows.isEmpty ? 0.0 : rows.last.month;

    // The current round is part of the trajectory even when the caller only
    // has the one point, so a historical round still charts the child.
    final patientTrajectory = [...trajectory];

    if (patient != null &&
        !patientTrajectory.any(
          (point) =>
              point.ageMonths == patient.ageMonths &&
              point.value == patient.value,
        )) {
      patientTrajectory.add(patient);
    }

    final maxPatientMonth = patientTrajectory.fold<double>(
      0,
      (highest, point) => math.max(highest, point.ageMonths),
    );

    final maxMonths = math.max(
      math.max(defaultMaxMonths, lastCurveMonth),
      maxPatientMonth,
    );

    List<GrowthPoint> band(double Function(GrowthCurveRow row) value) =>
        List.unmodifiable(
          rows.map(
            (row) => GrowthPoint(ageMonths: row.month, value: value(row)),
          ),
        );

    final interval = GrowthChartScales.forIndicator(indicator).interval;

    return GrowthChartData(
      indicator: indicator,
      p3: band((row) => row.p3),
      p15: band((row) => row.p15),
      p50: band((row) => row.p50),
      p85: band((row) => row.p85),
      p97: band((row) => row.p97),
      patient: patient,
      patientTrajectory: List.unmodifiable(patientTrajectory),
      maxMonths: maxMonths,
      monthInterval: math.max(1, (maxMonths / _maxLabels).ceil()),
      minValue: _lowerBound(interval, rows, patientTrajectory),
      maxValue: _upperBound(interval, rows, patientTrajectory),
    );
  }

  /// The lowest value the Y axis reaches, rounded down to a whole label so the
  /// reader is never given a number the axis does not print.
  ///
  /// The patient's own point counts: a child below P3 is charted outside the
  /// band on purpose, and an axis that stopped at P3 would hide the very
  /// distance a clinician is looking for.
  static double _lowerBound(
    double interval,
    List<GrowthCurveRow> rows,
    List<GrowthPoint> patientTrajectory,
  ) {
    final lowest = _lowestValue(rows, patientTrajectory);

    if (lowest == null) return 0;

    return (lowest / interval).floor() * interval;
  }

  static double _upperBound(
    double interval,
    List<GrowthCurveRow> rows,
    List<GrowthPoint> patientTrajectory,
  ) {
    final highest = _highestValue(rows, patientTrajectory);

    // Nothing is plotted, so the axis only has to be one label tall rather
    // than degenerate, which fl_chart cannot divide by.
    if (highest == null) return interval;

    return (highest / interval).ceil() * interval;
  }

  static double? _lowestValue(
    List<GrowthCurveRow> rows,
    List<GrowthPoint> patientTrajectory,
  ) {
    var lowest = patientTrajectory.isEmpty
        ? null
        : patientTrajectory.first.value;

    for (final point in patientTrajectory) {
      if (lowest == null || point.value < lowest) lowest = point.value;
    }

    for (final row in rows) {
      for (final value in [row.p3, row.p15, row.p50, row.p85, row.p97]) {
        if (lowest == null || value < lowest) lowest = value;
      }
    }

    return lowest;
  }

  static double? _highestValue(
    List<GrowthCurveRow> rows,
    List<GrowthPoint> patientTrajectory,
  ) {
    var highest = patientTrajectory.isEmpty
        ? null
        : patientTrajectory.first.value;

    for (final point in patientTrajectory) {
      if (highest == null || point.value > highest) highest = point.value;
    }

    for (final row in rows) {
      for (final value in [row.p3, row.p15, row.p50, row.p85, row.p97]) {
        if (highest == null || value > highest) highest = value;
      }
    }

    return highest;
  }
}
