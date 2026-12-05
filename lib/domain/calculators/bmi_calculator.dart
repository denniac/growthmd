/// Computes the Body Mass Index (BMI) for a child from weight and height.
///
/// BMI is used by the WHO growth standards for the BMI-for-age indicator.
/// Results are expressed in kg/m².
class BMICalculator {
  const BMICalculator();

  /// Calculates BMI from weight in kilograms and height in centimeters.
  ///
  /// Formula:
  /// ```text
  /// BMI  =  ──────────────────────────
  ///             (heightCm / 100)²
  /// ```
  ///
  /// Throws [ArgumentError] when `weightKg` or `heightCm` are not greater
  /// than zero.
  double calculate({required double weightKg, required double heightCm}) {
    if (weightKg <= 0) {
      throw ArgumentError.value(
        weightKg,
        'weightKg',
        'Weight must be greater than zero.',
      );
    }

    if (heightCm <= 0) {
      throw ArgumentError.value(
        heightCm,
        'heightCm',
        'Height must be greater than zero.',
      );
    }

    final heightMeters = heightCm / 100;

    return weightKg / (heightMeters * heightMeters);
  }
}
