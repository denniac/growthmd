/// Computes growth velocity (e.g. weight, length or head circumference
/// velocity) between two measurements.
///
/// Used by the WHO velocity indicators over a time period.
class GrowthVelocityCalculator {
  const GrowthVelocityCalculator();

  /// Calculates the annualized velocity between two measurements.
  ///
  /// Formula:
  /// ```text
  ///                  endValue - startValue
  /// velocity  =  ────────────────────────── × 365.25
  ///                endAgeInDays - startAgeInDays
  /// ```
  ///
  /// The result is expressed per year (365.25-day calendar year).
  ///
  /// Throws [ArgumentError] when `endAgeInDays` is not greater than
  /// `startAgeInDays`.
  double calculatePerYear({
    required double startValue,
    required double endValue,
    required double startAgeInDays,
    required double endAgeInDays,
  }) {
    if (endAgeInDays <= startAgeInDays) {
      throw ArgumentError('End age must be greater than start age.');
    }

    final elapsedDays = endAgeInDays - startAgeInDays;

    return (endValue - startValue) / elapsedDays * 365.25;
  }
}
