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
  /// Throws [ArgumentError] when `value`, `m` (mu/median) or `s` (sigma)
  /// are not greater than zero.
  double calculateZScore({
    required double value,
    required double l,
    required double m,
    required double s,
  }) {
    if (value <= 0) {
      throw ArgumentError.value(
        value,
        'value',
        'Value must be greater than zero.',
      );
    }

    if (m <= 0) {
      throw ArgumentError.value(
        m,
        'm',
        'M must be greater than zero.',
      );
    }

    if (s <= 0) {
      throw ArgumentError.value(
        s,
        's',
        'S must be greater than zero.',
      );
    }

    if (l == 0) {
      return log(value / m) / s;
    }

    return (pow(value / m, l) - 1) / (l * s);
  }
}
