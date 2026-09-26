import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_velocity_calculator.dart';

void main() {
  const calculator = GrowthVelocityCalculator();

  group('calculatePerYear', () {
    test('annualizes a gain measured over exactly one calendar year', () {
      final velocity = calculator.calculatePerYear(
        startValue: 7,
        endValue: 9,
        startAgeInDays: 0,
        endAgeInDays: 365.25,
      );

      expect(velocity, closeTo(2, 1e-9));
    });

    test('scales a 365 day period by the 365.25 day year', () {
      final velocity = calculator.calculatePerYear(
        startValue: 7,
        endValue: 9,
        startAgeInDays: 0,
        endAgeInDays: 365,
      );

      expect(velocity, closeTo(2 * 365.25 / 365, 1e-9));
    });

    test('scales a partial period up to a year', () {
      // 1 kg in 180 days is about 2.03 kg per year.
      final velocity = calculator.calculatePerYear(
        startValue: 7,
        endValue: 8,
        startAgeInDays: 0,
        endAgeInDays: 180,
      );

      expect(velocity, closeTo(1 / 180 * 365.25, 1e-9));
    });

    test('returns a negative velocity when weight is lost', () {
      final velocity = calculator.calculatePerYear(
        startValue: 9,
        endValue: 8,
        startAgeInDays: 0,
        endAgeInDays: 365.25,
      );

      expect(velocity, closeTo(-1, 1e-9));
    });

    test('returns zero when the measurement does not change', () {
      final velocity = calculator.calculatePerYear(
        startValue: 7,
        endValue: 7,
        startAgeInDays: 100,
        endAgeInDays: 460,
      );

      expect(velocity, closeTo(0, 1e-12));
    });

    test('is linear in the elapsed time', () {
      final halfYear = calculator.calculatePerYear(
        startValue: 7,
        endValue: 8,
        startAgeInDays: 0,
        endAgeInDays: 182.625,
      );
      final fullYear = calculator.calculatePerYear(
        startValue: 7,
        endValue: 8,
        startAgeInDays: 0,
        endAgeInDays: 365.25,
      );

      expect(halfYear, closeTo(fullYear * 2, 1e-9));
    });

    test('throws when the end age is not after the start age', () {
      expect(
        () => calculator.calculatePerYear(
          startValue: 7,
          endValue: 8,
          startAgeInDays: 365,
          endAgeInDays: 365,
        ),
        throwsArgumentError,
      );

      expect(
        () => calculator.calculatePerYear(
          startValue: 7,
          endValue: 8,
          startAgeInDays: 400,
          endAgeInDays: 365,
        ),
        throwsArgumentError,
      );
    });
  });
}
