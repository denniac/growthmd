import 'dart:math';

/// Converts a z-score into its corresponding growth percentile.
///
/// Assumes the measurement is normally distributed. Internally relies on
/// the standard normal cumulative distribution function (CDF).
class PercentileCalculator {
  const PercentileCalculator();

  /// Returns the percentile (0–100) equivalent of the given `zScore`.
  ///
  /// Uses the Abramowitz & Stegun approximation of the error function for
  /// the normal CDF.
  double fromZScore(double zScore) {
    return _normalCdf(zScore) * 100;
  }

  double _normalCdf(double z) {
    return 0.5 * (1 + _erf(z / sqrt(2)));
  }

  double _erf(double x) {
    const a1 = 0.254829592;
    const a2 = -0.284496736;
    const a3 = 1.421413741;
    const a4 = -1.453152027;
    const a5 = 1.061405429;
    const p = 0.3275911;

    final sign = x < 0 ? -1 : 1;
    final absX = x.abs();

    final t = 1 / (1 + p * absX);

    final y =
        1 -
        (((((a5 * t + a4) * t) + a3) * t + a2) * t + a1) *
            t *
            exp(-absX * absX);

    return sign * y;
  }
}
