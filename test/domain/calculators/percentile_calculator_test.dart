import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/calculators/percentile_calculator.dart';

void main() {
  const calculator = PercentileCalculator();

  // The Abramowitz & Stegun approximation carries about 1.5e-7 of absolute
  // error on the error function, which is 7.5e-6 percentile points.
  const tolerance = 1e-4;

  // Exact normal quantiles, so the assertion measures the approximation error
  // rather than the rounding of the input.
  const z90 = 1.2815515655446008;
  const z97 = 1.8807936081512504;
  const z975 = 1.9599639845400536;

  group('fromZScore', () {
    test('maps a zero z-score to the 50th percentile', () {
      expect(calculator.fromZScore(0), closeTo(50, tolerance));
    });

    test('maps the 90th and 10th percentiles', () {
      expect(calculator.fromZScore(z90), closeTo(90, tolerance));
      expect(calculator.fromZScore(-z90), closeTo(10, tolerance));
    });

    test('maps the 97th and 3rd percentiles', () {
      expect(calculator.fromZScore(z97), closeTo(97, tolerance));
      expect(calculator.fromZScore(-z97), closeTo(3, tolerance));
    });

    test('maps the two sided 95% cut points', () {
      expect(calculator.fromZScore(z975), closeTo(97.5, tolerance));
      expect(calculator.fromZScore(-z975), closeTo(2.5, tolerance));
    });

    test('maps the WHO malnutrition cut points', () {
      // z < -3 severe underweight, z < -2 underweight.
      expect(calculator.fromZScore(-3), lessThan(0.2));
      expect(calculator.fromZScore(-2), closeTo(2.275, 0.01));
    });

    test('is symmetric around the median', () {
      for (final z in [0.5, 1.0, 2.0, 3.0]) {
        expect(
          calculator.fromZScore(z) + calculator.fromZScore(-z),
          closeTo(100, tolerance),
        );
      }
    });

    test('is monotonically increasing', () {
      var previous = double.negativeInfinity;

      for (var z = -6.0; z <= 6.0; z += 0.25) {
        final percentile = calculator.fromZScore(z);

        expect(percentile, greaterThanOrEqualTo(previous));
        previous = percentile;
      }
    });

    test('stays within the 0 to 100 percentile bounds', () {
      for (var z = -40.0; z <= 40.0; z += 0.5) {
        final percentile = calculator.fromZScore(z);

        expect(percentile, inInclusiveRange(0, 100));
      }
    });
  });

  group('zFromPercentile', () {
    test('maps the 50th percentile to a zero z-score', () {
      expect(calculator.zFromPercentile(50), closeTo(0, tolerance));
    });

    test('maps the WHO charted bands', () {
      expect(calculator.zFromPercentile(3), closeTo(-z97, 1e-3));
      expect(calculator.zFromPercentile(97), closeTo(z97, 1e-3));
      expect(calculator.zFromPercentile(15), closeTo(-1.036, 1e-3));
      expect(calculator.zFromPercentile(85), closeTo(1.036, 1e-3));
    });

    test('maps the two sided 95% cut points', () {
      expect(calculator.zFromPercentile(97.5), closeTo(z975, 1e-3));
      expect(calculator.zFromPercentile(2.5), closeTo(-z975, 1e-3));
    });

    test('is the exact inverse of fromZScore', () {
      for (var percentile = 0.5; percentile < 100; percentile += 0.5) {
        expect(
          calculator.fromZScore(calculator.zFromPercentile(percentile)),
          closeTo(percentile, 1e-3),
          reason: 'percentile=$percentile',
        );
      }
    });

    test('is symmetric around the median', () {
      for (final percentile in [10.0, 25.0, 40.0, 60.0, 75.0, 90.0]) {
        expect(
          calculator.zFromPercentile(percentile) +
              calculator.zFromPercentile(100 - percentile),
          closeTo(0, 1e-6),
        );
      }
    });

    test('throws at or beyond either tail of the distribution', () {
      expect(() => calculator.zFromPercentile(0), throwsArgumentError);
      expect(() => calculator.zFromPercentile(100), throwsArgumentError);
      expect(() => calculator.zFromPercentile(-1), throwsArgumentError);
      expect(() => calculator.zFromPercentile(101), throwsArgumentError);
    });
  });
}
