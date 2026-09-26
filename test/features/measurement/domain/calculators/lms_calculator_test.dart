import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/calculators/lms_calculator.dart';

void main() {
  const calculator = LMSCalculator();

  group('calculateZScore', () {
    test('returns zero when the value equals the median', () {
      expect(
        calculator.calculateZScore(value: 7.5, l: 0.38, m: 7.5, s: 0.14),
        closeTo(0, 1e-12),
      );
    });

    test('matches the log normal branch when L is zero', () {
      // z = ln(x / M) / S
      final z = calculator.calculateZScore(value: 10, l: 0, m: 8, s: 0.2);

      expect(z, closeTo(1.1157, 1e-4));
    });

    test('matches the power branch when L is not zero', () {
      // z = ((x / M) ^ L - 1) / (L * S)
      final z = calculator.calculateZScore(value: 8, l: 0.5, m: 7, s: 0.1);

      expect(z, closeTo(1.3809, 1e-4));
    });

    test('is positive above the median and negative below it', () {
      final above = calculator.calculateZScore(
        value: 9,
        l: 0.3,
        m: 7.5,
        s: 0.12,
      );
      final below = calculator.calculateZScore(
        value: 6,
        l: 0.3,
        m: 7.5,
        s: 0.12,
      );

      expect(above, greaterThan(0));
      expect(below, lessThan(0));
    });

    test('increases monotonically with the measurement', () {
      var previous = double.negativeInfinity;

      for (var value = 1.0; value <= 12.0; value += 0.5) {
        final z = calculator.calculateZScore(
          value: value,
          l: 0.35,
          m: 7.5,
          s: 0.13,
        );

        expect(z, greaterThan(previous));
        previous = z;
      }
    });

    test('matches the WHO reference case for weight-for-age', () {
      // Month 12, female, from the bundled asset: l -0.2024, m 8.9481, s 0.12268.
      final z = calculator.calculateZScore(
        value: 9.6,
        l: -0.2024,
        m: 8.9481,
        s: 0.12268,
      );

      expect(z, closeTo(0.5692, 1e-4));
    });

    test('returns exactly zero for a value equal to a WHO median', () {
      final z = calculator.calculateZScore(
        value: 8.9481,
        l: -0.2024,
        m: 8.9481,
        s: 0.12268,
      );

      expect(z, closeTo(0, 1e-12));
    });

    test('throws when the value is not greater than zero', () {
      expect(
        () => calculator.calculateZScore(value: 0, l: 0.3, m: 7.5, s: 0.12),
        throwsArgumentError,
      );

      expect(
        () => calculator.calculateZScore(value: -1, l: 0.3, m: 7.5, s: 0.12),
        throwsArgumentError,
      );
    });

    test('throws when the median is not greater than zero', () {
      expect(
        () => calculator.calculateZScore(value: 7, l: 0.3, m: 0, s: 0.12),
        throwsArgumentError,
      );
    });

    test('throws when sigma is not greater than zero', () {
      expect(
        () => calculator.calculateZScore(value: 7, l: 0.3, m: 7.5, s: 0),
        throwsArgumentError,
      );
    });
  });
}
