import 'dart:math';

/// Calculates growth z-scores using the LMS method described by the WHO
/// child growth standards.
///
/// The LMS method describes an anthropometric measurement distribution by
/// three power-transformation parameters:
/// * `l` (lambda): the Box-Cox power transformation.
/// * `m` (mu): the median.
/// * `s` (sigma): the generalized coefficient of variation.
class LMSCalculator {
  const LMSCalculator();

  /// Computes the z-score of a measurement from the LMS parameters.
  ///
  /// Formula:
  /// ```text
  ///         (x/M)^L - 1
  /// z  =  ─────────────     if L != 0
  ///           L · S
  ///         ln(x/M)
  /// z  =  ──────────        if L == 0
  ///             S
  /// ```
  ///
  /// When [restrictTails] is `true`, applies the WHO 2006 restricted LMS
  /// linearization (`SD23`) for extreme values outside `[-3, +3]` SD:
  /// ```text
  /// z* =  3 + (x - SD3pos) / (SD3pos - SD2pos)   if z > 3
  /// z* = -3 + (x - SD3neg) / (SD2neg - SD3neg)   if z < -3
  /// ```
  ///
  /// Throws [ArgumentError] when `value`, `m` (mu/median) or `s` (sigma)
  /// are not greater than zero.
  double calculateZScore({
    required double value,
    required double l,
    required double m,
    required double s,
    bool restrictTails = false,
  }) {
    if (value <= 0) {
      throw ArgumentError.value(
        value,
        'value',
        'Value must be greater than zero.',
      );
    }

    if (m <= 0) {
      throw ArgumentError.value(m, 'm', 'M must be greater than zero.');
    }

    if (s <= 0) {
      throw ArgumentError.value(s, 's', 'S must be greater than zero.');
    }

    if (restrictTails) {
      final sd3pos = calculateValue(zScore: 3, l: l, m: m, s: s);
      if (value > sd3pos) {
        final sd2pos = calculateValue(zScore: 2, l: l, m: m, s: s);
        return 3 + (value - sd3pos) / (sd3pos - sd2pos);
      }

      final sd3neg = calculateValue(zScore: -3, l: l, m: m, s: s);
      if (value < sd3neg) {
        final sd2neg = calculateValue(zScore: -2, l: l, m: m, s: s);
        return -3 + (value - sd3neg) / (sd2neg - sd3neg);
      }
    }

    if (l == 0) {
      return log(value / m) / s;
    }

    return (pow(value / m, l) - 1) / (l * s);
  }

  /// Computes the measurement a z-score stands for: the exact inverse of
  /// [calculateZScore] for the same `l`/`m`/`s` triple.
  ///
  /// This is what draws a reference curve. WHO publishes the distribution, not
  /// the values of its percentile bands, so P3/P15/P50/P85/P97 are read by
  /// inverting the method: the z-score of each band is turned back into the
  /// measurement it belongs to, month by month.
  ///
  /// Formula:
  /// ```text
  /// x  =  M · (1 + L·S·z) ^ (1/L)     if L != 0
  /// x  =  M · exp(S·z)                if L == 0
  /// ```
  ///
  /// Throws [ArgumentError] when `m` (mu/median) or `s` (sigma) is not greater
  /// than zero, or when `1 + L·S·z` is not positive - which happens when `l` is
  /// negative and the z-score is far enough from the median that the Box-Cox
  /// transformation leaves the domain of real powers.
  double calculateValue({
    required double zScore,
    required double l,
    required double m,
    required double s,
  }) {
    if (m <= 0) {
      throw ArgumentError.value(m, 'm', 'M must be greater than zero.');
    }

    if (s <= 0) {
      throw ArgumentError.value(s, 's', 'S must be greater than zero.');
    }

    if (l == 0) {
      return m * exp(s * zScore);
    }

    final transformed = 1 + l * s * zScore;

    if (transformed <= 0) {
      throw ArgumentError.value(
        transformed,
        'zScore',
        'The z-score is outside the domain of the L != 0 transformation.',
      );
    }

    return m * pow(transformed, 1 / l);
  }
}
