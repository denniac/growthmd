import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/lms_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/percentile_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_curve.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/who_lms.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Turns the published WHO standards into the reference *curves* a growth chart
/// draws, as opposed to the single percentiles `GrowthCalculator` scores.
///
/// It is the second reader of [WhoStandardRepository]. `GrowthCalculator` asks
/// for the one row that covers a child and answers with a percentile; this asks
/// for every row of a range of ages and answers with the values the P3, P15,
/// P50, P85 and P97 bands take at each of them, which is what a charted curve
/// is. The band values are the published distribution inverted, never a
/// percentile computed from a measurement, so a curve cannot drift from the
/// percentiles the round reported.
class GrowthCurveCalculator {
  const GrowthCurveCalculator(this._standards);

  final WhoStandardRepository _standards;

  static const LMSCalculator _lms = LMSCalculator();
  static const PercentileCalculator _percentiles = PercentileCalculator();

  /// The percentile bands WHO charts for a child, outermost first.
  static const List<double> bands = [3, 15, 50, 85, 97];

  /// The band values a published `l`/`m`/`s` row takes, in [bands] order.
  ///
  /// The median is read as `m` itself rather than inverted, so the P50 of a
  /// curve is the published median with no inversion in between.
  static List<double> bandValues(WhoLms row) => [
    _valueAt(row, 3),
    _valueAt(row, 15),
    row.m,
    _valueAt(row, 85),
    _valueAt(row, 97),
  ];

  /// Reads the reference curve of [indicator] for [sex] from [fromMonth] to
  /// [toMonth] inclusive, one row per month.
  ///
  /// The curve stops at the end of the published coverage instead of failing:
  /// WHO does not publish every indicator from birth, and a curve that stops
  /// early is a shorter chart, not a wrong one. A curve with no rows at all
  /// would be indistinguishable from an empty one, so that case reports the
  /// typed WHO failure instead.
  ///
  /// Throws a `WhoStandardsException` when no published row covers any position
  /// of the requested range.
  Future<GrowthCurve> calculate({
    required GrowthIndicator indicator,
    required Sex sex,
    required int fromMonth,
    required int toMonth,
  }) async {
    if (toMonth < fromMonth) {
      throw ArgumentError.value(
        toMonth,
        'toMonth',
        'The range must not end before it starts.',
      );
    }

    final rows = <GrowthCurveRow>[];

    for (var month = fromMonth; month <= toMonth; month++) {
      final day = (month * Age.daysPerMonth).round().toDouble();
      final published = await _publishedAt(indicator, sex, day);

      // Past the last published day: the curve ends here.
      if (published == null) break;

      // The repository resolves the published row and raises a typed failure
      // when none covers the day, so a row is always here. An empty list would
      // mean a broken implementation, not a missing standard, and it must not
      // be read as the end of the coverage.
      if (published.isEmpty) {
        throw WhoStandardNotAvailableException(
          'The "$indicator" standard for sex "${sex.name}" answered no row for '
          'month $month (day ${day.toInt()}).',
        );
      }

      final row = published.first;
      final values = bandValues(row);

      rows.add(
        GrowthCurveRow(
          month: month.toDouble(),
          p3: values[0],
          p15: values[1],
          p50: values[2],
          p85: values[3],
          p97: values[4],
        ),
      );
    }

    if (rows.isEmpty) {
      throw WhoStandardNotAvailableException(
        'The "$indicator" standard for sex "${sex.name}" publishes no row '
        'between months $fromMonth and $toMonth.',
      );
    }

    return GrowthCurve(indicator: indicator, sex: sex, rows: rows);
  }

  /// The published row covering [day], or null when the coverage of
  /// [indicator] ends before it.
  Future<List<WhoLms>?> _publishedAt(
    GrowthIndicator indicator,
    Sex sex,
    double day,
  ) async {
    try {
      return await _standards.getStandards(
        indicator: indicator,
        sex: sex,
        position: day,
      );
    } on WhoStandardOutOfRangeException {
      return null;
    }
  }

  static double _valueAt(WhoLms row, double percentile) => _lms.calculateValue(
    zScore: _percentiles.zFromPercentile(percentile),
    l: row.l,
    m: row.m,
    s: row.s,
  );
}
