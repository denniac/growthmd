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

    test('restricted tails keep [-3, +3] identical to standard LMS', () {
      const l = -0.6187;
      const m = 16.0189;
      const s = 0.07785;

      for (final zTarget in [-2.8, -1.0, 0.0, 1.5, 2.9]) {
        final value = calculator.calculateValue(
          zScore: zTarget,
          l: l,
          m: m,
          s: s,
        );
        expect(
          calculator.calculateZScore(
            value: value,
            l: l,
            m: m,
            s: s,
            restrictTails: true,
          ),
          closeTo(
            calculator.calculateZScore(value: value, l: l, m: m, s: s),
            1e-12,
          ),
        );
      }
    });

    test('restricted tails linearize |z| > 3 via SD23 (WHO 2006)', () {
      // BMI-for-age boy at 12 months (day 365) with negative L.
      const l = -0.3521;
      const m = 16.799;
      const s = 0.08032;

      final sd2pos = calculator.calculateValue(zScore: 2, l: l, m: m, s: s);
      final sd3pos = calculator.calculateValue(zScore: 3, l: l, m: m, s: s);
      final sd2neg = calculator.calculateValue(zScore: -2, l: l, m: m, s: s);
      final sd3neg = calculator.calculateValue(zScore: -3, l: l, m: m, s: s);

      final sd4pos = sd3pos + (sd3pos - sd2pos);
      final sd4neg = sd3neg - (sd2neg - sd3neg);

      expect(
        calculator.calculateZScore(
          value: sd4pos,
          l: l,
          m: m,
          s: s,
          restrictTails: true,
        ),
        closeTo(4.0, 1e-12),
      );
      expect(
        calculator.calculateZScore(
          value: sd4neg,
          l: l,
          m: m,
          s: s,
          restrictTails: true,
        ),
        closeTo(-4.0, 1e-12),
      );
    });
  });

  group('calculateValue', () {
    test('returns the median at a z-score of zero', () {
      expect(
        calculator.calculateValue(zScore: 0, l: 0.38, m: 7.5, s: 0.14),
        closeTo(7.5, 1e-12),
      );
    });

    test('matches the log normal branch when L is zero', () {
      // x = M · exp(S · z)
      final value = calculator.calculateValue(
        zScore: 1.1157,
        l: 0,
        m: 8,
        s: 0.2,
      );

      expect(value, closeTo(10, 1e-3));
    });

    test('matches the power branch when L is not zero', () {
      // x = M · (1 + L · S · z) ^ (1 / L)
      final value = calculator.calculateValue(
        zScore: 1.3809,
        l: 0.5,
        m: 7,
        s: 0.1,
      );

      expect(value, closeTo(8, 1e-3));
    });

    test('is the exact inverse of calculateZScore', () {
      const triples = [
        (l: 0.38, m: 7.5, s: 0.14),
        (l: 0.0, m: 43.2, s: 0.031),
        (l: -0.2024, m: 8.9481, s: 0.12268),
        (l: 1.4, m: 16.4, s: 0.09),
      ];

      for (final triple in triples) {
        for (final z in [-3.0, -1.96, -1.0, 0.0, 0.5, 1.0, 1.96, 3.0]) {
          final value = calculator.calculateValue(
            zScore: z,
            l: triple.l,
            m: triple.m,
            s: triple.s,
          );

          expect(
            calculator.calculateZScore(
              value: value,
              l: triple.l,
              m: triple.m,
              s: triple.s,
            ),
            closeTo(z, 1e-9),
            reason: 'z=$z at l=${triple.l} m=${triple.m} s=${triple.s}',
          );
        }
      }
    });

    test('increases monotonically with the z-score', () {
      var previous = double.negativeInfinity;

      for (var z = -3.0; z <= 3.0; z += 0.25) {
        final value = calculator.calculateValue(
          zScore: z,
          l: 0.35,
          m: 7.5,
          s: 0.13,
        );

        expect(value, greaterThan(previous));
        previous = value;
      }
    });

    test('throws when the median is not greater than zero', () {
      expect(
        () => calculator.calculateValue(zScore: 1, l: 0.3, m: 0, s: 0.12),
        throwsArgumentError,
      );
    });

    test('throws when sigma is not greater than zero', () {
      expect(
        () => calculator.calculateValue(zScore: 1, l: 0.3, m: 7.5, s: 0),
        throwsArgumentError,
      );
    });

    test('throws when the z-score leaves the domain of a negative L', () {
      // A negative lambda drives 1 + L·S·z through zero at z = 1 / (L · S), and
      // the WHO bands stay far from that point, so this only guards the edge.
      expect(
        () => calculator.calculateValue(zScore: 100, l: -0.5, m: 7.5, s: 0.1),
        throwsArgumentError,
      );
    });
  });
}
