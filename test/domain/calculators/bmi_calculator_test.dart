import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/calculators/bmi_calculator.dart';

void main() {
  const calculator = BMICalculator();

  group('calculate', () {
    test('returns weight divided by squared height in meters', () {
      expect(
        calculator.calculate(weightKg: 20, heightCm: 100),
        closeTo(20, 1e-12),
      );
    });

    test('matches a hand computed value', () {
      // 7.5 kg / (0.8 m)^2 = 11.71875
      expect(
        calculator.calculate(weightKg: 7.5, heightCm: 80),
        closeTo(11.71875, 1e-9),
      );
    });

    test('is consistent when the height is converted to meters first', () {
      const weightKg = 6.4;
      const heightCm = 64.0;
      const heightM = heightCm / 100;

      expect(
        calculator.calculate(weightKg: weightKg, heightCm: heightCm),
        closeTo(weightKg / (heightM * heightM), 1e-12),
      );
    });

    test('increases with weight and decreases with height', () {
      final base = calculator.calculate(weightKg: 10, heightCm: 90);

      expect(
        calculator.calculate(weightKg: 11, heightCm: 90),
        greaterThan(base),
      );
      expect(calculator.calculate(weightKg: 10, heightCm: 100), lessThan(base));
    });

    test('throws when the weight is not greater than zero', () {
      expect(
        () => calculator.calculate(weightKg: 0, heightCm: 80),
        throwsArgumentError,
      );

      expect(
        () => calculator.calculate(weightKg: -2, heightCm: 80),
        throwsArgumentError,
      );
    });

    test('throws when the height is not greater than zero', () {
      expect(
        () => calculator.calculate(weightKg: 5, heightCm: 0),
        throwsArgumentError,
      );
    });
  });
}
