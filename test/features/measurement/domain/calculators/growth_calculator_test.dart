import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/lms_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/percentile_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

import '../../../../support/fake_who_standard_repository.dart';

const _lms = LMSCalculator();
const _percentiles = PercentileCalculator();

/// The fake standards use `l = 0`, `s = 1`, so the expected z-score is exactly
/// `ln(value / median)`. Deriving the expectation from the same pure
/// calculators the production path uses keeps the test honest about the LMS and
/// percentile steps while still pinning the wiring.
double expectedZScore({
  required double value,
  required double median,
  double l = 0,
  double s = 1,
}) => _lms.calculateZScore(value: value, l: l, m: median, s: s);

double expectedPercentile(double zScore) => _percentiles.fromZScore(zScore);

GrowthPoint pointFor(GrowthResult result, GrowthIndicator indicator) =>
    result.points.firstWhere((point) => point.indicator == indicator);

void main() {
  late FakeWhoStandardRepository standards;
  late GrowthCalculator calculator;

  setUp(() {
    standards = FakeWhoStandardRepository();
    calculator = GrowthCalculator(standards);
  });

  const measurements = Measurements(
    weight: 7.5,
    height: 67,
    headCircumference: 43,
  );

  /// The 15th of one month to the 15th of the tenth is nine WHO months, the age
  /// the fake medians belong to.
  final profile = PatientProfile(
    sex: Sex.female,
    birthDate: DateTime(2024, 1, 15),
    measurementDate: DateTime(2024, 10, 15),
  );

  group('calculate', () {
    test(
      'returns one point per age-based indicator the data supports',
      () async {
        final result = await calculator.calculate(
          measurements: measurements,
          profile: profile,
        );

        expect(
          result.points.map((point) => point.indicator),
          containsAll([
            GrowthIndicator.weightForAge,
            GrowthIndicator.lengthForAge,
            GrowthIndicator.bmiForAge,
            GrowthIndicator.headCircumferenceForAge,
          ]),
        );
        expect(result.points, hasLength(4));
      },
    );

    test('omits head circumference when it was not measured', () async {
      final result = await calculator.calculate(
        measurements: const Measurements(weight: 7.5, height: 67),
        profile: profile,
      );

      expect(
        result.points.map((point) => point.indicator),
        isNot(contains(GrowthIndicator.headCircumferenceForAge)),
      );
      expect(result.points, hasLength(3));
    });

    test('asks for every standard on the child age in days', () async {
      await calculator.calculate(measurements: measurements, profile: profile);

      expect(standards.requests, isNotEmpty);
      expect(
        standards.requests.map((request) => request.position),
        everyElement(profile.age.days.toDouble()),
        reason: 'an indicator scored at the wrong day is silently wrong',
      );
    });

    test('reads every standard for the sex in the profile', () async {
      await calculator.calculate(
        measurements: measurements,
        profile: PatientProfile(
          sex: Sex.male,
          birthDate: DateTime(2024, 1, 15),
          measurementDate: DateTime(2024, 10, 15),
        ),
      );

      expect(
        standards.requests.map((request) => request.sex),
        everyElement(Sex.male),
      );
    });

    test('carries the profile onto the result', () async {
      final result = await calculator.calculate(
        measurements: measurements,
        profile: profile,
      );

      expect(result.profile, profile);
    });

    test(
      'records the l/m/s triple and position each percentile came from',
      () async {
        final result = await calculator.calculate(
          measurements: measurements,
          profile: profile,
        );

        final weight = pointFor(result, GrowthIndicator.weightForAge);

        expect(weight.value, 7.5);
        expect(weight.sex, Sex.female);
        expect(weight.l, 0);
        expect(weight.m, 7.5);
        expect(weight.s, 1);
        expect(weight.referencePosition, closeTo(profile.months, 1e-12));
      },
    );

    test('scores the weight against the published median', () async {
      final result = await calculator.calculate(
        measurements: measurements,
        profile: profile,
      );

      final weight = pointFor(result, GrowthIndicator.weightForAge);

      expect(
        weight.zScore,
        closeTo(expectedZScore(value: 7.5, median: 7.5), 1e-12),
      );
      expect(
        weight.percentile,
        closeTo(expectedPercentile(weight.zScore), 1e-12),
      );
    });

    test('a value below the median scores below the median', () async {
      final result = await calculator.calculate(
        measurements: const Measurements(weight: 6.0, height: 67),
        profile: profile,
      );

      final weight = pointFor(result, GrowthIndicator.weightForAge);

      expect(weight.zScore, closeTo(log(6.0 / 7.5), 1e-12));
      expect(weight.zScore, lessThan(0));
      expect(weight.percentile, lessThan(50));
    });

    test('scores the BMI computed from weight and height', () async {
      final result = await calculator.calculate(
        measurements: measurements,
        profile: profile,
      );

      final bmi = pointFor(result, GrowthIndicator.bmiForAge);

      // 7.5 kg over 0.67 m is 16.7077... kg/m2, the exact median at 9 months.
      expect(bmi.value, closeTo(7.5 / (0.67 * 0.67), 1e-12));
      expect(
        bmi.zScore,
        closeTo(
          expectedZScore(value: 7.5 / (0.67 * 0.67), median: 16.0),
          1e-12,
        ),
      );
    });

    test('resolves length-for-age through the combined WHO table', () async {
      // WHO publishes a single "lengthHeightForAge" table, so the length
      // indicator must resolve without the repository renaming it.
      await calculator.calculate(measurements: measurements, profile: profile);

      expect(
        standards.requests.map((request) => request.indicator),
        contains(GrowthIndicator.lengthForAge),
      );
    });

    test(
      'applies WHO SD23 tail restriction to asymmetric indicators only',
      () async {
        // FakeWhoStandardRepository uses l = 0, s = 1, where SD2 = m * exp(2)
        // and SD3 = m * exp(3). A value of 30 * m yields raw z = ln(30) ≈ 3.401
        // vs restricted z = 3 + (30 - e^3) / (e^3 - e^2) ≈ 3.781.
        final result = await calculator.calculate(
          measurements: const Measurements(
            weight: 7.5 * 30,
            height: 67.0 * 30,
            headCircumference: 43.0 * 30,
          ),
          profile: profile,
        );

        final expectedRaw = _lms.calculateZScore(
          value: 30,
          l: 0,
          m: 1,
          s: 1,
          restrictTails: false,
        );
        final expectedRestricted = _lms.calculateZScore(
          value: 30,
          l: 0,
          m: 1,
          s: 1,
          restrictTails: true,
        );

        expect(
          pointFor(result, GrowthIndicator.weightForAge).zScore,
          closeTo(expectedRestricted, 1e-12),
        );
        expect(
          pointFor(result, GrowthIndicator.lengthForAge).zScore,
          closeTo(expectedRaw, 1e-12),
        );
        expect(
          pointFor(result, GrowthIndicator.headCircumferenceForAge).zScore,
          closeTo(expectedRaw, 1e-12),
        );
      },
    );

    test(
      'computes weightForLength under 731 days and weightForHeight from 731 days',
      () async {
        final youngResult = await calculator.calculate(
          measurements: const Measurements(
            weight: 7.5,
            height: 67,
            lengthPosition: LengthMeasurementPosition.recumbent,
          ),
          profile: profile,
        );
        expect(
          youngResult.points.map((point) => point.indicator),
          contains(GrowthIndicator.weightForLength),
        );
        expect(
          youngResult.points.map((point) => point.indicator),
          isNot(contains(GrowthIndicator.weightForHeight)),
        );

        final olderResult = await calculator.calculate(
          measurements: const Measurements(
            weight: 12.5,
            height: 88,
            lengthPosition: LengthMeasurementPosition.standing,
          ),
          profile: PatientProfile(
            sex: Sex.female,
            birthDate: DateTime(2022, 1, 1),
            measurementDate: DateTime(2024, 1, 2), // 731 days
          ),
        );
        expect(
          olderResult.points.map((point) => point.indicator),
          contains(GrowthIndicator.weightForHeight),
        );
        expect(
          olderResult.points.map((point) => point.indicator),
          isNot(contains(GrowthIndicator.weightForLength)),
        );
      },
    );

    test('applies WHO +0.7 cm when standing under 731 days', () async {
      final result = await calculator.calculate(
        measurements: const Measurements(
          weight: 9.0,
          height: 80.0,
          lengthPosition: LengthMeasurementPosition.standing,
        ),
        profile: profile, // 274 days (< 731)
      );

      final lengthPoint = pointFor(result, GrowthIndicator.lengthForAge);
      final wflPoint = pointFor(result, GrowthIndicator.weightForLength);
      final bmiPoint = pointFor(result, GrowthIndicator.bmiForAge);

      expect(lengthPoint.value, closeTo(80.7, 1e-9));
      expect(wflPoint.referencePosition, closeTo(80.7, 1e-9));
      expect(bmiPoint.value, closeTo(9.0 / (0.807 * 0.807), 1e-9));
    });

    test('applies WHO -0.7 cm when recumbent at or above 731 days', () async {
      final result = await calculator.calculate(
        measurements: const Measurements(
          weight: 12.5,
          height: 90.0,
          lengthPosition: LengthMeasurementPosition.recumbent,
        ),
        profile: PatientProfile(
          sex: Sex.male,
          birthDate: DateTime(2022, 1, 1),
          measurementDate: DateTime(2024, 1, 2), // 731 days
        ),
      );

      final heightPoint = pointFor(result, GrowthIndicator.lengthForAge);
      final wfhPoint = pointFor(result, GrowthIndicator.weightForHeight);
      final bmiPoint = pointFor(result, GrowthIndicator.bmiForAge);

      expect(heightPoint.value, closeTo(89.3, 1e-9));
      expect(wfhPoint.referencePosition, closeTo(89.3, 1e-9));
      expect(bmiPoint.value, closeTo(12.5 / (0.893 * 0.893), 1e-9));
    });

    test('computes arm circumference and skinfolds when provided', () async {
      final result = await calculator.calculate(
        measurements: const Measurements(
          weight: 7.5,
          height: 67,
          headCircumference: 43,
          armCircumference: 14.5,
          tricepsSkinfold: 8.5,
          subscapularSkinfold: 6.5,
          lengthPosition: LengthMeasurementPosition.recumbent,
        ),
        profile: profile,
      );

      expect(
        result.points.map((point) => point.indicator),
        containsAll([
          GrowthIndicator.weightForAge,
          GrowthIndicator.lengthForAge,
          GrowthIndicator.weightForLength,
          GrowthIndicator.bmiForAge,
          GrowthIndicator.headCircumferenceForAge,
          GrowthIndicator.armCircumferenceForAge,
          GrowthIndicator.tricepsSkinfoldForAge,
          GrowthIndicator.subscapularSkinfoldForAge,
        ]),
      );
      expect(result.points, hasLength(8));
    });

    test(
      'a zero weight is rejected by the BMI step instead of scored',
      () async {
        expect(
          () => calculator.calculate(
            measurements: const Measurements(weight: 0, height: 67),
            profile: profile,
          ),
          throwsArgumentError,
        );
      },
    );
  });

  group('out of coverage', () {
    test('propagates the typed failure instead of a partial result', () async {
      standards = FakeWhoStandardRepository(
        failure: const WhoStandardOutOfRangeException(
          'No "weightForAge" standard for sex "female" covers position 72.0.',
        ),
      );
      calculator = GrowthCalculator(standards);

      await expectLater(
        calculator.calculate(measurements: measurements, profile: profile),
        throwsA(isA<WhoStandardOutOfRangeException>()),
      );
    });
  });

  group('unmodifiable', () {
    test('the published points cannot be mutated by a caller', () async {
      final result = await calculator.calculate(
        measurements: measurements,
        profile: profile,
      );

      expect(
        () => result.points.add(
          const GrowthPoint(
            indicator: GrowthIndicator.weightForAge,
            sex: Sex.female,
            value: 1,
            referencePosition: 1,
            l: 0,
            m: 1,
            s: 1,
            zScore: 0,
            percentile: 50,
          ),
        ),
        throwsUnsupportedError,
      );
    });
  });
}
