import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// The WHO percentile bands read at one position along an indicator axis.
///
/// WHO publishes the distribution of a measurement, not the values its
/// percentile bands take, so a charted curve is the band values derived from the
/// published `l`/`m`/`s` row. One row covers one position - an age in months for
/// the age-based indicators - and a curve is the rows of a whole range of them.
final class GrowthCurveRow {
  const GrowthCurveRow({
    required this.month,
    required this.p3,
    required this.p15,
    required this.p50,
    required this.p85,
    required this.p97,
  });

  /// The position on the indicator axis this row covers, in months.
  final double month;

  final double p3;
  final double p15;
  final double p50;
  final double p85;
  final double p97;
}

/// The reference curves of one indicator for one child, over a range of ages.
///
/// It carries the [sex] it was read for because the curves differ by sex, and
/// the [indicator] because they differ by what they measure: a chart cannot
/// tell a weight curve from a length curve without them.
final class GrowthCurve {
  const GrowthCurve({
    required this.indicator,
    required this.sex,
    required this.rows,
  });

  final GrowthIndicator indicator;
  final Sex sex;

  /// The rows, ordered by [GrowthCurveRow.month] ascending.
  final List<GrowthCurveRow> rows;

  /// The last position the curve covers, which is where a chart has to stop for
  /// the child's own measurement to stay inside it.
  double get lastMonth => rows.isEmpty ? 0 : rows.last.month;
}
