/// How a computed metric reads against the WHO distribution.
///
/// The three states mirror the reference layout in `DESIGN.md`: a child inside
/// one standard deviation of the median is [normal], between one and two is
/// [watch], and two or more is [alert].
enum GrowthStatus {
  normal,
  watch,
  alert;

  /// Distance from the median, in standard deviations, at which a metric stops
  /// being read as normal.
  static const double watchThreshold = 1;

  /// Distance from the median at which a metric becomes an alert.
  static const double alertThreshold = 2;

  /// Classifies a z-score. The comparison is symmetric on purpose: the sign of
  /// the deviation is already reported as the signed z-score on the card, and
  /// this state answers a different question - how far from the median the child
  /// sits.
  ///
  /// This is the coarse banding used by the result cards, not the full WHO
  /// per-indicator band set (weight-for-age and BMI-for-age place their upper
  /// boundary at +1 SD, head circumference is symmetric at ±2 SD). Tightening it
  /// per indicator means changing this factory only.
  static GrowthStatus fromZScore(double zScore) {
    final deviation = zScore.abs();

    if (deviation >= alertThreshold) return alert;
    if (deviation >= watchThreshold) return watch;

    return normal;
  }
}
