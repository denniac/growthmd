import 'dart:math';

/// Converts a z-score into its corresponding growth percentile.
///
/// Assumes the measurement is normally distributed. Internally relies on
/// the standard normal cumulative distribution function (CDF).
class PercentileCalculator {
  const PercentileCalculator();

  /// The percentile is read on a 0-100 scale, so the two ends of the
  /// distribution are the open bounds of [zFromPercentile].
  static const double _lowestPercentile = 0;
  static const double _highestPercentile = 100;

  /// How many halvings [zFromPercentile] is allowed. Sixty-four is far more
  /// than a double can resolve, so the search lands on the same z-score every
  /// time for the same percentile.
  static const int _bisectionSteps = 64;

  /// Returns the percentile (0–100) equivalent of the given `zScore`.
  ///
  /// Uses the Abramowitz & Stegun approximation of the error function for
  /// the normal CDF.
  double fromZScore(double zScore) {
    return _normalCdf(zScore) * 100;
  }

  /// Returns the `zScore` equivalent of the given percentile: the exact inverse
  /// of [fromZScore].
  ///
  /// This is what reads a WHO percentile band off a published distribution.
  /// It is solved by bisection on the same CDF rather than by a second,
  /// independent approximation, so a band read at P3 comes back at P3 instead
  /// of drifting from it.
  ///
  /// Throws [ArgumentError] for a percentile at or beyond either end of the
  /// distribution: those are the tails, not a position on the curve, and there
  /// is no finite z-score that reaches them.
  double zFromPercentile(double percentile) {
    if (percentile <= _lowestPercentile || percentile >= _highestPercentile) {
      throw ArgumentError.value(
        percentile,
        'percentile',
        'Percentile must be between $_lowestPercentile and '
            '$_highestPercentile (both exclusive).',
      );
    }

    var low = -_zLimit;
    var high = _zLimit;

    for (var step = 0; step < _bisectionSteps; step++) {
      final middle = (low + high) / 2;

      if (fromZScore(middle) < percentile) {
        low = middle;
      } else {
        high = middle;
      }
    }

    return (low + high) / 2;
  }

  /// How far the search in [zFromPercentile] looks. Beyond this the CDF is the
  /// tails' asymptote, so a wider bracket would only add iterations.
  static const double _zLimit = 8;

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
