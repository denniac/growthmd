enum GrowthChartIndicator { weight, height, headCircumference }

class GrowthPoint {
  final double ageMonths;
  final double value;

  const GrowthPoint({required this.ageMonths, required this.value});
}

class GrowthChartData {
  final GrowthChartIndicator indicator;

  final List<GrowthPoint> p3;
  final List<GrowthPoint> p15;
  final List<GrowthPoint> p50;
  final List<GrowthPoint> p85;
  final List<GrowthPoint> p97;

  final GrowthPoint? patient;

  /// Every saved measurement of the child on this indicator, oldest first.
  ///
  /// A single round is one dot; two or more are joined into the child's own
  /// trajectory, which is what the history is read for. It is empty when the
  /// child has not been measured for this indicator.
  final List<GrowthPoint> patientTrajectory;

  /// The last month the X axis covers, which is always at least the end of the
  /// curve and past the patient's own age, so a measurement is never plotted
  /// outside the chart.
  final double maxMonths;

  /// How many months one X label covers. It keeps the label density constant
  /// whether the chart spans two years or five.
  final int monthInterval;

  /// The value range the Y axis covers, which always contains every plotted
  /// band and the patient's own point.
  ///
  /// It is read from the curve rather than fixed per indicator because the
  /// published bands grow with age: the height band reaches 118 cm by five
  /// years, and a fixed 110 cm ceiling would cut the top of the reference off
  /// the chart while still drawing it as if it ended there.
  final double minValue;
  final double maxValue;

  const GrowthChartData({
    required this.indicator,
    required this.p3,
    required this.p15,
    required this.p50,
    required this.p85,
    required this.p97,
    required this.maxMonths,
    required this.monthInterval,
    required this.minValue,
    required this.maxValue,
    this.patient,
    this.patientTrajectory = const [],
  });
}

/// How the value axis is labelled.
///
/// The range itself is not here: it depends on the curve being charted, so it
/// travels with the data instead of with the indicator.
class GrowthChartScale {
  final double interval;

  const GrowthChartScale({required this.interval});
}

class GrowthIndicatorConfig {
  final GrowthChartIndicator indicator;
  final String label;
  final String unit;
  final GrowthChartScale scale;

  const GrowthIndicatorConfig({
    required this.indicator,
    required this.label,
    required this.unit,
    required this.scale,
  });
}
